import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'backend.dart';
import 'camera_page.dart';
import 'verification_status.dart';
import 'profile_preview.dart';
import 'match_visuals.dart';

typedef MediaRequest = Future<Map<String, dynamic>> Function(
  String,
  Map<String, dynamic>,
);
typedef MediaImage = Future<Uint8List> Function(String, Map<String, dynamic>);
typedef MediaUpload = Future<Map<String, dynamic>> Function(
  String,
  Uint8List,
  String, {
  String? replaceId,
});

class MediaUploader extends StatefulWidget {
  const MediaUploader({
    super.key,
    required this.onChanged,
    required this.profileReady,
    required this.verificationStatus,
    this.verificationId,
    this.profile = const {},
    this.request = Backend.call,
    this.readImage = Backend.image,
    this.upload = Backend.upload,
    this.pickImage,
  });
  final MediaRequest request;
  final MediaImage readImage;
  final MediaUpload upload;
  final Future<XFile?> Function(bool camera)? pickImage;
  final bool profileReady;
  final Map<String, dynamic> profile;
  final String verificationStatus;
  final String? verificationId;
  final Future<void> Function() onChanged;
  @override
  State<MediaUploader> createState() => _MediaUploaderState();
}

class _MediaUploaderState extends State<MediaUploader> {
  bool ready = false, busy = false;
  String message = '', kind = 'photo', requestId = '';
  String? replaceId;
  Uint8List? bytes;
  List<dynamic> photos = [];
  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    try {
      final status = await widget.request('/media/status', {});
      final available = status['ready'] == true;
      // Card submission must not wait for all personal-photo thumbnails.
      if (mounted) setState(() => ready = available);
      final data = available
          ? await widget.request('/media/photos', {})
          : <String, dynamic>{};
      await Future.wait(
        (data['items'] as List? ?? []).map((photo) async {
          try {
            photo['bytes'] = await widget.readImage('/media/photo-bytes', {
              'id': photo['id'],
            });
          } catch (_) {
            photo['bytes'] = null;
          }
        }),
      );
      if (mounted) {
        setState(() {
          ready = available;
          photos = data['items'] ?? [];
        });
      }
    } catch (e) {
      if (mounted) setState(() => message = '$e');
    }
  }

  Future<void> pick(String target, bool camera, {String? replacing}) async {
    try {
      final XFile? file = widget.pickImage != null
          ? await widget.pickImage!(camera)
          : camera
          ? await Navigator.push<XFile>(
              context,
              MaterialPageRoute(builder: (_) => const CameraPage()),
            )
          : await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file == null) return;
      final content = await file.readAsBytes();
      if (!mounted) return;
      if (content.isEmpty || content.length > 5 * 1024 * 1024) {
        setState(() => message = 'Selecciona una imagen de hasta 5 MB.');
        return;
      }
      // No upload until the user confirms the selected image.
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) =>
            SelectedImagePreview(bytes: content, isCard: target == 'card'),
      );
      if (!mounted) return;
      if (confirmed == false) {
        await pick(target, camera, replacing: replacing);
        return;
      }
      if (confirmed != true) return;
      setState(() {
        bytes = content;
        kind = target;
        replaceId = replacing;
        message = '';
        requestId = List.generate(
          16,
          (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
        ).join();
      });
      await send();
    } catch (_) {
      if (mounted) {
        setState(
          () => message =
              'No se pudo abrir la imagen o la cámara. Puedes usar la galería.',
        );
      }
    }
  }

  Future<void> send() async {
    if (bytes == null || busy) return;
    setState(() => busy = true);
    try {
      await widget.upload(
        kind == 'photo' ? '/media/photo' : '/media/card-upload',
        bytes!,
        requestId,
        replaceId: replaceId,
      );
      if (!mounted) return;
      setState(() {
        bytes = null;
        replaceId = null;
        message = '';
      });
      await widget.onChanged();
      await refresh();
    } catch (e) {
      if (mounted) setState(() => message = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> mutate(String path, Map<String, dynamic> data) async {
    setState(() {
      busy = true;
      message = '';
    });
    try {
      await widget.request(path, data);
      await widget.onChanged();
      await refresh();
    } catch (e) {
      if (mounted) setState(() => message = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> remove(dynamic photo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Quitar esta fotografía?'),
        content: const Text(
          'Se quitará de tu perfil. Si es la última, tu perfil dejará de estar visible hasta que vuelvas a completar los requisitos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Quitar fotografía'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await mutate('/media/remove', {'id': photo['id']});
    }
  }

  Future<void> viewCard() async {
    try {
      setState(() => busy = true);
      final image = await Backend.image('/media/card-bytes', {
        'id': widget.verificationId,
      });
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Tu carnet · privado'),
          content: SizedBox(
            width: 560,
            child: InteractiveViewer(
              child: Image.memory(image, fit: BoxFit.contain),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cerrar'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) setState(() => message = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = ready && !busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Row(
          children: [
            const Icon(Icons.photo_library_outlined),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Tus fotografías',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Text('${photos.length} / 4'),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Una foto puede ser principal y portada a la vez. De 1 a 4 fotos · JPG, PNG o WebP · hasta 5 MB.',
        ),
        if (!widget.profileReady)
          const Text(
            'Puedes añadir fotos ahora. Guarda los datos académicos antes de enviar tu carnet.',
          ),
        if (!ready)
          const Text(
            'El servicio de imágenes no está disponible temporalmente.',
          ),
        const Text(
          'JPG, PNG o WebP · hasta 5 MB por imagen · 1 a 4 fotos. Las fotos de un borrador permanecen privadas.',
        ),
        const SizedBox(height: 16),
        ProfilePhotosEditor(
          profile: widget.profile,
          photos: photos,
          enabled: enabled,
          busy: busy,
          onGallery: () => pick('photo', false),
          onCamera: () => pick('photo', true),
          onSelect: (p, field) =>
              mutate('/media/select', {'id': p['id'], 'field': field}),
          onReplace: (p) => pick('photo', false, replacing: p['id']),
          onRemove: remove,
        ),
        TextButton.icon(
          onPressed: busy ? null : refresh,
          icon: const Icon(Icons.refresh),
          label: const Text('Actualizar servicio y archivos'),
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.lock_outline),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Carnet universitario',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Privado. Solo tú y el personal autorizado de verificación pueden consultarlo. Nunca aparece en tu perfil público.',
                ),
                const SizedBox(height: 12),
                if (widget.verificationId == null)
                  const Text('Estado: sin enviar')
                else
                  const VerificationStatus(),
                if (widget.verificationStatus == 'pending')
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Puedes consultar el carnet enviado o sustituirlo. Al confirmar otra imagen, la solicitud anterior quedará sustituida y no podrá aprobarse.',
                    ),
                  ),
                if (widget.verificationStatus == 'approved')
                  const Text(
                    'El carnet está aprobado. No es necesario volver a enviarlo.',
                  ),
                if (widget.verificationId != null)
                  TextButton.icon(
                    onPressed: busy ? null : viewCard,
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('Consultar mi carnet'),
                  ),
                const SizedBox(height: 12),
                CardCaptureButtons(
                  ready: ready,
                  busy: busy,
                  profileReady: widget.profileReady,
                  status: widget.verificationStatus,
                  onCamera: () => pick('card', true),
                  onGallery: () => pick('card', false),
                ),
              ],
            ),
          ),
        ),
        if (busy) const LinearProgressIndicator(),
        if (bytes != null && !busy)
          Wrap(
            spacing: 12,
            children: [
              FilledButton(
                onPressed: send,
                child: const Text('Reintentar la misma carga'),
              ),
              TextButton(
                onPressed: () => setState(() {
                  bytes = null;
                  replaceId = null;
                  message = '';
                }),
                child: const Text('Descartar intento'),
              ),
            ],
          ),
        if (message.isNotEmpty)
          Padding(padding: const EdgeInsets.all(12), child: Text(message)),
      ],
    );
  }
}

