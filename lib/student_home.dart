import 'dart:async';

import 'match_experience.dart';
import 'social_pages.dart';
import 'match_visuals.dart';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'media_uploader.dart';
import 'profile_preview.dart';
import 'profile_repository.dart';

class StudentHome extends StatefulWidget {
  const StudentHome({super.key});
  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  int tab = 0;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? matchNotices;
  final visited = <String>{};
  final opened = DateTime.now().subtract(const Duration(seconds: 60));
  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser!.uid;
    matchNotices = FirebaseFirestore.instance
        .collection('notifications')
        .where('recipientUid', isEqualTo: uid)
        .snapshots()
        .listen((snapshot) async {
          for (final notice in snapshot.docs) {
            final n = notice.data(), at = n['createdAt'];
            if (n['type'] != 'match' ||
                at is! Timestamp ||
                at.toDate().isBefore(opened) ||
                n['entityId'] is! String ||
                !visited.add(n['entityId'])) {
              continue;
            }
            try {
              final id = n['entityId'] as String,
                  match = await FirebaseFirestore.instance
                      .doc('matches/$id')
                      .get();
              final m = match.data();
              if (!mounted || m?['active'] != true) continue;
              final other = (m!['members'] as List).firstWhere((v) => v != uid);
              final name = m['names']?[other] ?? 'Match';
              final chat = await showMatchExperience(
                context,
                uid: uid,
                matchId: id,
              );
              if (chat && mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => SocialChat(matchId: id, name: name),
                  ),
                );
              }
            } catch (_) {
              /* Match remains available in the persistent connections list. */
            }
          }
        }, onError: (Object e) {});
  }

  @override
  void dispose() {
    matchNotices?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: EdgeInsets.all(
          MediaQuery.sizeOf(context).width < 600 ? 16 : 24,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (tab == 0)
                  MatchHomeWelcome(
                    firstName: (user.displayName ?? 'Estudiante')
                        .split(' ')
                        .first,
                    onDiscover: () => setState(() => tab = 1),
                    onEdit: () => setState(() => tab = 4),
                  ),
                if (tab == 1) const SocialDiscover(),
                if (tab == 2) const SocialConnections(),
                if (tab == 3) const SocialConnections(chats: true),
                if (tab == 4) const ConstrainedProfileEditor(),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Descubrir',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_outline),
            selectedIcon: Icon(Icons.favorite_rounded),
            label: 'Match',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_outlined),
            selectedIcon: Icon(Icons.chat_rounded),
            label: 'Chats',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

class ConstrainedProfileEditor extends StatelessWidget {
  const ConstrainedProfileEditor({super.key});
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 680),
    child: const ProfileEditor(),
  );
}

