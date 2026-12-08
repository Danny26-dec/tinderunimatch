import 'dart:async';

import 'academic_preferences.dart';
import 'backend.dart';

import 'match_experience.dart';
import 'social_pages.dart';
import 'social_unread.dart';
import 'match_visuals.dart';
import 'match_theme.dart';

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
  StudentTab tab = StudentTab.home;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? matchCelebrations;
  final pendingCelebrations = <String>{};
  Timer? celebrationRetry;
  bool showingCelebrations = false;
  bool matchUnseen = false;
  bool reviewingMatch = false;
  late final String uid;
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> profileName;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> unreadChats;
  @override
  void initState() {
    super.initState();
    uid = FirebaseAuth.instance.currentUser!.uid;
    profileName = FirebaseFirestore.instance.doc('profiles/$uid').snapshots();
    unreadChats = FirebaseFirestore.instance
        .collection('chatUnread/$uid/conversations')
        .limit(1)
        .snapshots();
    unawaited(prepareUnreadChats());
    matchCelebrations = FirebaseFirestore.instance
        .collection('matchCelebrations/$uid/pending')
        .limit(25)
        .snapshots()
        .listen((snapshot) {
          if (!mounted) return;
          final unseen = snapshot.docs.isNotEmpty;
          if (matchUnseen != unseen) setState(() => matchUnseen = unseen);
          pendingCelebrations
            ..clear()
            ..addAll(snapshot.docs.map((doc) => doc.id));
          unawaited(showPendingCelebrations());
        }, onError: (Object e) {});
  }

  Future<void> prepareUnreadChats() async {
    try {
      while (mounted && FirebaseAuth.instance.currentUser?.uid == uid) {
        final result = await Backend.call('/chat/unread/bootstrap', {});
        if (result['done'] == true) return;
      }
    } catch (_) {
      // New messages still create their own indicators. Legacy sync retries at next entry.
    }
  }

  Future<void> showPendingCelebrations() async {
    if (showingCelebrations || celebrationRetry?.isActive == true) return;
    showingCelebrations = true;
    try {
      while (mounted && pendingCelebrations.isNotEmpty) {
        final id = pendingCelebrations.first;
        pendingCelebrations.remove(id);
        setState(() => reviewingMatch = true);
        Map<String, dynamic> claim;
        try {
          claim = await Backend.call('/social/match/celebrate', {
            'matchId': id,
          });
        } catch (_) {
          if (mounted) {
            setState(() => reviewingMatch = false);
            pendingCelebrations.add(id);
            celebrationRetry = Timer(
              const Duration(seconds: 10),
              () => unawaited(showPendingCelebrations()),
            );
          }
          return;
        }
        if (!mounted || FirebaseAuth.instance.currentUser?.uid != uid) return;
        if (claim['show'] != true) {
          setState(() => reviewingMatch = false);
          continue;
        }
        final chat = await showMatchExperience(context, id);
        if (mounted) setState(() => reviewingMatch = false);
        if (chat && mounted) {
          await Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => SocialChat(
                matchId: id,
                name: claim['name'] as String? ?? 'Match',
              ),
            ),
          );
        }
      }
    } finally {
      showingCelebrations = false;
    }
  }

  void celebrateMatch(String id) {
    pendingCelebrations.add(id);
    unawaited(showPendingCelebrations());
  }

  @override
  void dispose() {
    matchCelebrations?.cancel();
    celebrationRetry?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LayoutBuilder(
        builder: (context, viewport) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: viewport.maxHeight),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: switch (tab) {
                    StudentTab.home => 1000,
                    StudentTab.discover => 900,
                    StudentTab.matches || StudentTab.chats => 860,
                    StudentTab.profile => 700,
                  },
                ),
                child: Padding(
                  padding: EdgeInsets.all(
                    MediaQuery.sizeOf(context).width < 600 ? 14 : 20,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      switch (tab) {
                        StudentTab.home =>
                          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                            stream: profileName,
                            builder: (context, snapshot) => StudentWelcome(
                              firstName: _greetingName(
                                snapshot.data?.data(),
                                FirebaseAuth.instance.currentUser?.displayName,
                              ),
                              onDiscover: () =>
                                  setState(() => tab = StudentTab.discover),
                              onEditProfile: () =>
                                  setState(() => tab = StudentTab.profile),
                            ),
                          ),
                        StudentTab.discover => SocialDiscover(
                          onMatch: celebrateMatch,
                        ),
                        StudentTab.matches => const SocialConnections(),
                        StudentTab.chats => const SocialConnections(
                          chats: true,
                        ),
                        StudentTab.profile => const ConstrainedProfileEditor(),
                      },
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: unreadChats,
        builder: (context, snapshot) => StudentNavigationBar(
          selected: tab,
          onSelected: (value) => setState(() => tab = value),
          matchUnread: matchUnseen || reviewingMatch,
          chatsUnread: snapshot.data?.docs.isNotEmpty == true,
        ),
      ),
    );
  }
}

