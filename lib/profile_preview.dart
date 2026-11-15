import 'match_theme.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'backend.dart';

class ProfilePreview extends StatefulWidget {
  const ProfilePreview({super.key, required this.profile});
  final Map<String, dynamic> profile;
  @override
  State<ProfilePreview> createState() => _ProfilePreviewState();
}

class _ProfilePreviewState extends State<ProfilePreview> {
  late Future<List<Map<String, dynamic>>> photos = loadPhotos();
  Future<List<Map<String, dynamic>>> loadPhotos() async {
    final data = await Backend.call('/media/photos');
    final items = List<Map<String, dynamic>>.from(
      (data['items'] as List? ?? []).map((p) => Map<String, dynamic>.from(p)),
    );
    for (final photo in items) {
      photo['bytes'] = await Backend.image('/media/photo-bytes', {
        'id': photo['id'],
      });
    }
    items.sort(
      (a, b) => (b['main'] == true ? 1 : 0) - (a['main'] == true ? 1 : 0),
    );
    return items;
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    clipBehavior: Clip.antiAlias,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Vista previa',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar vista previa',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: photos,
              builder: (context, s) {
                if (s.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Text('No se pudieron cargar tus fotografías.'),
                        TextButton(
                          onPressed: () => setState(() {
                            photos = loadPhotos();
                          }),
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  );
                }
                if (!s.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(36),
                    child: CircularProgressIndicator(),
                  );
                }
                return PublicProfileCard(
                  profile: widget.profile,
                  photos: s.data!,
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                widget.profile['visible'] == true
                    ? 'Tu perfil está activado. Esta es una vista previa privada.'
                    : 'Vista previa privada · Tu perfil no está visible. Para publicarlo debe estar completo, aprobado y activado por ti.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Explicit public allowlist: never renders arbitrary map entries, email, DOB or card.
class PublicProfileCard extends StatefulWidget {
  const PublicProfileCard({
    super.key,
    required this.profile,
    required this.photos,
  });
  final Map<String, dynamic> profile;
  final List<Map<String, dynamic>> photos;
  @override
  State<PublicProfileCard> createState() => _PublicProfileCardState();
}

class _PublicProfileCardState extends State<PublicProfileCard> {
  int current = 0;
  final pager = PageController();
  @override
  void dispose() {
    pager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 3 / 4,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (widget.photos.isEmpty)
                ColoredBox(
                  color: colors.surfaceContainerHighest,
                  child: const Center(
                    child: Icon(Icons.person_outline, size: 80),
                  ),
                )
              else
                PageView.builder(
                  controller: pager,
                  itemCount: widget.photos.length,
                  onPageChanged: (v) => setState(() => current = v),
                  itemBuilder: (ctx, i) => Image.memory(
                    widget.photos[i]['bytes'] as Uint8List,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Center(child: Text('Fotografía no disponible')),
                  ),
                ),
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.center,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00181024), Color(0xF2181024)],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                right: 12,
                child: Row(
                  children: [
                    for (var i = 0; i < widget.photos.length; i++)
                      Expanded(
                        child: Container(
                          height: 4,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: i == current
                                ? MatchColors.darkText
                                : const Color(0x6678265C),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (widget.photos.length > 1) ...[
                Positioned(
                  left: 4,
                  top: 120,
                  child: IconButton.filledTonal(
                    tooltip: 'Foto anterior',
                    onPressed: current == 0
                        ? null
                        : () => pager.previousPage(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOut,
                          ),
                    icon: const Icon(Icons.chevron_left),
                  ),
                ),
                Positioned(
                  right: 4,
                  top: 120,
                  child: IconButton.filledTonal(
                    tooltip: 'Foto siguiente',
                    onPressed: current == widget.photos.length - 1
                        ? null
                        : () => pager.nextPage(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOut,
                          ),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ),
              ],
              Positioned(
                left: 24,
                right: 24,
                bottom: 24,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: MatchColors.night.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${p['firstName'] ?? p['displayName'] ?? ''}, ${p['age'] ?? ''}',
                        style: const TextStyle(
                          color: MatchColors.darkText,
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        (p['career'] ?? p['careerLabel'] ?? '').toString(),
                        style: const TextStyle(
                          color: MatchColors.darkText,
                          fontSize: 17,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sobre mí', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (p['sameBirthday'] == true)
                    Chip(
                      backgroundColor: colors.primaryContainer,
                      avatar: Icon(
                        Icons.cake_outlined,
                        size: 18,
                        color: colors.onPrimaryContainer,
                      ),
                      label: Text(
                        'Cumpleaños en común',
                        style: TextStyle(color: colors.onPrimaryContainer),
                      ),
                    ),
                  if (p['sameZodiac'] == true && p['sharedZodiac'] is String)
                    Chip(
                      backgroundColor: colors.primaryContainer,
                      avatar: Icon(
                        Icons.auto_awesome_outlined,
                        size: 18,
                        color: colors.onPrimaryContainer,
                      ),
                      label: Text(
                        'Mismo signo · ${p['sharedZodiac']}',
                        style: TextStyle(color: colors.onPrimaryContainer),
                      ),
                    ),
                  if (p['city'] != null)
                    Chip(
                      avatar: const Icon(Icons.location_on_outlined, size: 18),
                      label: Text(p['city']),
                    ),
                  if (p['semester'] != null)
                    Chip(
                      avatar: const Icon(Icons.school_outlined, size: 18),
                      label: Text('Semestre ${p['semester']}'),
                    ),
                  if (p['gender'] != null) Chip(label: Text(p['gender'])),
                ],
              ),
              const SizedBox(height: 16),
              Text(p['bio'] ?? ''),
            ],
          ),
        ),
      ],
    );
  }
}
