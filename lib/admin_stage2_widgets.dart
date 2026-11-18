import 'package:flutter/material.dart';

import 'event_time.dart';
import 'match_visuals.dart';

typedef AdminRequest = Future<Map<String, dynamic>> Function(
  String,
  Map<String, dynamic>,
);

const adminPath = '/admin/stage2';
const metricLabels = {
  'general': 'Informe general de MatchU',
  'students': 'Estudiantes registrados',
  'universities': 'Universidades',
  'careers': 'Carreras',
  'departments': 'Departamentos',
  'gender': 'Género',
  'ages': 'Edades',
  'categories': 'Categorías de intereses',
  'interests': 'Intereses',
  'zodiac': 'Signos zodiacales',
  'hobbies': 'Hobbies',
  'likeRanking': 'Estudiantes con más Likes',
  'verifications': 'Verificaciones',
  'like': 'Likes',
  'pass': 'Pass',
  'matches': 'Matches',
  'conversations': 'Conversaciones',
  'messages': 'Mensajes',
  'matchRanking': 'Estudiantes con más Matches',
  'messageRanking': 'Estudiantes con más mensajes',
  'complaints': 'Denuncias',
  'sanctions': 'Suspendidos o bloqueados',
  'activity': 'Actividad del equipo',
};
const adminReportTypes = {
  'general': 'Informe general de MatchU',
  'students': 'Estudiantes registrados',
  'universities': 'Universidades',
  'careers': 'Carreras',
  'departments': 'Departamentos',
  'gender': 'Género',
  'interests': 'Intereses',
  'zodiac': 'Signos zodiacales',
  'hobbies': 'Hobbies',
  'verifications': 'Verificaciones',
  'like': 'Likes',
  'pass': 'Pass',
  'matches': 'Matches',
  'messages': 'Mensajes',
  'complaints': 'Denuncias',
  'sanctions': 'Suspendidos',
};
const adminChartColors = [
  Color(0xff087e8b),
  Color(0xffa42462),
  Color(0xffa85b12),
  Color(0xff435bbb),
  Color(0xff417047),
  Color(0xff8344a2),
];
const studentStates = {
  'active': 'Activa',
  'pending': 'Pendiente',
  'rejected': 'Rechazada',
  'suspended': 'Suspendida',
};
const otherStates = {
  'approved': 'Aprobada',
  'in_review': 'En revisión',
  'resolved': 'Resuelta',
  'blocked': 'Bloqueada',
};
String adminState(dynamic value) =>
    studentStates[value] ?? otherStates[value] ?? '${value ?? '—'}';

List<Map<String, dynamic>> adminRows(dynamic value) => (value as List? ?? [])
    .whereType<Map>()
    .map(Map<String, dynamic>.from)
    .toList();
Map<String, String> adminOptions(dynamic value) => {
  for (final row in adminRows(value)) '${row['id']}': '${row['label']}',
};
String itemValue(dynamic value) => switch (value) {
  null || '' => '—',
  List list => list.isEmpty ? '—' : list.join(', '),
  _ => '$value',
};
String adminDate(dynamic value) => value == null ? '—' : laPazTime(value);
String adminActivityDate(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '')
      ?.toUtc()
      .subtract(const Duration(hours: 4));
  if (date == null) return 'No disponible';
  String pad(int i) => i.toString().padLeft(2, '0');
  return '${pad(date.day)}/${pad(date.month)}/${date.year} — ${date.hour % 12 == 0 ? 12 : date.hour % 12}:${pad(date.minute)} ${date.hour < 12 ? 'a. m.' : 'p. m.'}';
}

String people(dynamic value) =>
    adminRows(value).map((m) => m['name']).join(' · ');