String _greetingName(Map<String, dynamic>? profile, String? displayName) {
  final firstName = profile?['firstName'];
  if (firstName is String && firstName.trim().isNotEmpty) {
    return firstName.trim();
  }
  final name = displayName?.trim() ?? '';
  if (name.isEmpty) return '';
  return name.split(RegExp(r'\s+')).first;
}

class StudentWelcome extends StatelessWidget {
  const StudentWelcome({
    super.key,
    required this.firstName,
    required this.onDiscover,
    required this.onEditProfile,
  });

  final String firstName;
  final VoidCallback onDiscover;
  final VoidCallback onEditProfile;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 580;
      final colors = matchActionColors(context);
      final greeting = firstName.trim().isEmpty
          ? '¡Hola!'
          : '¡Hola, ${firstName.trim()}!';
      final welcome = Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(compact ? 20 : 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 28 : 38,
                  height: 1.08,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.7,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                '¡Bienvenida a MatchU!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 20 : 25,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Descubre personas y crea conexiones a tu ritmo.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .94),
                  fontSize: compact ? 14 : 16,
                  height: 1.45,
                ),
              ),
              SizedBox(height: compact ? 22 : 26),
              if (compact)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _discoverButton(),
                    const SizedBox(height: 10),
                    _profileButton(),
                  ],
                )
              else
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [_discoverButton(), _profileButton()],
                ),
            ],
          ),
        ),
      );
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: Padding(
          padding: EdgeInsets.only(
            top: compact ? 24 : 40,
            bottom: compact ? 18 : 28,
          ),
          child: welcome,
        ),
      );
    },
  );

  Widget _discoverButton() => FilledButton.icon(
    key: const ValueKey('home-discover'),
    onPressed: onDiscover,
    icon: const Icon(Icons.explore_outlined, size: 19),
    label: const Text('Descubrir personas'),
    style: FilledButton.styleFrom(
      foregroundColor: MatchColors.selected,
      backgroundColor: Colors.white,
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 18),
    ),
  );

  Widget _profileButton() => OutlinedButton.icon(
    key: const ValueKey('home-edit-profile'),
    onPressed: onEditProfile,
    icon: const Icon(Icons.edit_outlined, size: 18),
    label: const Text('Editar mi perfil'),
    style: OutlinedButton.styleFrom(
      foregroundColor: Colors.white,
      backgroundColor: Colors.transparent,
      side: BorderSide(color: Colors.white.withValues(alpha: .75)),
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 18),
    ),
  );
}

enum StudentTab { home, discover, matches, chats, profile }

class StudentNavigationBar extends StatelessWidget {
  const StudentNavigationBar({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.matchUnread,
    required this.chatsUnread,
  });

  final StudentTab selected;
  final ValueChanged<StudentTab> onSelected;
  final bool matchUnread, chatsUnread;

