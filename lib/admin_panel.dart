import 'package:flutter/material.dart';

import 'admin_catalog_page.dart';
import 'admin_data_pages.dart';
import 'admin_moderation_pages.dart';
import 'admin_stage2_widgets.dart';
import 'administration_pages.dart' show AdministrationSearchBar;
import 'auth_service.dart';
import 'backend.dart';
import 'match_visuals.dart';

const adminModules = [
  'Dashboard',
  'Usuarios',
  'Universidades',
  'Verificaciones',
  'Interacciones',
  'Matches y chat',
  'Denuncias',
  'Reportes',
];
const _icons = [
  Icons.dashboard_outlined,
  Icons.people_outline,
  Icons.school_outlined,
  Icons.verified_user_outlined,
  Icons.swap_horiz,
  Icons.chat_bubble_outline,
  Icons.flag_outlined,
  Icons.description_outlined,
];
const _permissions = [
  'dashboard',
  'users',
  'categories',
  'verifications',
  'dashboard',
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
  'like': 'Like',
  'pass': 'Pass',
  'matches': 'Match',
  'category': 'Categorías de intereses',
  'interest': 'Intereses',
};
const _chat = {'matches': 'Matches', 'conversations': 'Conversaciones'};

class AdminPanel extends StatefulWidget {
  const AdminPanel({
    super.key,
    required this.superadmin,
    this.permissions = const {},
    this.request = Backend.call,
    this.logout,
  });
  final AdminRequest request;
  final bool superadmin;
  final Set<String> permissions;
  final Future<void> Function()? logout;
  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> {
  late int selected;
  String academic = 'university',
      interactions = 'like',
      chat = 'matches',
      query = '';
  int searchVersion = 0;
  Map<String, dynamic> catalog = {};
  String? catalogError;
  bool catalogBusy = false;

  bool has(String p) => widget.superadmin || widget.permissions.contains(p);
  bool allowed(int n) =>
      n == 4 ? has('dashboard') || has('categories') : has(_permissions[n]);

  @override
  void initState() {
    super.initState();
    selected = List.generate(
      adminModules.length,
      (i) => i,
    ).firstWhere(allowed, orElse: () => 0);
    if (!has('dashboard')) interactions = 'category';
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
        [1, 2, 4, 5, 7].contains(selected) && catalogError != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          adminModules[selected],
          style: Theme.of(context).textTheme.headlineSmall,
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
        if ([1, 2, 4, 5, 7].contains(selected) && catalogBusy)
          const LinearProgressIndicator(),
        switch (selected) {
          0 => AdminDashboardPage(request: widget.request),
          1 => AdminSearchPage(
            key: ValueKey('users-$searchVersion'),
            kind: 'students',
            initialQuery: query,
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
                    (e) => ['category', 'interest'].contains(e.key)
                        ? has('categories')
                        : has('dashboard'),
                  ),
                ),
                interactions,
                (v) => setState(() => interactions = v),
              ),
              if (['category', 'interest'].contains(interactions))
                AdminCatalogPage(
                  key: ValueKey(interactions),
                  type: interactions,
                  catalog: catalog,
                  request: widget.request,
                  refresh: refreshCatalog,
                )
              else
                AdminSearchPage(
                  key: ValueKey(interactions),
                  kind: interactions,
                  request: widget.request,
                  catalog: catalog,
                  matchOverview: false,
                ),
            ],
          ),
          5 => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminTabs(_chat, chat, (v) => setState(() => chat = v)),
              AdminSearchPage(
                key: ValueKey(chat),
                kind: chat,
                request: widget.request,
                catalog: catalog,
              ),
            ],
          ),
          6 => AdminModerationPage(
            key: const ValueKey('complaints'),
            request: widget.request,
            verifications: false,
          ),
          _ => AdminReportsPage(request: widget.request, catalog: catalog),
        },
      ],
    );
  }

  Widget header() => Align(
    alignment: Alignment.centerRight,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AdministrationSearchBar(
        enabled: has('users'),
        onSearch: (value) => setState(() {
          selected = 1;
          query = value;
          searchVersion++;
        }),
      ),
    ),
  );

  Widget menu() => Material(
    color: Theme.of(context).brightness == Brightness.dark
        ? const Color(0xff26172f)
        : const Color(0xff321d3b),
    borderRadius: BorderRadius.circular(16),
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(8, 8, 4, 16),
            child: Row(
              children: [
                Icon(Icons.favorite, color: Color(0xffff8329)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'MatchU',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (var n = 0; n < adminModules.length; n++)
            ListTile(
              selected: n == selected,
              enabled: allowed(n),
              dense: true,
              visualDensity: VisualDensity.compact,
              selectedTileColor: const Color(0xffab432d),
              selectedColor: Colors.white,
              iconColor: allowed(n) ? Colors.white : Colors.white38,
              textColor: allowed(n) ? Colors.white : Colors.white38,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
              leading: Icon(_icons[n], size: 19),
              title: Text(adminModules[n]),
              onTap: () => setState(() => selected = n),
            ),
          const Divider(color: Colors.white24),
          ListTile(
            dense: true,
            textColor: Colors.white,
            iconColor: Colors.white,
            leading: const Icon(Icons.logout, size: 19),
            title: const Text('Cerrar sesión'),
            onTap: logout,
          ),
        ],
      ),
    ),
  );

  Widget compactNavigation() => Row(
    children: [
      Expanded(
        child: CompactDropdown<int>(
          initialValue: selected,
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
          header(),
          if (!wide) ...[const SizedBox(height: 8), compactNavigation()],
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
