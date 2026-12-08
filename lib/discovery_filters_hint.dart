import 'package:flutter/material.dart';

import 'match_visuals.dart';

class DiscoveryFiltersHint extends StatelessWidget {
  const DiscoveryFiltersHint({
    super.key,
    required this.filters,
    required this.onEdit,
  });
  final Map<String, dynamic> filters;
  final VoidCallback onEdit;
  @override
  Widget build(BuildContext context) {
    final signs = List<String>.from(filters['zodiacSigns'] ?? []),
        careers = List<String>.from(filters['careers'] ?? []);
    final labels = <String>[
      'Edad: ${filters['minAge'] ?? 18}–${filters['maxAge'] ?? 100}',
      if (filters['gender'] != null && filters['gender'] != 'Todos')
        'Género: ${filters['gender']}',
      if (filters['filterCity'] != false &&
          (filters['city'] ?? '').toString().isNotEmpty)
        'Ciudad: ${filters['city']}',
      if (careers.isNotEmpty) 'Carreras de interés: ${careers.length}',
      if (signs.isNotEmpty) 'Signos: ${signs.join(', ')}',
      if (filters['locationConsent'] == true)
        'Distancia: ${filters['radiusKm']} km',
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 12),
        MatchOptionWrap(
          alignment: WrapAlignment.center,
          children: [
            for (final label in labels)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Chip(
                  label: Text(label, overflow: TextOverflow.ellipsis),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'La compatibilidad ordena los perfiles que cumplen tus filtros. Los perfiles ya votados no se repiten.',
          textAlign: TextAlign.center,
        ),
        if (signs.isNotEmpty)
          const Text(
            'Los signos compartidos deben coincidir con tu selección. Los signos privados no se muestran ni excluyen perfiles.',
            textAlign: TextAlign.center,
          ),
        TextButton.icon(
          onPressed: onEdit,
          icon: const Icon(Icons.tune),
          label: const Text('Revisar mis filtros'),
        ),
      ],
    );
  }
}

class ChatContactTitle extends StatelessWidget {
  const ChatContactTitle({
    super.key,
    required this.name,
    required this.portrait,
    this.onPortraitTap,
  });
  final String name;
  final Widget portrait;
  final VoidCallback? onPortraitTap;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Semantics(
        label: 'Fotografía del contacto',
        image: true,
        button: onPortraitTap != null,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPortraitTap,
            customBorder: const CircleBorder(),
            child: SizedBox(width: 38, height: 38, child: portrait),
          ),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis)),
    ],
  );
}
