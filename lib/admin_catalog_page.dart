import 'package:flutter/material.dart';

import 'admin_stage2_widgets.dart';

class AdminCatalogPage extends StatefulWidget {
  const AdminCatalogPage({
    this.editable = true,
    super.key,
    required this.type,
    required this.catalog,
    required this.request,
    required this.refresh,
  });
  final bool editable;
  final String type;
  final Map<String, dynamic> catalog;
  final AdminRequest request;
  final Future<void> Function() refresh;
  @override
  State<AdminCatalogPage> createState() => _AdminCatalogPageState();
}

class _AdminCatalogPageState extends State<AdminCatalogPage> {
  final filters = <String, String>{};
  Map<String, String> applied = {};
  String? error;
  String get type => widget.type;
  Map<String, dynamic> get catalog => widget.catalog;
  Map<String, String> get departments => adminOptions(catalog['departments']);
  Map<String, String> get universities => adminOptions(catalog['universities']);
  Map<String, String> get categories => adminOptions(catalog['categories']);
  String get title => switch (type) {
    'university' => 'universidad',
    'career' => 'carrera',
    'category' => 'categoría',
    'interest' => 'interés',
    _ => 'departamento',
  };
  List<Map<String, dynamic>> get careers => [
    for (final offer in adminRows(catalog['offerings']))
      for (final career in (offer['careers'] as Map? ?? {}).entries)
        {
          'id': career.key,
          'label': career.value,
          'universityId': offer['universityId'],
          'departmentId': offer['departmentId'],
          'usageId':
              "${offer['universityId']}--${offer['departmentId']}--${career.key}",
        },
  ];
  List<Map<String, dynamic>> get records => switch (type) {
    'university' => [
      for (final u in adminRows(catalog['universities']))
        for (final department in (u['locations'] as Map? ?? {}).keys)
          {...u, 'departmentId': department},
    ],
    'career' => careers,
    'category' => adminRows(catalog['categories']),
    'interest' => adminRows(catalog['interests']),
    _ => adminRows(catalog['departments']),
  };

  void change(String key, String value) => setState(() {
    filters[key] = value;
    if (key == 'departmentId') filters.remove('universityId');
    if (key == 'departmentId' || key == 'universityId') {
      filters.remove('careerId');
    }
    if (key == 'categoryId') filters.remove('interestId');
  });
  bool matches(Map<String, dynamic> row) {
    for (final filter in applied.entries) {
      if (filter.value.isEmpty) continue;
      final key = switch ((type, filter.key)) {
        ('university', 'universityId') ||
        ('career', 'careerId') ||
        ('department', 'departmentId') ||
        ('category', 'categoryId') ||
        ('interest', 'interestId') => 'id',
        _ => filter.key,
      };
      if (row[key] != filter.value) return false;
    }
    return true;
  }

  int usage(String key, dynamic id) {
    final entries = adminRows((catalog['usage'] as Map?)?[key]);
    for (final row in entries) {
      if (row['label'] == id) return row['count'] as int;
    }
    return 0;
  }

  String summary(Map<String, dynamic> row) => switch (type) {
    'university' =>
      "${itemValue(row['acronym'])} · ${itemValue(departments[row['departmentId']])} · ${usage('universityDepartments', "${row['id']}--${row['departmentId']}")} estudiantes",
    'career' =>
      "${itemValue(universities[row['universityId']])} · ${itemValue(departments[row['departmentId']])} · ${usage('careers', row['usageId'])} estudiantes",
    'category' => "${usage('categories', row['id'])} estudiantes",
    'interest' =>
      "${itemValue(categories[row['categoryId']])} · ${usage('interests', row['id'])} estudiantes",
    _ => "${usage('departments', row['id'])} estudiantes",
  };
  Future<void> detail(Map<String, dynamic> row) =>
      adminDialog<void>(context, row['label'], [
        Text(summary(row)),
        if (type == 'university') ...[
          const SizedBox(height: 12),
          const Text('Carreras'),
          for (final career in careers.where(
            (c) =>
                c['universityId'] == row['id'] &&
                c['departmentId'] == row['departmentId'],
          ))
            ListTile(
              dense: true,
              title: Text(career['label']),
              trailing: Text("${usage('careers', career['usageId'])}"),
            ),
        ],
        if (type == 'department') ...[
          const SizedBox(height: 12),
          const Text('Universidades'),
          for (final u in adminRows(
            catalog['universities'],
          ).where((u) => (u['locations'] as Map).containsKey(row['id'])))
            ListTile(
              dense: true,
              title: Text(u['label']),
              trailing: Text(
                "${usage('universityDepartments', "${u['id']}--${row['id']}")}",
              ),
            ),
        ],
        if (type == 'category')
          for (final i in adminRows(
            catalog['interests'],
          ).where((i) => i['categoryId'] == row['id']))
            ListTile(
              dense: true,
              title: Text(i['label']),
              trailing: Text("${usage('interests', i['id'])}"),
            ),
      ]);