class CardCaptureButtons extends StatelessWidget {
  const CardCaptureButtons({
    super.key,
    required this.ready,
    required this.busy,
    required this.profileReady,
    required this.status,
    required this.onCamera,
    required this.onGallery,
  });
  final bool ready, busy, profileReady;
  final String status;
  final VoidCallback onCamera, onGallery;
  @override
  Widget build(BuildContext context) {
    final allowed = ready && !busy && profileReady && status != 'approved';
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        OutlinedButton.icon(
          onPressed: allowed ? onCamera : null,
          icon: const Icon(Icons.camera_alt_outlined),
          label: const Text('Fotografiar carnet'),
        ),
        FilledButton.tonalIcon(
          onPressed: allowed ? onGallery : null,
          icon: const Icon(Icons.photo_library_outlined),
          label: const Text('Seleccionar desde galería'),
        ),
      ],
    );
  }
}

class SelectedImagePreview extends StatelessWidget {
  const SelectedImagePreview({
    super.key,
    required this.bytes,
    required this.isCard,
  });
  final Uint8List bytes;
  final bool isCard;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      isCard ? 'Revisa tu carnet antes de enviarlo' : 'Revisa tu fotografía',
    ),
    content: SizedBox(
      width: 500,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.memory(
                bytes,
                height: 300,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Text(
                  'La imagen no se puede mostrar. Selecciona otra.',
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              isCard
                  ? 'Comprueba que sea legible. No se enviará hasta que lo confirmes.'
                  : 'Comprueba el encuadre antes de guardar.',
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Elegir otra imagen'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, true),
        child: Text(isCard ? 'Confirmar envío privado' : 'Guardar fotografía'),
      ),
    ],
  );
}

