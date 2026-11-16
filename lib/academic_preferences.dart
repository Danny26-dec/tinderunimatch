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

class CareerInterestPicker extends StatefulWidget {
  const CareerInterestPicker({
    super.key,
    required this.careers,
    required this.selected,
    required this.onAdd,
    required this.onOther,
    this.onRemove,
    this.enabled = true,
  });
  final List<String> careers, selected;
  final ValueChanged<String> onAdd;
  final ValueChanged<String>? onRemove;
  final VoidCallback onOther;
  final bool enabled;
  @override
  State<CareerInterestPicker> createState() => _CareerInterestPickerState();
}

class _CareerInterestPickerState extends State<CareerInterestPicker> {
  final menu = MenuController();
  final search = TextEditingController();
  final careerScroll = ScrollController();
  @override
  void dispose() {
    search.dispose();
    careerScroll.dispose();
    super.dispose();
  }

  bool chosen(String v) =>
      widget.selected.any((s) => academicSearchKey(s) == academicSearchKey(v));
  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width - 48).clamp(180.0, 360.0);
    return Align(
      alignment: Alignment.centerLeft,
      child: MenuAnchor(
        controller: menu,
        onClose: () {
          if (mounted) setState(() => search.clear());
        },
        menuChildren: [
          StatefulBuilder(
            builder: (context, refresh) => SizedBox(
              width: width,
              height: 360,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    TextField(
                      controller: search,
                      onChanged: (_) => refresh(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Buscar carrera',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        controller: careerScroll,
                        primary: false,
                        children: [
                          for (final c in widget.careers.where(
                            (c) =>
                                academicSearchKey(c)
                                    .contains(academicSearchKey(search.text)),
                          ))
                            CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(c),
                              value: chosen(c),
                              onChanged: (value) {
                                if (value == true) {
                                  widget.onAdd(c);
                                } else {
                                  widget.onRemove?.call(
                                    widget.selected.firstWhere(
                                      (s) =>
                                          academicSearchKey(s) ==
                                          academicSearchKey(c),
                                    ),
                                  );
                                }
                                refresh(() {});
                              },
                            ),
                          ListTile(
                            title: const Text('Otros'),
                            trailing: const Icon(Icons.edit_outlined),
                            onTap: () {
                              menu.close();
                              widget.onOther();
                            },
                          ),
                        ],
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: menu.close,
                        child: const Text('Hecho'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        builder: (context, controller, child) => ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: InkWell(
            key: const Key('career-interest-dropdown'),
            onTap: !widget.enabled
                ? null
                : () {
                    if (controller.isOpen) {
                      controller.close();
                    } else {
                      controller.open();
                    }
                  },
            child: InputDecorator(
              decoration: InputDecoration(enabled: widget.enabled),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      widget.selected.isEmpty
                          ? 'Seleccionar una o varias carreras'
                          : '${widget.selected.length} seleccionadas',
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Icon(Icons.keyboard_arrow_down),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