  Future<void> edit([Map<String, dynamic>? row]) async {
    final initial = <String, String>{
      if (row != null) 'label': row['label'],
      if (type == 'university' && row != null) 'acronym': row['acronym'] ?? '',
      if (type == 'university' &&
          (row?['departmentId'] ?? filters['departmentId'] ?? '') != '')
        'departmentId': row?['departmentId'] ?? filters['departmentId'],
      if (type == 'career' &&
          row == null &&
          (filters['universityId'] ?? '').isNotEmpty &&
          (filters['departmentId'] ?? '').isNotEmpty)
        'offering': "${filters['universityId']}--${filters['departmentId']}",
      if (type == 'interest' &&
          (row?['categoryId'] ?? filters['categoryId'] ?? '') != '')
        'categoryId': row?['categoryId'] ?? filters['categoryId'],
    };
    final offerings = {
      for (final u in adminRows(catalog['universities']))
        for (final department in (u['locations'] as Map? ?? {}).keys)
          "${u['id']}--$department":
              "${u['acronym'] ?? u['label']} · ${departments[department]}",
    };
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AdminEditDialog(
        title: row == null ? 'Agregar $title' : 'Editar $title',
        fields: {
          'label': type == 'university' ? 'Nombre oficial' : 'Nombre',
          if (type == 'university') 'acronym': 'Sigla',
          if (type == 'university' && row == null)
            'departmentId': 'Departamento',
          if (type == 'career' && row == null)
            'offering': 'Universidad y departamento',
          if (type == 'interest' && row == null) 'categoryId': 'Categoría',
        },
        options: {
          'departmentId': departments,
          'offering': offerings,
          'categoryId': categories,
        },
        initial: initial,
        save: (values) async {
          final offering = values['offering']?.split('--');
          await widget.request('$adminPath/save', {
            'type': type,
            'label': values['label'],
            if (row != null) 'id': row['id'],
            if (type == 'university') ...{
              'acronym': values['acronym'],
              'departmentId': row?['departmentId'] ?? values['departmentId'],
            },
            if (type == 'career') ...{
              'universityId': row?['universityId'] ?? offering!.first,
              'departmentId': row?['departmentId'] ?? offering!.last,
            },
            if (type == 'interest')
              'categoryId': row?['categoryId'] ?? values['categoryId'],
          });
        },
      ),
    );
    if (saved != true || !mounted) return;
    try {
      await widget.refresh();
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = records.where(matches).toList()
      ..sort((a, b) => '${a['label']}'.compareTo('${b['label']}'));
    final academic = ['university', 'career', 'department'].contains(type);
    final scopedUniversities = adminRows(catalog['universities'])
        .where(
          (u) =>
              (filters['departmentId'] ?? '').isEmpty ||
              (u['locations'] as Map).containsKey(filters['departmentId']),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: AdminStatsButton(
                  type:
                      const {
                        'university': 'universities',
                        'career': 'careers',
                        'department': 'departments',
                        'interest': 'interests',
                      }[type] ??
                      'interests',
                  request: widget.request,
                  filters: applied,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (type == 'university') ...[
                    AdminSelect(
                      'Departamento',
                      filters['departmentId'] ?? '',
                      departments,
                      (v) => change('departmentId', v),
                    ),
                    AdminSelect(
                      'Universidad',
                      filters['universityId'] ?? '',
                      adminOptions(scopedUniversities),
                      (v) => change('universityId', v),
                    ),
                  ] else
                    AdminFilters(
                      catalog: catalog,
                      values: filters,
                      change: change,
                      department: academic,
                      academic: type == 'career',
                    ),
                  if (type == 'category')
                    AdminSelect(
                      'Categoría',
                      filters['categoryId'] ?? '',
                      categories,
                      (v) => change('categoryId', v),
                    ),
                  if (type == 'interest')
                    AdminSelect(
                      'Interés',
                      filters['interestId'] ?? '',
                      adminOptions(
                        adminRows(catalog['interests'])
                            .where(
                              (i) =>
                                  (filters['categoryId'] ?? '').isEmpty ||
                                  i['categoryId'] == filters['categoryId'],
                            )
                            .toList(),
                      ),
                      (v) => change('interestId', v),
                    ),
                  OutlinedButton(
                    onPressed: () => setState(() {
                      filters.clear();
                      applied = {};
                    }),
                    child: const Text('Limpiar'),
                  ),
                  FilledButton(
                    onPressed: () => setState(() => applied = {...filters}),
                    child: const Text('Buscar'),
                  ),
                  if (type != 'department' && widget.editable)
                    FilledButton.tonalIcon(
                      onPressed: () => edit(),
                      icon: const Icon(Icons.add),
                      label: const Text('Agregar'),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (error != null) Text(error!),
        if (rows.isEmpty)
          const Text('Sin registros para los filtros seleccionados.'),
        if (rows.isNotEmpty)
          AdminRecordList([
            for (final row in rows)
              (
                title: itemValue(row['label']),
                detail: summary(row),
                status: null,
                actions: [
                  IconButton(
                    tooltip: 'Ver detalle',
                    icon: const Icon(Icons.visibility_outlined, size: 19),
                    onPressed: () => detail(row),
                  ),
                  if (type != 'department' &&
                      row['fixed'] != true &&
                      widget.editable)
                    IconButton(
                      tooltip: 'Editar',
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      onPressed: () => edit(row),
                    ),
                ],
              ),
          ]),
      ],
    );
  }
}
