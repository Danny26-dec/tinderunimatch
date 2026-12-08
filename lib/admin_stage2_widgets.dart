import 'package:flutter/material.dart';

import 'dart:math' as math;

import 'event_time.dart';
import 'match_visuals.dart';
import 'match_theme.dart';

typedef AdminRequest = Future<Map<String, dynamic>> Function(
  String,
  Map<String, dynamic>,
);

const adminPath = '/admin/stage2';
final adminFirstRecordDay = DateTime(2026, 11, 14);
const metricLabels = {
  'moderation': 'Bloqueos y Matches eliminados',
  'general': 'Informe general de MatchU',
  'students': 'Estudiantes registrados',
  'accountStates': 'Estado de las cuentas',
  'universities': 'Universidades',
  'careers': 'Carreras',
  'departments': 'Departamentos',
  'gender': 'Género',
  'ages': 'Edades',
  'categories': 'Categorías de intereses',
  'interests': 'Intereses',
  'zodiac': 'Signos zodiacales',
  'hobbies': 'Hobbies',
  'likeRanking': 'Estudiantes con más intereses recibidos',
  'sentLikeRanking': 'Estudiantes con más intereses enviados',
  'pendingInterests': 'Intereses pendientes',
  'registrationTimeline': 'Registros por mes',
  'activityTimeline': 'Actividad de Descubrir y moderación por mes',
  'matchTimeline': 'Matches confirmados por mes',
  'interactionComparison': 'Interacciones registradas',
  'individualTimeline': 'Actividad por fecha',
  'passTimeline': 'Pass por mes',
  'verificationTimeline': 'Solicitudes por mes',
  'rejectionReasons': 'Motivos de rechazo',
  'complaintTimeline': 'Denuncias por mes',
  'complaintReasons': 'Motivos de denuncia',
  'complaintActions': 'Medidas aplicadas',
  'conversationParticipation': 'Mensajes por participante',
  'verifications': 'Verificaciones',
  'like': 'Matches enviados',
  'pass': 'PASS',
  'matches': 'Matches confirmados',
  'conversations': 'Conversaciones',
  'messages': 'Mensajes',
  'matchRanking': 'Estudiantes con más Matches',
  'messageRanking': 'Estudiantes con más mensajes',
  'complaints': 'Denuncias',
  'sanctions': 'Suspendidos o bloqueados',
  'activity': 'Actividad del equipo',
};
const metricDescriptions = {
  'students': 'Cuentas incluidas en el período seleccionado.',
  'accountStates': 'Estado actual de las cuentas incluidas.',
  'universities': 'Estudiantes distribuidos por universidad.',
  'careers': 'Estudiantes distribuidos por carrera.',
  'departments': 'Estudiantes distribuidos por departamento.',
  'gender': 'Perfiles distribuidos por género registrado.',
  'ages': 'Perfiles distribuidos por edad registrada.',
  'interests': 'Selecciones de intereses en las preferencias.',
  'hobbies': 'Selecciones de hobbies en las preferencias.',
  'zodiac': 'Perfiles distribuidos por signo registrado.',
  'like': 'Solicitudes de Match enviadas en el período.',
  'pendingInterests': 'Solicitudes que esperan respuesta.',
  'pass': 'Decisiones Pass registradas en el período.',
  'matches': 'Conexiones aceptadas mutuamente.',
  'conversations': 'Conversaciones con mensajes en el período.',
  'messages': 'Mensajes enviados en el período seleccionado.',
  'verifications': 'Solicitudes distribuidas por estado.',
  'complaints': 'Denuncias distribuidas por estado.',
  'sanctions': 'Cuentas suspendidas o bloqueadas.',
};
const adminReportTypes = {
  'pendingInterests': 'Intereses pendientes',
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
  'like': 'Matches enviados',
  'pass': 'PASS',
  'matches': 'Matches confirmados',
  'messages': 'Mensajes',
  'complaints': 'Denuncias',
  'sanctions': 'Suspendidos',
};
List<Color> adminGraphColors(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? [
        MatchColors.luminous,
        Color.lerp(MatchColors.nightPurple, MatchColors.lilac, .48)!,
        MatchColors.lilac,
        Color.lerp(MatchColors.nightRose, MatchColors.pink, .3)!,
        MatchColors.pink,
      ]
    : const [
        MatchColors.purple,
        MatchColors.lightText,
        MatchColors.rose,
        MatchColors.selected,
        MatchColors.plum,
      ];

Color adminTint(BuildContext context, int index) {
  final theme = Theme.of(context);
  final dark = theme.brightness == Brightness.dark;
  final colors = dark
      ? const [
          MatchColors.nightPurple,
          MatchColors.nightRose,
          MatchColors.plum,
          MatchColors.nightCard,
          MatchColors.luminous,
          MatchColors.lilac,
        ]
      : const [
          MatchColors.lilac,
          MatchColors.pink,
          MatchColors.white,
          MatchColors.selected,
          MatchColors.purple,
          MatchColors.rose,
        ];
  return Color.alphaBlend(
    colors[index % colors.length].withValues(
      alpha: dark
          ? .16
          : index % colors.length < 3
          ? .4
          : .09,
    ),
    theme.colorScheme.surface,
  );
}

const studentStates = {
  'blocked': 'Bloqueada',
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
    studentStates[value] ?? otherStates[value] ?? 'No disponible';

List<Map<String, dynamic>> adminRows(dynamic value) => (value as List? ?? [])
    .whereType<Map>()
    .map(Map<String, dynamic>.from)
    .toList();
Map<String, String> adminOptions(dynamic value) => {
  for (final row in adminRows(value)) '${row['id']}': '${row['label']}',
};
String itemValue(dynamic value) => switch (value) {
  null || '' || 'null' || 'undefined' => '—',
  List list => list.isEmpty ? '—' : list.join(', '),
  _ => '$value',
};
String adminDate(dynamic value) => value == null
    ? '—'
    : laPazTime(value).replaceFirst('America/La_Paz', 'hora de Bolivia');
String adminActivityDate(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '')
      ?.toUtc()
      .subtract(const Duration(hours: 4));
  if (date == null) return 'No disponible';
  String pad(int i) => i.toString().padLeft(2, '0');
  return '${pad(date.day)}/${pad(date.month)}/${date.year} — ${date.hour % 12 == 0 ? 12 : date.hour % 12}:${pad(date.minute)} ${date.hour < 12 ? 'a. m.' : 'p. m.'}';
}

List<String> adminActivityDateParts(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '')
      ?.toUtc()
      .subtract(const Duration(hours: 4));
  if (date == null) return const ['Fecha: No disponible', ''];
  String pad(int i) => i.toString().padLeft(2, '0');
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final suffix = date.hour < 12 ? 'a. m.' : 'p. m.';
  return [
    'Fecha: ${pad(date.day)}/${pad(date.month)}/${date.year}',
    'Hora: $hour:${pad(date.minute)} $suffix',
  ];
}

