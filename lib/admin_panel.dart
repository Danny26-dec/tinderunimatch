import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'admin_catalog_page.dart';
import 'admin_data_pages.dart';
import 'admin_moderation_pages.dart';
import 'admin_stage2_widgets.dart';
import 'auth_service.dart';
import 'backend.dart';
import 'match_visuals.dart';

const adminModules = [
  'Dashboard',
  'Usuarios',
  'Universidades',
  'Verificaciones',
  'Interacciones',
  'Denuncias',
  'Reportes',
];
const _icons = [
  Icons.dashboard_outlined,
  Icons.people_outline,
  Icons.school_outlined,
  Icons.verified_user_outlined,
  Icons.swap_horiz,
  Icons.flag_outlined,
  Icons.description_outlined,
];
const _permissions = [
  'dashboard',
  'users',
  'categories',
  'verifications',
  'dashboard',
  'reports',
  'operationalReports',
];
const _academic = {
  'university': 'Universidades',
  'career': 'Carreras',
  'department': 'Departamentos',
};
const _interactions = {
  'like': 'Intereses enviados',
  'pendingInterests': 'Intereses pendientes',
  'pass': 'PASS',
  'matches': 'Matches confirmados',
  'conversations': 'Mensajes',
  'moderation': 'Bloqueos y Matches eliminados',
  'interest': 'Intereses',
  'zodiac': 'Signos zodiacales',
  'hobbies': 'Hobbies',
};