  @override
  Widget build(BuildContext context) => NavigationBarTheme(
    data: NavigationBarTheme.of(context).copyWith(
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? MatchColors.onSelected
              : Theme.of(context).colorScheme.onSurface,
          size: 20,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 10.5,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    ),
    child: NavigationBar(
      selectedIndex: selected.index,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      onDestinationSelected: (index) => onSelected(StudentTab.values[index]),
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Inicio',
        ),
        const NavigationDestination(
          icon: Icon(Icons.explore_outlined),
          selectedIcon: Icon(Icons.explore),
          label: 'Descubrir',
        ),
        NavigationDestination(
          icon: SocialTabIcon(
            icon: Icons.favorite_outline,
            unread: matchUnread,
          ),
          selectedIcon: SocialTabIcon(
            icon: Icons.favorite_rounded,
            unread: matchUnread,
          ),
          label: 'Match',
        ),
        NavigationDestination(
          icon: SocialTabIcon(icon: Icons.chat_outlined, unread: chatsUnread),
          selectedIcon: SocialTabIcon(
            icon: Icons.chat_rounded,
            unread: chatsUnread,
          ),
          label: 'Chats',
        ),
        const NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Perfil',
        ),
      ],
    ),
  );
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
  const ProfileEditor({
    super.key,
    this.repository,
    this.mediaBuilder,
    this.academicCatalog,
  });
  final ProfileRepository? repository;
  final Stream<Map<String, Map<String, dynamic>>>? academicCatalog;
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
      bio = TextEditingController();
  String? departmentId, universityId, careerId;
  String legacyCareer = '', legacyUniversity = '';
  bool academicChanged = false;
  late final academicStream =
      widget.academicCatalog ??
      (widget.repository == null
          ? FirebaseFirestore.instance
                .collection('academicCatalog')
                .snapshots()
                .map(
                  (snapshot) => {
                    for (final doc in snapshot.docs) doc.id: doc.data(),
                  },
                )
          : null);
  DateTime? dob;
  int? get age => _ageFromDob(dob);

  int? _ageFromDob(DateTime? birthDate) {
    if (birthDate == null) return null;
    final today = DateTime.now().toUtc().subtract(const Duration(hours: 4));
    final birthdayPending =
        today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day);
    final years = today.year - birthDate.year - (birthdayPending ? 1 : 0);
    return years < 0 ? null : years;
  }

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
      final p = Map<String, dynamic>.from(data['public']);
      final birthDate = DateTime.tryParse(data['private']['dob'] ?? '');
      setState(() => saved = {...p, 'age': _ageFromDob(birthDate) ?? p['age']});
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
      legacyUniversity = p['university'] ?? u['university'] ?? '';
      bio.text = p['bio'] ?? '';
      setState(() {
        dob = DateTime.tryParse(u['dob'] ?? '');
        saved = {...p, 'age': age ?? p['age']};
        gender = p['gender'] ?? gender;
        legacyCareer = p['career'] ?? p['careerLabel'] ?? '';
        departmentId = p['departmentId'];
        universityId = p['universityId'];
        careerId = p['careerId'];
        academicChanged = false;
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
    for (final c in [first, last, bio]) {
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

  Widget academicFields() => StreamBuilder<Map<String, Map<String, dynamic>>>(
    stream: academicStream,
    builder: (context, snapshot) {
      final rows = {
        for (final doc
            in (snapshot.data ?? const <String, Map<String, dynamic>>{})
                .entries)
          if (doc.value['enabled'] == true) doc.key: doc.value,
      };
      final departments = <String, String>{
        for (final entry in rows.entries)
          if (entry.key.startsWith('department--'))
            entry.key.substring('department--'.length): entry.value['label'],
      };
      final universities = <String, String>{
        for (final entry in rows.entries)
          if (entry.key.startsWith('university--') &&
              (entry.value['locations'] as Map).containsKey(departmentId))
            entry.key.substring('university--'.length):
                "${entry.value['label']} (${entry.value['acronym']})",
      };
      final programs = Map<String, String>.from(
        rows['offering--$universityId--$departmentId']?['careers'] ?? {},
      );
      final retainLegacy =
          !academicChanged &&
          universityId == null &&
          legacyCareer.trim().length >= 2;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (snapshot.hasError)
            const Text('No se pudo cargar el catálogo académico.'),
          academicField(
            'Departamento',
            'own-department',
            departmentId,
            departments,
            required: !retainLegacy,
            onChanged: (value) => setState(() {
              academicChanged = true;
              departmentId = value;
              universityId = careerId = null;
            }),
          ),
          academicField(
            '¿En qué universidad estudias?',
            'own-university',
            universityId,
            universities,
            icon: Icons.school_outlined,
            fallback: !academicChanged ? legacyUniversity : '',
            required: !retainLegacy,
            onChanged: (value) => setState(() {
              academicChanged = true;
              universityId = value;
              careerId = null;
            }),
          ),
          academicField(
            'Carrera que estudias',
            'own-career',
            careerId,
            programs,
            fallback: !academicChanged && legacyCareer.isNotEmpty
                ? legacyCareer
                : universityId != null && snapshot.hasData && programs.isEmpty
                ? 'Sin oferta académica cargada'
                : '',
            required: programs.isNotEmpty,
            onChanged: (value) => setState(() => careerId = value),
          ),
        ],
      );
    },
  );

  Widget academicField(
    String label,
    String fieldKey,
    String? value,
    Map<String, String> options, {
    required bool required,
    required ValueChanged<String?> onChanged,
    IconData? icon,
    String fallback = '',
  }) {
    final sorted = options.entries.toList()
      ..sort(
        (a, b) =>
            academicSearchKey(a.value).compareTo(academicSearchKey(b.value)),
      );
    return Padding(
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
          KeyedSubtree(
            key: ValueKey(fieldKey),
            child: DropdownButtonFormField<String>(
              key: ValueKey((value, options.containsKey(value))),
              initialValue: options.containsKey(value) ? value : null,
              isExpanded: true,
              menuMaxHeight: 320,
              hint: Text(
                fallback.isEmpty ? label : fallback,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              decoration: InputDecoration(
                prefixIcon: icon == null ? null : Icon(icon),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
              items: [
                for (final item in sorted)
                  DropdownMenuItem(
                    value: item.key,
                    child: Text(
                      item.value,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: busy || options.isEmpty ? null : onChanged,
              validator: (_) => required && !options.containsKey(value)
                  ? 'Selecciona una opción.'
                  : null,
            ),
          ),
        ],
      ),
    );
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
        'bio': bio.text,
        'dob':
            '${dob!.year}-${dob!.month.toString().padLeft(2, '0')}-${dob!.day.toString().padLeft(2, '0')}',
        'gender': gender,
        if (departmentId != null && universityId != null) ...{
          'departmentId': departmentId,
          'universityId': universityId,
          'careerId': careerId,
        } else ...{
          'career': legacyCareer,
          'university': legacyUniversity,
        },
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
        const SizedBox(height: 14),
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
              field('Biografía', bio, 1000),
              if (age case final years?) Text('Edad: $years años'),
            ],
          ),
        ),
        ProfileSection(
          title: 'Mi carrera universitaria',
          icon: Icons.school_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              academicFields(),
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
                    snapshot.data?['universityId'] != null ||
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
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const PreferencesPage(),
                ),
              );
              if (mounted) await refreshPublic();
            },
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
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              children: s.data!.docs
                  .map(
                    (d) => Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            leading: const Icon(
                              Icons.notifications_outlined,
                              size: 20,
                            ),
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
                                      content: Text(
                                        'No se pudo marcar como leída.',
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                          ),
                        ),
                      ),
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