String people(dynamic value) =>
    adminRows(value).map((m) => m['name']).join(' · ');

class AdminTabs extends StatelessWidget {
  const AdminTabs(this.options, this.value, this.onChanged, {super.key});
  final Map<String, String> options;
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final (index, option) in options.entries.indexed)
        ChoiceChip(
          backgroundColor: adminTint(context, index),
          label: Text(option.value),
          selected: option.key == value,
          onSelected: (_) => onChanged(option.key),
        ),
    ],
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
      backgroundColor: adminTint(context, value.isEmpty ? 2 : 4),
      items: [
        DropdownMenuItem(value: '', child: Text(emptyLabel)),
        for (final option in options.entries)
          DropdownMenuItem(value: option.key, child: Text(option.value)),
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
    this.careerLabel = 'Carrera',
    this.studentStatus = false,
    this.states = studentStates,
    this.demographics = false,
    this.interests = false,
    this.period = false,
  });
  final Map<String, dynamic> catalog;
  final Map<String, String> states;
  final Map<String, String> values;
  final String careerLabel;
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
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 10.0;
        final fieldWidth = box.maxWidth < 520 ? box.maxWidth : 195.0;
        Widget select(String key, String label, Map<String, String> options) =>
            AdminSelect(
              label,
              current(key),
              options,
              (value) => change(key, value),
              width: fieldWidth,
            );
        return Wrap(
          spacing: gap,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.start,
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
              select('careerId', careerLabel, careers),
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
            if (period)
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  AdminDateFilter(
                    'Desde',
                    current('from'),
                    (value) => change('from', value),
                    maximum: DateTime.tryParse(current('to')),
                  ),
                  AdminDateFilter(
                    'Hasta',
                    current('to'),
                    (value) => change('to', value),
                    minimum: DateTime.tryParse(current('from')),
                  ),
                ],
              ),
          ],
        );
      },
    );
  }
}

