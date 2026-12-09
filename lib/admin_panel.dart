import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'admin_catalog_page.dart';
import 'admin_data_pages.dart';
import 'admin_moderation_pages.dart';
import 'admin_stage2_widgets.dart';
import 'auth_service.dart';
import 'backend.dart';
import 'match_theme.dart';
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
  'like': 'Matches enviados',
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
  bool allowed(int n) => adminModuleAllowed(
    n,
    fullAdministration: widget.fullAdministration,
    permissions: widget.permissions,
  );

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
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: dark
                    ? const [MatchColors.nightCard, MatchColors.plum]
                    : const [
                        MatchColors.white,
                        MatchColors.pink,
                        MatchColors.lilac,
                      ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: MatchWaves(
              intensity: dark ? .25 : .1,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: dark ? MatchColors.night : MatchColors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Icon(
                          _icons[selected],
                          size: 22,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            adminModules[selected],
                            style: theme.textTheme.headlineSmall,
                          ),
                          if (selected == 0)
                            Text(
                              'Panel de control y análisis de MatchU',
                              style: theme.textTheme.bodyMedium,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
          6 => AdminReportsPage(
            request: widget.request,
            catalog: catalog,
            canViewIndividual: has('users'),
          ),
          _ => const SizedBox.shrink(),
        },
      ],
    );
  }

  Widget menu() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final links = Padding(
      padding: const EdgeInsets.fromLTRB(12, 22, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: EdgeInsets.only(left: 6),
              child: MatchWordmark(size: 28, onDark: true),
            ),
          ),
          const SizedBox(height: 16),
          identity(),
          const Divider(color: Color(0x44FFFFFF), height: 23),
          for (var n = 0; n < adminModules.length; n++)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: ListTile(
                selected: n == selected,
                enabled: allowed(n),
                dense: true,
                selectedTileColor: dark
                    ? MatchColors.selected
                    : MatchColors.rose,
                selectedColor: MatchColors.white,
                iconColor: MatchColors.darkText,
                textColor: MatchColors.darkText,
                horizontalTitleGap: 10,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                leading: Icon(_icons[n], size: 19),
                title: Text(
                  adminModules[n],
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () => setState(() => selected = n),
              ),
            ),
        ],
      ),
    );
    final exit = Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      child: ListTile(
        dense: true,
        horizontalTitleGap: 8,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: MatchColors.luminous.withValues(alpha: .45)),
        ),
        tileColor: MatchColors.sessionExit(dark),
        textColor: MatchColors.onSelected,
        iconColor: MatchColors.onSelected,
        leading: const Icon(Icons.logout_rounded, size: 18),
        title: const Text('Cerrar sesión'),
        onTap: logout,
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(17),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: dark
                ? const [
                    MatchColors.night,
                    MatchColors.nightCard,
                    MatchColors.plum,
                  ]
                : const [
                    MatchColors.plum,
                    MatchColors.selected,
                    MatchColors.rose,
                  ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: MatchWaves(
          intensity: .45,
          child: Material(
            color: Colors.transparent,
            child: LayoutBuilder(
              builder: (context, box) =>
                  box.hasBoundedHeight && box.maxHeight >= 430
                  ? Column(
                      children: [
                        Expanded(child: SingleChildScrollView(child: links)),
                        exit,
                      ],
                    )
                  : SingleChildScrollView(
                      child: Column(children: [links, exit]),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget identity({bool compact = false}) {
    final theme = Theme.of(context);
    final name = widget.adminName?.trim();
    final ink = compact ? theme.colorScheme.onSurface : MatchColors.white;
    final avatar = FutureBuilder<Uint8List?>(
      future: widget.adminPhoto,
      builder: (context, snapshot) => CircleAvatar(
        radius: compact ? 21 : 24,
        backgroundColor: MatchColors.selected,
        foregroundColor: MatchColors.white,
        foregroundImage: snapshot.data == null
            ? null
            : MemoryImage(snapshot.data!),
        child: const Icon(
          Icons.person_outline,
          semanticLabel: 'Fotografía de perfil',
        ),
      ),
    );
    final row = Row(
      children: [
        avatar,
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (name != null && name.isNotEmpty)
                Text(
                  name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              Text(
                'Administrador',
                style: theme.textTheme.bodySmall?.copyWith(color: ink),
              ),
            ],
          ),
        ),
      ],
    );
    return compact
        ? AdminSurface(accent: 2, child: row)
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: row,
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
      IconButton.filled(
        tooltip: 'Cerrar sesión',
        style: IconButton.styleFrom(
          backgroundColor: MatchColors.sessionExit(
            Theme.of(context).brightness == Brightness.dark,
          ),
          foregroundColor: MatchColors.onSelected,
        ),
        onPressed: logout,
        icon: const Icon(Icons.logout_rounded, size: 19),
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
          if (!wide) const SizedBox(height: 10),
          module(),
        ],
      );
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1520),
          child: Padding(
            padding: EdgeInsets.fromLTRB(wide ? 16 : 10, 4, wide ? 16 : 10, 14),
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 220,
                        height: bounded
                            ? (c.maxHeight - 18).clamp(0.0, double.infinity)
                            : null,
                        child: menu(),
                      ),
                      const SizedBox(width: 16),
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
          ),
        ),
      );
    },
  );
}

bool adminModuleAllowed(
  int index, {
  required bool fullAdministration,
  Set<String> permissions = const {},
}) {
  if (index < 0 || index >= adminModules.length) return false;
  if (fullAdministration) return true;
  if (index == 4) {
    return permissions.contains('dashboard') ||
        permissions.contains('categories');
  }
  return permissions.contains(_permissions[index]);
}
