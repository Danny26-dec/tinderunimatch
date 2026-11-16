import 'package:flutter/material.dart';

const zodiacSigns = [
  'Aries',
  'Tauro',
  'Géminis',
  'Cáncer',
  'Leo',
  'Virgo',
  'Libra',
  'Escorpio',
  'Sagitario',
  'Capricornio',
  'Acuario',
  'Piscis',
];
String academicSearchKey(String value) {
  var text = value.trim().toLowerCase();
  for (final pair in ['áa', 'ée', 'íi', 'óo', 'úu', 'üu', 'ñn']) {
    text = text.replaceAll(pair[0], pair[1]);
  }
  return text;
}

class CareerInterestPicker extends StatelessWidget {
  const CareerInterestPicker({
    super.key,
    required this.careers,
    required this.selected,
    required this.onAdd,
    required this.onOther,
    this.enabled = true,
  });
  final List<String> careers, selected;
  final ValueChanged<String> onAdd;
  final VoidCallback onOther;
  final bool enabled;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: OutlinedButton.icon(
      icon: const Icon(Icons.search),
      label: const Text('Buscar y añadir carreras'),
      onPressed: !enabled
          ? null
          : () async {
              final choice = await showDialog<String>(
                context: context,
                builder: (_) =>
                    _CareerSearch(careers: careers, selected: selected),
              );
              if (choice == null || !context.mounted) return;
              if (choice == 'Otros') {
                onOther();
              } else {
                onAdd(choice);
              }
            },
    ),
  );
}

class _CareerSearch extends StatefulWidget {
  const _CareerSearch({required this.careers, required this.selected});
  final List<String> careers, selected;
  @override
  State<_CareerSearch> createState() => _CareerSearchState();
}

class _CareerSearchState extends State<_CareerSearch> {
  String search = '';
  @override
  Widget build(BuildContext context) {
    final rows = widget.careers
        .where((c) => academicSearchKey(c).contains(academicSearchKey(search)))
        .toList();
    return AlertDialog(
      title: const Text('Carreras de interés'),
      content: SizedBox(
        width: 420,
        height: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              autofocus: true,
              onChanged: (v) => setState(() => search = v),
              decoration: const InputDecoration(
                labelText: 'Buscar carrera',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: [
                  if (rows.isEmpty)
                    const ListTile(
                      title: Text('No hay coincidencias. Puedes usar Otros.'),
                    ),
                  for (final c in rows)
                    ListTile(
                      title: Text(c),
                      trailing:
                          widget.selected.any(
                            (s) => academicSearchKey(s) == academicSearchKey(c),
                          )
                          ? const Icon(Icons.check)
                          : const Icon(Icons.add),
                      onTap:
                          widget.selected.any(
                            (s) => academicSearchKey(s) == academicSearchKey(c),
                          )
                          ? null
                          : () => Navigator.pop(context, c),
                    ),
                  ListTile(
                    title: const Text('Otros'),
                    subtitle: const Text('Escribir otra carrera'),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () => Navigator.pop(context, 'Otros'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}