DateTime adminToday() {
  final now = DateTime.now().toUtc().subtract(const Duration(hours: 4));
  return DateTime(now.year, now.month, now.day);
}

String adminDateInput(DateTime day) => day.toIso8601String().substring(0, 10);

String adminDateDisplay(String value) {
  final date = DateTime.tryParse(value);
  if (date == null || adminDateInput(date) != value) return value;
  String pad(int part) => part.toString().padLeft(2, '0');
  return '${pad(date.day)}/${pad(date.month)}/${date.year}';
}

String? adminPeriodError(String from, String to) {
  final today = adminDateInput(adminToday());
  bool valid(String value) {
    if (value.isEmpty) return true;
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return false;
    final date = DateTime.tryParse(value);
    return date != null && adminDateInput(date) == value;
  }

  if (!valid(from) || !valid(to)) return 'Selecciona una fecha válida.';
  if (from.isNotEmpty &&
          from.compareTo(adminDateInput(adminFirstRecordDay)) < 0 ||
      to.isNotEmpty && to.compareTo(adminDateInput(adminFirstRecordDay)) < 0) {
    return 'La fecha es anterior al inicio de los registros.';
  }
  if (from.isNotEmpty && from.compareTo(today) > 0 ||
      to.isNotEmpty && to.compareTo(today) > 0) {
    return 'No puedes seleccionar una fecha futura.';
  }
  if (from.isNotEmpty && to.isNotEmpty && from.compareTo(to) > 0) {
    return 'La fecha Desde no puede ser posterior a la fecha Hasta.';
  }
  return null;
}

class AdminDateFilter extends StatelessWidget {
  const AdminDateFilter(
    this.label,
    this.value,
    this.change, {
    super.key,
    this.minimum,
    this.maximum,
  });
  final String label, value;
  final DateTime? minimum, maximum;
  final ValueChanged<String> change;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    icon: const Icon(Icons.calendar_today_outlined, size: 16),
    label: Text(value.isEmpty ? label : '$label ${adminDateDisplay(value)}'),
    onPressed: () async {
      final today = adminToday();
      final end = maximum == null || maximum!.isAfter(today) ? today : maximum!;
      final requestedStart = minimum ?? adminFirstRecordDay;
      final start = requestedStart.isBefore(adminFirstRecordDay)
          ? adminFirstRecordDay
          : requestedStart.isAfter(end)
          ? end
          : requestedStart;
      final selected = DateTime.tryParse(value) ?? end;
      final result = await showDatePicker(
        context: context,
        currentDate: today,
        initialDate: selected.isBefore(start)
            ? start
            : selected.isAfter(end)
            ? end
            : selected,
        firstDate: start,
        lastDate: end,
        helpText: 'Seleccionar fecha',
        cancelText: 'Cancelar',
        confirmText: 'Aceptar',
      );
      if (result != null && context.mounted) change(adminDateInput(result));
    },
  );
}

