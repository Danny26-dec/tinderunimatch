import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'backend.dart';
import 'match_visuals.dart';

Future<void> showMatchProfilePreview(BuildContext context, String matchId) =>
    showDialog<void>(
      context: context,
      builder: (_) => ProfilePreview(profile: const {}, matchId: matchId),
    );

/// Shared read-only header; editing actions are deliberately kept outside it.
class ProfilePhotoHeader extends StatelessWidget {
  const ProfilePhotoHeader({
    super.key,
    required this.profile,
    required this.photos,
    this.swipePhotos = true,
  });
  final Map<String, dynamic> profile;
  final List<Map<String, dynamic>> photos;
  final bool swipePhotos;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Map<String, dynamic>? selected(String flag, String field) {
      for (final photo in photos) {
        if (profile[field] != null && photo['id'] == profile[field]) {
          return photo;
        }
      }
      for (final photo in photos) {
        if (photo[flag] == true) {
          return photo;
        }
      }
      return null;
    }

    final main =
        selected('main', 'mainPhotoId') ??
        (photos.isEmpty ? null : photos.first);
    final cover = selected('cover', 'coverPhotoId') ?? main;
    final slides = <Map<String, dynamic>>[
      ?cover,
      ...photos.where((p) => p['id'] != cover?['id']),
    ];
    final name = profile['firstName'] ?? profile['displayName'] ?? '';
    final age = profile['age'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 36),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: _CoverGallery(
                    key: ValueKey(slides.map((p) => p['id']).join('|')),
                    photos: slides,
                    swipePhotos: swipePhotos,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 20,
              bottom: 0,
              child: Container(
                key: const ValueKey('profile-avatar'),
                width: 104,
                height: 104,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: colors.surface,
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: _ProfileImage(photo: main, label: 'Foto de perfil'),
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                age == null ? '$name' : '$name, $age años',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                (profile['career'] ?? profile['careerLabel'] ?? '').toString(),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              if ((profile['university'] as String?)?.trim().isNotEmpty ==
                  true) ...[
                const SizedBox(height: 4),
                Text(
                  profile['university'] as String,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
              if (profile['semester'] != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Semestre ${profile['semester']}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
              if (profile['hobbies'] case final List hobbies
                  when hobbies.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Hobbies', style: Theme.of(context).textTheme.titleSmall),
                MatchOptionWrap(
                  children: [
                    for (final hobby in hobbies) Chip(label: Text('$hobby')),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileImage extends StatelessWidget {
  const _ProfileImage({required this.photo, required this.label});
  final Map<String, dynamic>? photo;
  final String label;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget fallback() => ColoredBox(
      color: colors.surfaceContainerHighest,
      child: Center(
        child: Icon(Icons.person_outline, color: colors.onSurface, size: 40),
      ),
    );
    return Semantics(
      label: label,
      image: true,
      child: photo?['bytes'] is Uint8List
          ? Image.memory(
              photo!['bytes'] as Uint8List,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => fallback(),
            )
          : fallback(),
    );
  }
}

class _CoverGallery extends StatefulWidget {
  const _CoverGallery({
    super.key,
    required this.photos,
    this.swipePhotos = true,
  });
  final List<Map<String, dynamic>> photos;
  final bool swipePhotos;
  @override
  State<_CoverGallery> createState() => _CoverGalleryState();
}

class _CoverGalleryState extends State<_CoverGallery> {
  final pager = PageController();
  int current = 0;
  @override
  void dispose() {
    pager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final multiple = widget.photos.length > 1;
    Widget arrow(bool next) => IconButton.filledTonal(
      tooltip: next ? 'Foto siguiente' : 'Foto anterior',
      style: IconButton.styleFrom(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
      ),
      onPressed: () => pager.animateToPage(
        (current + (next ? 1 : -1)) % widget.photos.length,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      ),
      icon: Icon(next ? Icons.chevron_right : Icons.chevron_left),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.photos.isEmpty)
          const _ProfileImage(photo: null, label: 'Foto de portada')
        else
          PageView.builder(
            controller: pager,
            physics: widget.swipePhotos
                ? null
                : const NeverScrollableScrollPhysics(),
            itemCount: widget.photos.length,
            onPageChanged: (value) => setState(() => current = value),
            itemBuilder: (_, i) => _ProfileImage(
              photo: widget.photos[i],
              label: i == 0 ? 'Foto de portada' : 'Fotografía adicional',
            ),
          ),
        if (multiple) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: arrow(false),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: arrow(true),
            ),
          ),
          Positioned(
            top: 10,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < widget.photos.length; i++)
                      Semantics(
                        label: 'Fotografía ${i + 1} de ${widget.photos.length}',
                        selected: i == current,
                        child: Container(
                          width: i == current ? 16 : 6,
                          height: 6,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: i == current
                                ? colors.primary
                                : colors.onSurfaceVariant,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class ProfilePreview extends StatefulWidget {
  const ProfilePreview({super.key, required this.profile, this.matchId});
  final Map<String, dynamic> profile;
  final String? matchId;
  @override
  State<ProfilePreview> createState() => _ProfilePreviewState();
}

class _ProfilePreviewData {
  const _ProfilePreviewData({required this.profile, required this.photos});

  final Map<String, dynamic> profile;
  final List<Map<String, dynamic>> photos;
}

class _ProfilePreviewState extends State<ProfilePreview> {
  late Future<_ProfilePreviewData> preview = loadPreview();

  Future<_ProfilePreviewData> loadPreview() async {
    final matchId = widget.matchId;
    late final Map<String, dynamic> profile;
    late final List<Map<String, dynamic>> items;
    if (matchId == null) {
      profile = widget.profile;
      final result = await Backend.call('/media/photos');
      items = List<Map<String, dynamic>>.from(
        (result['items'] as List? ?? []).map(
          (photo) => Map<String, dynamic>.from(photo),
        ),
      );
      for (final photo in items) {
        photo['bytes'] = await Backend.image('/media/photo-bytes', {
          'id': photo['id'],
        });
      }
    } else {
      final result = await Backend.call('/social/match/profile', {
        'matchId': matchId,
      });
      profile = Map<String, dynamic>.from(result['profile'] as Map);
      items = [];
      for (final id in profile['photoIds'] as List? ?? const []) {
        if (id is! String) continue;
        try {
          items.add({
            'id': id,
            'main': id == profile['mainPhotoId'],
            'cover': id == profile['coverPhotoId'],
            'bytes': await Backend.image('/social/match/profile-photo', {
              'matchId': matchId,
              'id': id,
            }),
          });
        } catch (_) {}
      }
    }
    items.sort(
      (a, b) => (b['main'] == true ? 1 : 0) - (a['main'] == true ? 1 : 0),
    );
    return _ProfilePreviewData(profile: profile, photos: items);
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
            FutureBuilder<_ProfilePreviewData>(
              future: preview,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Text(
                          widget.matchId == null
                              ? 'No se pudieron cargar tus fotografías.'
                              : 'No se pudo cargar este perfil.',
                        ),
                        TextButton(
                          onPressed: () => setState(() {
                            preview = loadPreview();
                          }),
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(36),
                    child: CircularProgressIndicator(),
                  );
                }
                return PublicProfileCard(
                  profile: snapshot.data!.profile,
                  photos: snapshot.data!.photos,
                );
              },
            ),
            if (widget.matchId == null)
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
    this.swipePhotos = true,
  });
  final Map<String, dynamic> profile;
  final List<Map<String, dynamic>> photos;
  final bool swipePhotos;
  @override
  State<PublicProfileCard> createState() => _PublicProfileCardState();
}

class _PublicProfileCardState extends State<PublicProfileCard> {
  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final colors = Theme.of(context).colorScheme;
    final affinity = p['compatibility'] is Map
        ? p['compatibility'] as Map
        : const {};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfilePhotoHeader(
          profile: p,
          photos: widget.photos,
          swipePhotos: widget.swipePhotos,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sobre mí', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final value in (p['interests'] as List? ?? []))
                    Chip(label: Text('Interés · $value')),
                  for (final value
                      in (p['careersOfInterest'] as List? ?? []))
                    Chip(label: Text('Carrera de interés · $value')),
                  for (final value in (p['intentions'] as List? ?? []))
                    Chip(label: Text('Busca · $value')),
                  for (final value
                      in (affinity['sharedInterests'] as List? ?? []))
                    Chip(label: Text('Interés en común · $value')),
                  for (final value
                      in (affinity['sharedHobbies'] as List? ?? []))
                    Chip(label: Text('Pasatiempo en común · $value')),
                  for (final value
                      in (affinity['sharedIntentions'] as List? ?? []))
                    Chip(label: Text('Ambos buscan · $value')),
                  if (affinity['careerMatch'] == true)
                    const Chip(label: Text('Carrera de tu interés')),
                  if (p['distanceKmApprox'] is num)
                    Chip(
                      label: Text(
                        'Aprox. ${p['distanceKmApprox'] < 5 ? 5 : p['distanceKmApprox']} km',
                      ),
                    ),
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
                  if (p['zodiac'] is String)
                    Chip(
                      avatar: const Icon(Icons.auto_awesome_outlined, size: 18),
                      label: Text(p['zodiac']),
                    ),
                  if (p['birthdayDayMonth'] is String)
                    Chip(
                      avatar: const Icon(Icons.cake_outlined, size: 18),
                      label: Text('Cumpleaños · ${p['birthdayDayMonth']}'),
                    ),
                  if (p['city'] != null)
                    Chip(
                      avatar: const Icon(Icons.location_on_outlined, size: 18),
                      label: Text(p['city']),
                    ),
                  if (p['gender'] != null) Chip(label: Text(p['gender'])),
                ],
              ),
              const SizedBox(height: 10),
              Text(p['bio'] ?? ''),
            ],
          ),
        ),
      ],
    );
  }
}