class ProfileEditor extends StatefulWidget {
  const ProfileEditor({super.key, this.repository, this.mediaBuilder});
  final ProfileRepository? repository;
  final Widget Function(Map<String, dynamic>, Future<void> Function())?
  mediaBuilder;
  @override
  State<ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<ProfileEditor> {
  late final ProfileRepository repository =
      widget.repository ?? FirebaseProfileRepository();
  final form = GlobalKey<FormState>();
  final first = TextEditingController(),
      last = TextEditingController(),
      city = TextEditingController(),
      bio = TextEditingController(),
      career = TextEditingController(),
      university = TextEditingController();
  DateTime? dob;
  String gender = 'Prefiero no decirlo';
  int semester = 1;
  bool busy = true;
  String message = '';
  Map<String, dynamic>? saved;
  late final profileStream = repository.watch();
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> refreshPublic() async {
    final data = await repository.read();
    if (mounted) {
      setState(() => saved = Map<String, dynamic>.from(data['public']));
    }
  }

  Future<void> load() async {
    try {
      final data = await repository.read();
      final p = Map<String, dynamic>.from(data['public']);
      final u = Map<String, dynamic>.from(data['private']);
      if (!mounted) return;
      first.text = p['firstName'] ?? u['firstName'] ?? '';
      last.text = p['lastName'] ?? u['lastName'] ?? '';
      city.text = p['city'] ?? '';
      university.text = p['university'] ?? u['university'] ?? '';
      bio.text = p['bio'] ?? '';
      setState(() {
        saved = p;
        dob = DateTime.tryParse(u['dob'] ?? '');
        gender = p['gender'] ?? gender;
        career.text = p['career'] ?? p['careerLabel'] ?? '';
        semester = p['semester'] ?? 1;
      });
    } catch (_) {
      if (mounted) setState(() => message = 'No se pudo cargar tu perfil.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    for (final c in [first, last, city, bio, career, university]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget sectionTitle(BuildContext context, String title, IconData icon) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
          ],
        ),
      );

  Widget field(
    String label,
    TextEditingController c,
    int max, {
    Key? fieldKey,
    IconData? icon,
    String? Function(String?)? validate,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        TextFormField(
          key: fieldKey,
          controller: c,
          enabled: !busy,
          maxLength: max,
          minLines: label == 'Biografía' ? 2 : 1,
          maxLines: label == 'Biografía' ? 4 : 1,
          style: TextStyle(
            fontSize: 16,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: icon == null ? null : Icon(icon),
            floatingLabelBehavior: FloatingLabelBehavior.never,
            counterText: '',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
          validator:
              validate ??
              ((v) =>
                  v == null || v.trim().length < (label == 'Biografía' ? 1 : 2)
                  ? 'Completa este campo con información válida'
                  : null),
        ),
      ],
    ),
  );
  Future<void> chooseDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: dob ?? DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1),
      lastDate: now,
    );
    if (picked != null && mounted) setState(() => dob = picked);
  }

  Future<void> save() async {
    if (!form.currentState!.validate() || dob == null) {
      setState(() => message = 'Completa los campos, fecha y carrera.');
      return;
    }
    setState(() => busy = true);
    try {
      await repository.save({
        'firstName': first.text,
        'lastName': last.text,
        'city': city.text,
        'bio': bio.text,
        'dob':
            '${dob!.year}-${dob!.month.toString().padLeft(2, '0')}-${dob!.day.toString().padLeft(2, '0')}',
        'gender': gender,
        'career': career.text,
        'university': university.text.trim(),
        'semester': semester,
      });
      await load();
      if (mounted) {
        setState(
          () => message =
              'Datos guardados. Revisa tus fotografías y el estado del carnet.',
        );
      }
    } catch (e) {
      if (mounted) setState(() => message = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (busy) const LinearProgressIndicator(),
        Row(
          children: [
            Expanded(
              child: sectionTitle(
                context,
                'Editar mi perfil',
                Icons.person_outline,
              ),
            ),
            IconButton(
              tooltip: 'Actualizar perfil',
              onPressed: busy ? null : load,
              icon: const Icon(Icons.refresh, size: 21),
            ),
          ],
        ),
        Text(
          'Tu información, tus fotos y tu forma de presentarte.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        ProfileSection(
          title: 'Datos personales',
          icon: Icons.badge_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth >= 520
                      ? (constraints.maxWidth - 16) / 2
                      : constraints.maxWidth;
                  return Wrap(
                    spacing: 16,
                    children: [
                      SizedBox(width: width, child: field('Nombre', first, 60)),
                      SizedBox(
                        width: width,
                        child: field('Apellido', last, 80),
                      ),
                    ],
                  );
                },
              ),
              LayoutBuilder(
                builder: (context, constraints) => Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  crossAxisAlignment: WrapCrossAlignment.start,
                  children: [
                    SizedBox(
                      width: constraints.maxWidth < 230
                          ? constraints.maxWidth
                          : 230,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Fecha de nacimiento',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 46,
                            child: OutlinedButton.icon(
                              key: const ValueKey('profile-date'),
                              style: OutlinedButton.styleFrom(
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed: busy ? null : chooseDate,
                              icon: const Icon(
                                Icons.calendar_month_outlined,
                                size: 20,
                              ),
                              label: Text(
                                dob == null
                                    ? 'Seleccionar fecha'
                                    : '${dob!.day}/${dob!.month}/${dob!.year}',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: constraints.maxWidth < 210
                          ? constraints.maxWidth
                          : 210,
                      child: CompactDropdown<String>(
                        key: ValueKey(gender),
                        initialValue: gender,
                        decoration: const InputDecoration(labelText: 'Género'),
                        items: ['Mujer', 'Hombre', 'Prefiero no decirlo']
                            .map(
                              (v) => DropdownMenuItem(value: v, child: Text(v)),
                            )
                            .toList(),
                        onChanged: busy
                            ? null
                            : (v) => setState(() => gender = v!),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              field('Ciudad', city, 100),
              field('Biografía', bio, 1000),
            ],
          ),
        ),
        ProfileSection(
          title: 'Mi carrera universitaria',
          icon: Icons.school_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              field(
                '¿En qué universidad estudias?',
                university,
                120,
                fieldKey: const ValueKey('own-university'),
                icon: Icons.school_outlined,
                validate: (v) => null,
              ),
              field(
                'Carrera que estudias',
                career,
                100,
                fieldKey: const ValueKey('own-career'),
                validate: (v) =>
                    v == null ||
                        v.trim().length < 2 ||
                        v.trim().toLowerCase() == 'otros'
                    ? 'Escribe tu carrera, sin utilizar Otros.'
                    : null,
              ),
              CompactDropdown<int>(
                key: ValueKey(semester),
                initialValue: semester,
                decoration: const InputDecoration(labelText: 'Semestre'),
                items: List.generate(
                  20,
                  (i) => DropdownMenuItem(
                    value: i + 1,
                    child: Text((i + 1).toString()),
                  ),
                ),
                onChanged: busy ? null : (v) => setState(() => semester = v!),
              ),
            ],
          ),
        ),
        const Text(
          'Puedes añadir fotografías antes de guardar. Completa y guarda tus datos para enviar tu carnet.',
        ),
        StreamBuilder<Map<String, dynamic>>(
          stream: profileStream,
          builder: (context, snapshot) =>
              widget.mediaBuilder?.call(snapshot.data ?? {}, refreshPublic) ??
              MediaUploader(
                profile: snapshot.data ?? {},
                onChanged: refreshPublic,
                profileReady:
                    (snapshot.data?['career'] ??
                        snapshot.data?['careerLabel'] ??
                        snapshot.data?['careerId']) !=
                    null,
                verificationId: snapshot.data?['latestVerificationId'],
                verificationStatus:
                    snapshot.data?['verificationStatus'] ?? 'not_submitted',
              ),
        ),
        const SizedBox(height: 24),
        ProfileSection(
          title: 'Visibilidad',
          icon: Icons.visibility_outlined,
          child: ProfileVisibilityControl(
            enabled: !busy,
            repository: repository,
            initialVisible: saved?['visible'] == true,
            onConfirmed: (visible) {
              saved = {...?saved, 'visible': visible};
            },
          ),
        ),
        Card(
          child: ListTile(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const PreferencesPage()),
            ),
            leading: Icon(Icons.tune),
            title: Text('Intereses'),
            subtitle: Text(
              'Carreras de interés, gustos y preferencias de búsqueda.',
            ),
          ),
        ),
        const SizedBox(height: 24),
        ProfileActions(
          onSave: busy ? null : save,
          onPreview: busy || saved?['firstName'] == null
              ? null
              : () => showDialog<void>(
                  context: context,
                  builder: (_) => ProfilePreview(profile: saved!),
                ),
        ),
        if (message.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(message),
          ),
        const SizedBox(height: 16),
      ],
    ),
  );
}

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notificaciones')),
    body: StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, session) {
        if (session.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final user = session.data;
        if (user == null || !user.emailVerified) {
          return const Center(
            child: Text(
              'Inicia sesión y verifica tu correo para consultar notificaciones.',
            ),
          );
        }
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('notifications')
              .where('recipientUid', isEqualTo: user.uid)
              .limit(25)
              .snapshots(),
          builder: (context, s) {
            if (s.hasError) {
              return const Center(
                child: Text('No se pudieron cargar las notificaciones.'),
              );
            }
            if (!s.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (s.data!.docs.isEmpty) {
              return const Center(child: Text('No tienes notificaciones.'));
            }
            return ListView(
              children: s.data!.docs
                  .map(
                    (d) => ListTile(
                      title: Text(
                        d.data()['title'] ?? 'Actualización de cuenta',
                      ),
                      subtitle: Text(d.data()['body'] ?? ''),
                      trailing: d.data()['readAt'] == null
                          ? const Icon(Icons.circle, size: 12)
                          : null,
                      onTap: () async {
                        try {
                          await d.reference.update({
                            'readAt': FieldValue.serverTimestamp(),
                          });
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('No se pudo marcar como leída.'),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  )
                  .toList(),
            );
          },
        );
      },
    ),
  );
}

/// Visibility owns its pending state so photo widgets and form fields do not reload.
class ProfileVisibilityControl extends StatefulWidget {
  const ProfileVisibilityControl({
    super.key,
    required this.repository,
    required this.initialVisible,
    required this.onConfirmed,
    this.enabled = true,
  });
  final bool enabled;
  final ProfileRepository repository;
  final bool initialVisible;
  final ValueChanged<bool> onConfirmed;
  @override
  State<ProfileVisibilityControl> createState() =>
      _ProfileVisibilityControlState();
}

class _ProfileVisibilityControlState extends State<ProfileVisibilityControl> {
  late bool visible = widget.initialVisible;
  bool saving = false;
  String status = '';
  @override
  void didUpdateWidget(covariant ProfileVisibilityControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!saving && oldWidget.initialVisible != widget.initialVisible) {
      visible = widget.initialVisible;
    }
  }

  Future<void> change(bool value) async {
    if (saving || !widget.enabled) return;
    final previous = visible;
    setState(() {
      saving = true;
      visible = value;
      status = 'Guardando visibilidad…';
    });
    try {
      await widget.repository.setVisible(value);
      if (!mounted) return;
      widget.onConfirmed(value);
      setState(() {
        saving = false;
        status = value
            ? 'Perfil visible. Cambios guardados.'
            : 'Perfil oculto. Cambios guardados.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        saving = false;
        visible = previous;
        status = 'No se pudo guardar la visibilidad. $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Perfil visible'),
        subtitle: const Text(
          'Requiere correo verificado, perfil completo y carnet aprobado.',
        ),
        value: visible,
        onChanged: saving || !widget.enabled ? null : change,
      ),
      if (saving) const LinearProgressIndicator(minHeight: 3),
      if (status.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Semantics(
            liveRegion: true,
            child: Text(
              status,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            ),
          ),
        ),
    ],
  );
}