class AdminSurface extends StatelessWidget {
  const AdminSurface({super.key, required this.child, this.accent = 0});
  final Widget child;
  final int accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surface = theme.colorScheme.surface;
    return Container(
      padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 12 : 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [adminTint(context, accent), surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: MatchColors.selected.withValues(alpha: .09),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

typedef AdminRecord = ({
  String title,
  String detail,
  Object? status,
  List<Widget> actions,
});

class AdminRecordList extends StatelessWidget {
  const AdminRecordList(this.records, {super.key});

  final List<AdminRecord> records;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final withStatus = records.any((record) => record.status != null);
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 620;
        return Material(
          color: colors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: colors.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wide)
                Container(
                  color: colors.surfaceContainerHighest,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: DefaultTextStyle.merge(
                    style: theme.textTheme.labelLarge,
                    child: Row(
                      children: [
                        const Expanded(flex: 3, child: Text('Registro')),
                        const Expanded(flex: 5, child: Text('Detalle')),
                        if (withStatus)
                          const SizedBox(
                            width: 118,
                            child: Text('Estado actual'),
                          ),
                        const SizedBox(
                          width: 102,
                          child: Text('Acciones', textAlign: TextAlign.end),
                        ),
                      ],
                    ),
                  ),
                ),
              for (final (index, record) in records.indexed)
                Ink(
                  padding: EdgeInsets.symmetric(
                    horizontal: box.maxWidth < 620 ? 12 : 14,
                    vertical: box.maxWidth < 620 ? 11 : 7,
                  ),
                  decoration: BoxDecoration(
                    color: index.isEven
                        ? colors.surface
                        : Color.lerp(
                            colors.surface,
                            colors.surfaceContainerHighest,
                            .22,
                          ),
                    border: Border(
                      bottom: BorderSide(color: colors.outlineVariant),
                    ),
                  ),
                  child: wide
                      ? Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 10),
                                child: Text(
                                  record.title,
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 5,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 10),
                                child: Text(record.detail),
                              ),
                            ),
                            if (withStatus)
                              SizedBox(
                                width: 118,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: record.status == null
                                      ? null
                                      : AdminStatusTag(record.status),
                                ),
                              ),
                            SizedBox(
                              width: 102,
                              child: Wrap(
                                alignment: WrapAlignment.end,
                                children: record.actions,
                              ),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              record.title,
                              style: theme.textTheme.titleSmall,
                            ),
                            if (record.detail.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(record.detail),
                            ],
                            if (record.status != null) ...[
                              const SizedBox(height: 7),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: AdminStatusTag(record.status),
                              ),
                            ],
                            if (record.actions.isNotEmpty) ...[
                              const SizedBox(height: 5),
                              Align(
                                alignment: Alignment.centerRight,
                                child: MatchOptionWrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: record.actions,
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class AdminStatusTag extends StatelessWidget {
  const AdminStatusTag(this.status, {super.key});

  final Object? status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final (background, foreground) = switch (status) {
      'active' || 'approved' || 'resolved' =>
        dark
            ? (const Color(0xFF174A37), const Color(0xFF8CE0B3))
            : (const Color(0xFFE0F4E8), MatchColors.success),
      'pending' || 'in_review' =>
        dark
            ? (const Color(0xFF5A4217), const Color(0xFFFFD66E))
            : (const Color(0xFFFFF2CC), MatchColors.warning),
      'blocked' || 'suspended' || 'rejected' =>
        dark
            ? (const Color(0xFF57243A), const Color(0xFFFFA1B6))
            : (const Color(0xFFFCE4E8), MatchColors.alert),
      _ => (
        theme.colorScheme.surfaceContainerHigh,
        theme.colorScheme.onSurface,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: foreground.withValues(alpha: .35)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          adminState(status),
          style: theme.textTheme.labelMedium?.copyWith(
            color: foreground,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class AdminGrid extends StatelessWidget {
  const AdminGrid(this.children, {super.key, this.minimumWidth = 285});
  final List<Widget> children;
  final double minimumWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = 12.0;
      final columns = math.min(
        math.max(1, children.length),
        math.max(1, ((box.maxWidth + gap) / (minimumWidth + gap)).floor()),
      );
      final width = (box.maxWidth - (columns - 1) * gap) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class AdminBars extends StatelessWidget {
  const AdminBars(this.rows, {super.key});
  final List<Map<String, dynamic>> rows;
  @override
  Widget build(BuildContext context) {
    final colors = adminGraphColors(context);
    final scheme = Theme.of(context).colorScheme;
    final max = rows.fold<num>(
      1,
      (max, row) => math.max(max, row['count'] as num? ?? 0),
    );
    return rows.isEmpty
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
                            row['percent'] is num
                                ? '${row['count']} · ${(row['percent'] as num).toStringAsFixed(1)} %'
                                : '${row['count']}',
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        color: colors[index % colors.length],
                        backgroundColor: Color.alphaBlend(
                          scheme.onSurface.withValues(alpha: .10),
                          scheme.surface,
                        ),
                        stopIndicatorColor: Colors.transparent,
                        value:
                            (row['percent'] is num
                                    ? (row['percent'] as num) / 100
                                    : (row['count'] as num? ?? 0) / max)
                                .clamp(0.0, 1.0)
                                .toDouble(),
                        minHeight: 6,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
  }
}

class AdminChart extends StatelessWidget {
  const AdminChart(this.metric, this.rows, {super.key, this.showTotal = false});
  final String metric;
  final List<Map<String, dynamic>> rows;
  final bool showTotal;
  @override
  Widget build(BuildContext context) {
    if (!rows.any((row) => (row['count'] as num? ?? 0) > 0)) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('Sin registros en este período.'),
      );
    }
    final temporal = metric.endsWith('Timeline');
    final circular = [
      'students',
      'accountStates',
      'gender',
      'zodiac',
      'verifications',
      'complaints',
      'matches',
    ].contains(metric);
    final counts = rows
        .map((r) => (r['count'] as num? ?? 0).toDouble())
        .toList();
    if (!temporal && !circular) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (metric == 'interactionComparison')
            const Text(
              'Los intereses pendientes están incluidos en los intereses enviados.',
            ),
          AdminBars(rows),
        ],
      );
    }
    final palette = adminGraphColors(context);
    final colors = metric == 'accountStates'
        ? [
            for (final (index, row) in rows.indexed)
              switch ('${row['label']}'.toLowerCase()) {
                final value
                    when value.contains('active') || value.contains('activa') =>
                  MatchColors.success,
                final value
                    when value.contains('pending') ||
                        value.contains('pendiente') ||
                        value.contains('review') ||
                        value.contains('revisi') =>
                  MatchColors.warning,
                final value
                    when value.contains('reject') ||
                        value.contains('rechaz') ||
                        value.contains('block') ||
                        value.contains('bloque') ||
                        value.contains('suspend') =>
                  MatchColors.alert,
                _ => palette[index % palette.length],
              },
          ]
        : palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: SizedBox(
            width: temporal
                ? 340
                : showTotal
                ? 158
                : 120,
            height: showTotal && !temporal ? 154 : 100,
            child: CustomPaint(
              painter: _DistributionPainter(counts, temporal, colors),
              child: showTotal && !temporal
                  ? Center(
                      child: Text(
                        counts
                            .fold<double>(0, (sum, count) => sum + count)
                            .toStringAsFixed(0),
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    )
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            for (final (index, row) in rows.indexed)
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '● ',
                      style: TextStyle(
                        color: colors[temporal ? 0 : index % colors.length],
                      ),
                    ),
                    TextSpan(
                      text: "${itemValue(row['label'])} · ${row['count']}",
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _DistributionPainter extends CustomPainter {
  const _DistributionPainter(this.counts, this.temporal, this.colors);
  final List<Color> colors;
  final List<double> counts;
  final bool temporal;
  @override
  void paint(Canvas canvas, Size size) {
    if (temporal) {
      final max = counts.reduce(math.max);
      final points = [
        for (final (i, n) in counts.indexed)
          Offset(
            8 +
                (size.width - 16) *
                    (counts.length == 1 ? 0.5 : i / (counts.length - 1)),
            size.height - 8 - (size.height - 16) * n / max,
          ),
      ];
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final p in points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      final paint = Paint()
        ..color = colors.first
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      canvas.drawPath(path, paint);
      for (final p in points) {
        canvas.drawCircle(p, 3, paint..style = PaintingStyle.fill);
      }
      return;
    }
    final total = counts.fold<double>(0, (sum, n) => sum + n);
    var angle = -math.pi / 2;
    final diameter = size.shortestSide;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: diameter * .40,
    );
    for (final (i, n) in counts.indexed) {
      final sweep = 2 * math.pi * n / total;
      canvas.drawArc(
        rect,
        angle,
        sweep,
        false,
        Paint()
          ..color = colors[i % colors.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = diameter * .14,
      );
      angle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DistributionPainter old) =>
      old.counts != counts || old.temporal != temporal || old.colors != colors;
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

class AdminStatsButton extends StatelessWidget {
  const AdminStatsButton({
    super.key,
    required this.type,
    required this.request,
    this.filters = const {},
  });
  final String type;
  final AdminRequest request;
  final Map<String, dynamic> filters;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    icon: const Icon(Icons.bar_chart),
    label: const Text('Ver estadísticas'),
    onPressed: () {
      final query = {...filters, 'type': type}
        ..remove('offset')
        ..remove('cursor');
      final data = request('$adminPath/statistics', query);
      adminDialog<
        void
      >(context, 'Estadísticas · ${metricLabels[type] ?? type}', [
        FutureBuilder<Map<String, dynamic>>(
          future: data,
          builder: (context, snapshot) {
            if (snapshot.hasError) return Text('${snapshot.error}');
            final result = snapshot.data;
            if (result == null) return const LinearProgressIndicator();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (result['catalogTotal'] != null)
                  Text(
                    "Total registrado en catálogo: ${result['catalogTotal']}",
                  ),
                if ([
                  'students',
                  'universities',
                  'careers',
                  'departments',
                  'interests',
                  'hobbies',
                  'zodiac',
                ].contains(type))
                  Text("Estudiantes en el filtro: ${result['studentTotal']}"),
                if (!['universities', 'careers', 'departments'].contains(type))
                  Text("Total: ${result['counts']?[type] ?? 0}"),
                if (type == 'conversations')
                  if (result['overview'] case Map overview)
                    Text(
                      "Mensajes: ${overview['messages']} · Promedio: ${(overview['average'] as num).toStringAsFixed(1)}",
                    ),
                for (final chart
                    in (result['charts'] as Map? ?? {}).entries) ...[
                  const SizedBox(height: 12),
                  Text(
                    metricLabels[chart.key] ?? chart.key,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  AdminChart(chart.key.toString(), adminRows(chart.value)),
                  if (adminRows(chart.value).isNotEmpty)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Grupo')),
                          DataColumn(label: Text('Cantidad'), numeric: true),
                          DataColumn(label: Text('%'), numeric: true),
                        ],
                        rows: [
                          for (final row in adminRows(chart.value))
                            DataRow(
                              cells: [
                                DataCell(Text(itemValue(row['label']))),
                                DataCell(Text(itemValue(row['count']))),
                                DataCell(
                                  Text(
                                    (row['percent'] as num? ?? 0)
                                        .toStringAsFixed(1),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      ]);
    },
  );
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