class AdminTabs extends StatelessWidget {
  const AdminTabs(this.options, this.value, this.onChanged, {super.key});
  final Map<String, String> options;
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: SegmentedButton<String>(
      segments: [
        for (final option in options.entries)
          ButtonSegment(value: option.key, label: Text(option.value)),
      ],
      selected: {value},
      onSelectionChanged: (selection) => onChanged(selection.first),
    ),
  );
}

class AdminSelect extends StatelessWidget {
  const AdminSelect(
    this.label,
    this.value,
    this.options,
    this.onChanged, {
    super.key,
    this.emptyLabel = 'Todos',
    this.width = 195,
  });
  final String label, value, emptyLabel;
  final double width;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: CompactDropdown<String>(
      key: ValueKey('$label:$value:${options.keys.join('|')}'),
      initialValue: options.containsKey(value) ? value : '',
      decoration: InputDecoration(labelText: label),
      items: [
        DropdownMenuItem(value: '', child: Text(emptyLabel)),
        for (final option in options.entries)
          DropdownMenuItem(
            value: option.key,
            child: Text(
              option.value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (next) {
        if (next != null) onChanged(next);
      },
    ),
  );
}

class AdminFilters extends StatelessWidget {
  const AdminFilters({
    super.key,
    required this.catalog,
    required this.values,
    required this.change,
    this.department = false,
    this.academic = false,
    this.studentStatus = false,
    this.states = studentStates,
    this.demographics = false,
    this.interests = false,
    this.period = false,
  });
  final Map<String, dynamic> catalog;
  final Map<String, String> states;
  final Map<String, String> values;
  final void Function(String, String) change;
  final bool department,
      academic,
      studentStatus,
      demographics,
      interests,
      period;
  String current(String key) => values[key] ?? '';

  @override
  Widget build(BuildContext context) {
    final universities = adminRows(catalog['universities']).where(
      (u) =>
          current('departmentId').isEmpty ||
          (u['locations'] as Map?)?.containsKey(current('departmentId')) ==
              true,
    );
    final careers = <String, String>{};
    if (current('universityId').isNotEmpty) {
      for (final offer in adminRows(catalog['offerings'])) {
        if (offer['universityId'] == current('universityId') &&
            (current('departmentId').isEmpty ||
                offer['departmentId'] == current('departmentId'))) {
          careers.addAll(
            Map<String, String>.from(offer['careers'] as Map? ?? {}),
          );
        }
      }
    }
    Widget select(String key, String label, Map<String, String> options) =>
        AdminSelect(
          label,
          current(key),
          options,
          (value) => change(key, value),
        );
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (department)
          select(
            'departmentId',
            'Departamento',
            adminOptions(catalog['departments']),
          ),
        if (academic) ...[
          select(
            'universityId',
            'Universidad',
            adminOptions(universities.toList()),
          ),
          select('careerId', 'Carrera', careers),
        ],
        if (demographics)
          select('gender', 'Género', const {
            'Mujer': 'Mujer',
            'Hombre': 'Hombre',
            'Prefiero no decirlo': 'Prefiero no decirlo',
          }),
        if (studentStatus) select('status', 'Estado', states),
        if (interests) ...[
          select(
            'categoryId',
            'Categoría',
            adminOptions(catalog['categories']),
          ),
          select(
            'interestId',
            'Interés',
            adminOptions(
              adminRows(catalog['interests'])
                  .where(
                    (i) =>
                        current('categoryId').isEmpty ||
                        i['categoryId'] == current('categoryId'),
                  )
                  .toList(),
            ),
          ),
        ],
        if (period) ...[
          AdminDateFilter(
            'Desde',
            current('from'),
            (value) => change('from', value),
          ),
          AdminDateFilter(
            'Hasta',
            current('to'),
            (value) => change('to', value),
          ),
        ],
      ],
    );
  }
}