class PersonalPhotos extends StatelessWidget {
  const PersonalPhotos({
    super.key,
    required this.photos,
    required this.busy,
    required this.onSelect,
    required this.onReplace,
    required this.onRemove,
  });
  final List<dynamic> photos;
  final bool busy;
  final void Function(dynamic, String) onSelect;
  final void Function(dynamic) onReplace, onRemove;
  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Column(
          children: [
            Icon(Icons.add_a_photo_outlined, size: 40),
            SizedBox(height: 12),
            Text(
              'Tu historia empieza con una fotografía',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }
    Widget tile(dynamic p, int i) => SizedBox(
      width: 210,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 3 / 4,
              child: p['bytes'] == null
                  ? const Center(
                      child: Text(
                        'No se pudo cargar.\nActualiza para reintentar.',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : Image.memory(
                      p['bytes'],
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(Icons.broken_image_outlined),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    p['main'] == true && p['cover'] == true
                        ? 'Principal y portada'
                        : p['main'] == true
                        ? 'Foto de perfil'
                        : p['cover'] == true
                        ? 'Foto de portada'
                        : 'Foto adicional ${i + 1}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  MatchOptionWrap(
                    children: [
                      if (p['main'] == true)
                        const Chip(label: Text('Principal')),
                      if (p['cover'] == true)
                        const Chip(label: Text('Portada')),
                    ],
                  ),
                  TextButton(
                    onPressed: busy ? null : () => onSelect(p, 'mainPhotoId'),
                    child: Text(
                      p['main'] == true
                          ? 'Foto principal'
                          : 'Usar como principal',
                    ),
                  ),
                  TextButton(
                    onPressed: busy ? null : () => onSelect(p, 'coverPhotoId'),
                    child: Text(
                      p['cover'] == true
                          ? 'Foto de portada'
                          : 'Usar como portada',
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip: 'Cambiar fotografía',
                        onPressed: busy ? null : () => onReplace(p),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Quitar fotografía',
                        onPressed: busy ? null : () => onRemove(p),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [for (var i = 0; i < photos.length; i++) tile(photos[i], i)],
    );
  }
}

/// Editor-only action. It is never included in the public profile header.
class AddMorePhotos extends StatelessWidget {
  const AddMorePhotos({
    super.key,
    required this.enabled,
    required this.full,
    required this.onGallery,
    required this.onCamera,
  });
  final bool enabled, full;
  final VoidCallback onGallery, onCamera;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PopupMenuButton<bool>(
      enabled: enabled,
      tooltip: full ? 'Límite de 4 fotografías alcanzado' : 'Añadir foto',
      onSelected: (camera) => camera ? onCamera() : onGallery(),
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: false,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.photo_library_outlined),
              SizedBox(width: 10),
              Flexible(child: Text('Seleccionar desde galería')),
            ],
          ),
        ),
        PopupMenuItem(
          value: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.camera_alt_outlined),
              SizedBox(width: 10),
              Flexible(child: Text('Tomar fotografía')),
            ],
          ),
        ),
      ],
      child: Container(
        width: 148,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          border: Border.all(color: colors.outline),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '+',
              style: TextStyle(
                fontSize: 48,
                height: 1,
                fontWeight: FontWeight.w500,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Añadir foto',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (full)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Límite de 4 fotos',
                  style: TextStyle(color: colors.onSurface, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Keep the add action above the optional, taller photo-management controls.
class ProfilePhotosEditor extends StatelessWidget {
  const ProfilePhotosEditor({
    super.key,
    required this.profile,
    required this.photos,
    required this.enabled,
    required this.busy,
    required this.onGallery,
    required this.onCamera,
    required this.onSelect,
    required this.onReplace,
    required this.onRemove,
  });
  final Map<String, dynamic> profile;
  final List<dynamic> photos;
  final bool enabled, busy;
  final VoidCallback onGallery, onCamera;
  final void Function(dynamic, String) onSelect;
  final void Function(dynamic) onReplace, onRemove;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ProfilePhotoHeader(
        profile: profile,
        photos: photos.map((p) => Map<String, dynamic>.from(p)).toList(),
      ),
      const SizedBox(height: 12),
      Align(
        alignment: Alignment.centerLeft,
        child: AddMorePhotos(
          enabled: enabled && photos.length < 4,
          full: photos.length >= 4,
          onGallery: onGallery,
          onCamera: onCamera,
        ),
      ),
      const SizedBox(height: 12),
      if (photos.isNotEmpty)
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Organizar fotografías'),
          subtitle: const Text('Cambiar, quitar o elegir principal y portada'),
          children: [
            PersonalPhotos(
              photos: photos,
              busy: busy,
              onSelect: onSelect,
              onReplace: onReplace,
              onRemove: onRemove,
            ),
          ],
        ),
    ],
  );
}