class AdminPanel extends StatefulWidget {
  const AdminPanel({
    super.key,
    required this.fullAdministration,
    this.permissions = const {},
    this.request = Backend.call,
    this.logout,
    this.adminName,
    this.adminPhoto,
  });
  final String? adminName;
  final Future<Uint8List?>? adminPhoto;
  final AdminRequest request;
  final bool fullAdministration;
  final Set<String> permissions;
  final Future<void> Function()? logout;
  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> {
  late int selected;
  String academic = 'university', interactions = 'like';
  Map<String, dynamic> catalog = {};
  String? catalogError;
  bool catalogBusy = false;

  bool has(String p) =>
      widget.fullAdministration || widget.permissions.contains(p);
  bool allowed(int n) =>
      n == 4 ? has('dashboard') || has('categories') : has(_permissions[n]);

  @override
  void initState() {
    super.initState();
    selected = List.generate(
      adminModules.length,
      (i) => i,
    ).firstWhere(allowed, orElse: () => 0);
    if (!has('dashboard')) interactions = 'interest';
    if (['dashboard', 'users', 'categories', 'operationalReports'].any(has)) {
      refreshCatalog().ignore();
    }
  }

  Future<void> refreshCatalog() async {
    setState(() {
      catalogBusy = true;
      catalogError = null;
    });
    try {
      final response = await widget.request('$adminPath/catalog', {});
      if (mounted) setState(() => catalog = response);
    } catch (e) {
      if (mounted) setState(() => catalogError = '$e');
      rethrow;
    } finally {
      if (mounted) setState(() => catalogBusy = false);
    }
  }

  Future<void> logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Quieres cerrar tu sesión en MatchU?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    try {
      await (widget.logout ?? AuthService().logout)();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Widget module() {
    if (!allowed(selected)) {
      return const Text(
        'Tu cuenta no tiene permisos para consultar estos módulos.',
      );
    }
    final hasCatalogError =
        [1, 2, 4, 6].contains(selected) && catalogError != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminSurface(
          accent: selected,
          child: Row(
            children: [
              Icon(
                _icons[selected],
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  adminModules[selected],
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (hasCatalogError) ...[
          Text(catalogError!),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => refreshCatalog().ignore(),
              child: const Text('Recargar catálogos'),
            ),
          ),
        ],
        if ([1, 2, 4, 6].contains(selected) && catalogBusy)
          const LinearProgressIndicator(),
        switch (selected) {
          0 => AdminDashboardPage(request: widget.request),
          1 => AdminSearchPage(
            key: const ValueKey('users'),
            kind: 'students',
            request: widget.request,
            catalog: catalog,
          ),
          2 => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminTabs(
                _academic,
                academic,
                (v) => setState(() => academic = v),
              ),
              AdminCatalogPage(
                key: ValueKey(academic),
                type: academic,
                catalog: catalog,
                request: widget.request,
                refresh: refreshCatalog,
              ),
            ],
          ),
          3 => AdminModerationPage(
            key: const ValueKey('verifications'),
            request: widget.request,
            verifications: true,
          ),
          4 => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminTabs(
                Map.fromEntries(
                  _interactions.entries.where(
                    (e) => e.key == 'interest'
                        ? has('categories') || has('dashboard')
                        : has('dashboard'),
                  ),
                ),
                interactions,
                (v) => setState(() => interactions = v),
              ),
              if (interactions == 'interest')
                AdminCatalogPage(
                  key: ValueKey(interactions),
                  type: interactions,
                  catalog: catalog,
                  request: widget.request,
                  refresh: refreshCatalog,
                  editable: false,
                )
              else
                AdminSearchPage(
                  key: ValueKey(interactions),
                  kind: interactions,
                  request: widget.request,
                  catalog: catalog,
                  matchOverview: interactions == 'conversations',
                ),
            ],
          ),
          5 => AdminModerationPage(
            key: const ValueKey('complaints'),
            request: widget.request,
            verifications: false,
          ),
          _ => AdminReportsPage(
            request: widget.request,
            catalog: catalog,
            canViewIndividual: has('users'),
          ),
        },
      ],
    );
  }

  Widget menu() {
    final colors = adminGraphColors(context);
    return Material(
      color: adminTint(context, 0),
      borderRadius: BorderRadius.circular(16),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            identity(),
            const Divider(height: 24),
            for (var n = 0; n < adminModules.length; n++)
              ListTile(
                selected: n == selected,
                enabled: allowed(n),
                dense: true,
                visualDensity: VisualDensity.compact,
                selectedTileColor: adminTint(context, n + 1),
                selectedColor: Theme.of(context).colorScheme.onSurface,
                iconColor: Theme.of(context).colorScheme.onSurfaceVariant,
                textColor: Theme.of(context).colorScheme.onSurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
                leading: Icon(
                  _icons[n],
                  size: 19,
                  color: allowed(n) ? colors[n % colors.length] : null,
                ),
                title: Text(adminModules[n]),
                onTap: () => setState(() => selected = n),
              ),
            const Divider(),
            ListTile(
              dense: true,
              leading: const Icon(Icons.logout, size: 19),
              title: const Text('Cerrar sesión'),
              onTap: logout,
            ),
          ],
        ),
      ),
    );
  }

  Widget identity({bool compact = false}) {
    final name = widget.adminName?.trim();
    final avatar = FutureBuilder<Uint8List?>(
      future: widget.adminPhoto,
      builder: (context, snapshot) => CircleAvatar(
        radius: compact ? 21 : 36,
        foregroundImage: snapshot.data == null
            ? null
            : MemoryImage(snapshot.data!),
        child: const Icon(
          Icons.person_outline,
          semanticLabel: 'Fotografía de perfil',
        ),
      ),
    );
    final label = Column(
      crossAxisAlignment: compact
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        if (name != null && name.isNotEmpty)
          Text(
            name,
            textAlign: compact ? TextAlign.start : TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        const Text('Administrador'),
      ],
    );
    return AdminSurface(
      accent: 2,
      child: compact
          ? Row(
              children: [
                avatar,
                const SizedBox(width: 12),
                Expanded(child: label),
              ],
            )
          : Column(children: [avatar, const SizedBox(height: 10), label]),
    );
  }

  Widget compactNavigation() => Row(
    children: [
      Expanded(
        child: CompactDropdown<int>(
          initialValue: selected,
          backgroundColor: adminTint(context, selected),
          key: ValueKey(selected),
          items: [
            for (var n = 0; n < adminModules.length; n++)
              DropdownMenuItem(
                value: n,
                enabled: allowed(n),
                child: Text(adminModules[n]),
              ),
          ],
          onChanged: (value) {
            if (value != null) setState(() => selected = value);
          },
        ),
      ),
      IconButton(
        tooltip: 'Cerrar sesión',
        onPressed: logout,
        icon: const Icon(Icons.logout),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final wide = c.maxWidth >= 805;
      final bounded = c.hasBoundedHeight;
      final content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!wide) ...[
            identity(compact: true),
            const SizedBox(height: 8),
            compactNavigation(),
          ],
          const SizedBox(height: 12),
          module(),
        ],
      );
      return Padding(
        padding: EdgeInsets.all(wide ? 16 : 10),
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 190, child: menu()),
                  const SizedBox(width: 18),
                  Expanded(
                    child: bounded
                        ? SingleChildScrollView(child: content)
                        : content,
                  ),
                ],
              )
            : bounded
            ? SingleChildScrollView(child: content)
            : content,
      );
    },
  );
}