class AdminDateFilter extends StatelessWidget {
  const AdminDateFilter(this.label, this.value, this.change, {super.key});
  final String label, value;
  final ValueChanged<String> change;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    icon: const Icon(Icons.calendar_today_outlined, size: 16),
    label: Text(value.isEmpty ? label : '$label $value'),
    onPressed: () async {
      final result = await showDatePicker(
        context: context,
        initialDate: DateTime.tryParse(value) ?? DateTime.now(),
        firstDate: DateTime(2020),
        lastDate: DateTime(DateTime.now().year + 5),
      );
      if (result != null) change(result.toIso8601String().substring(0, 10));
    },
  );
}

class AdminBars extends StatelessWidget {
  const AdminBars(this.rows, {super.key});
  final List<Map<String, dynamic>> rows;
  @override
  Widget build(BuildContext context) => rows.isEmpty
      ? const Text('Sin registros para los filtros seleccionados.')
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, row) in rows.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(itemValue(row['label']))),
                        Text(
                          '${row['count']} · ${(row['percent'] as num? ?? 0).toStringAsFixed(1)} %',
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      color: adminChartColors[index % adminChartColors.length],
                      value: ((row['percent'] as num? ?? 0) / 100)
                          .clamp(0.0, 1.0)
                          .toDouble(),
                      minHeight: 6,
                      borderRadius: const BorderRadius.all(Radius.circular(4)),
                    ),
                  ],
                ),
              ),
          ],
        );
}

Future<T?> adminDialog<T>(
  BuildContext context,
  String title,
  List<Widget> children,
) => showDialog<T>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: Text(title),
    content: SizedBox(
      width: 550,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: children,
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(dialogContext),
        child: const Text('Cerrar'),
      ),
    ],
  ),
);

class AdminEditDialog extends StatefulWidget {
  const AdminEditDialog({
    super.key,
    required this.title,
    required this.fields,
    required this.save,
    this.options = const {},
    this.initial = const {},
    this.confirm = 'Guardar',
  });
  final String title, confirm;
  final Map<String, String> fields, initial;
  final Map<String, Map<String, String>> options;
  final Future<void> Function(Map<String, String>) save;
  @override
  State<AdminEditDialog> createState() => _AdminEditDialogState();
}

class _AdminEditDialogState extends State<AdminEditDialog> {
  late final values = {...widget.initial};
  late String reason = widget.initial['reason'] ?? '';
  final form = GlobalKey<FormState>();
  bool busy = false;
  String? error;
  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    form.currentState!.save();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.save(values);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = '$e';
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 370,
        child: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final field in widget.fields.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: widget.options.containsKey(field.key)
                        ? DropdownButtonFormField<String>(
                            initialValue: values[field.key],
                            decoration: InputDecoration(labelText: field.value),
                            isExpanded: true,
                            items: [
                              for (final option
                                  in widget.options[field.key]!.entries)
                                DropdownMenuItem(
                                  value: option.key,
                                  child: Text(
                                    option.value,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: busy
                                ? null
                                : (value) => values[field.key] = value ?? '',
                            validator: (value) => (value ?? '').isEmpty
                                ? 'Selecciona una opción.'
                                : null,
                          )
                        : TextFormField(
                            initialValue: values[field.key],
                            enabled: !busy,
                            minLines: field.key == 'reason' ? 2 : 1,
                            maxLines: field.key == 'reason' ? 4 : 1,
                            onChanged: field.key == 'reason'
                                ? (value) => setState(() => reason = value)
                                : null,
                            decoration: InputDecoration(labelText: field.value),
                            validator: (value) =>
                                (value?.trim().length ?? 0) <
                                    (field.key == 'reason' ? 3 : 2)
                                ? 'Completa este campo.'
                                : null,
                            onSaved: (value) =>
                                values[field.key] = value!.trim(),
                          ),
                  ),
                if (error != null) Text(error!),
                if (busy) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed:
              busy ||
                  widget.fields.containsKey('reason') &&
                      reason.trim().length < 3
              ? null
              : save,
          child: Text(widget.confirm),
        ),
      ],
    ),
  );
}
