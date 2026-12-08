import 'discovery_filters_hint.dart';
import 'match_experience.dart';
import 'preference_persistence.dart';
import 'chat_attachments.dart';
import 'chat_dock.dart';
import 'social_unread.dart';
import 'academic_preferences.dart';
import 'discovery_swipe.dart';
import 'chat_timeline.dart';

import 'dart:math';

import 'sprint2_components.dart';
import 'location_stub.dart' if (dart.library.js_interop) 'location_web.dart';
import 'reports_pages.dart';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'backend.dart';
import 'profile_preview.dart';
import 'match_visuals.dart';

class SocialDiscover extends StatefulWidget {
  const SocialDiscover({super.key, required this.onMatch});
  final ValueChanged<String> onMatch;
  @override
  State<SocialDiscover> createState() => _SocialDiscoverState();
}

class _SocialDiscoverState extends State<SocialDiscover> {
  List<Map<String, dynamic>> items = [];
  String? cursor;
  Map<String, dynamic>? activeFilters;
  bool busy = true;
  bool radar = false, searching = true;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({bool next = false}) async {
    setState(() {
      busy = true;
      searching = true;
      error = null;
    });
    try {
      final persistence = PreferencePersistence.current();
      if (persistence.loaded &&
          persistence.pending &&
          !await persistence.flush()) {
        throw ApiException(
          persistence.error ??
              'Revisa los cambios de preferencias pendientes antes de buscar.',
        );
      }
      final jobs = await Future.wait([
        Backend.call('/social/discover', {
          if (next) 'cursor': cursor,
          'searchId': List.generate(
            16,
            (_) =>
                Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
          ).join(),
        }),
        Backend.call('/social/preferences/get')
            .catchError((Object _) => <String, dynamic>{}),
      ]);
      var result = jobs[0];
      // Un lote intermedio vacío no significa que ya no queden perfiles.
      for (
        var page = 0;
        page < 4 &&
            mounted &&
            (result['items'] as List).isEmpty &&
            result['cursor'] != null;
        page++
      ) {
        result = await Backend.call('/social/discover', {
          'cursor': result['cursor'],
        });
      }
      final filterData = jobs[1]['preferences'];
      if (mounted) {
        activeFilters = filterData is Map
            ? Map<String, dynamic>.from(filterData)
            : null;
      }
      if (mounted) {
        setState(() {
          items = List<Map<String, dynamic>>.from(result['items']);
          cursor = result['cursor'];
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          searching = false;
        });
      }
    }
  }

  Future<void> vote(String kind) async {
    if (busy || items.isEmpty) return;
    final candidate = items.first;
    setState(() => busy = true);
    try {
      final result = await Backend.call('/social/vote', {
        'uid': candidate['uid'],
        'kind': kind,
      });
      if (!mounted) return;
      final matchId = result['matchId'];
      if (result['matched'] == true && matchId is String) {
        widget.onMatch(matchId);
      } else if (result['pending'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 3),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Match enviado', style: TextStyle(fontWeight: FontWeight.w700)),
                Text('El otro usuario todavía no ha respondido'),
              ],
            ),
          ),
        );
      }
      setState(() => items.removeWhere((p) => p['uid'] == candidate['uid']));
      if (items.isEmpty && cursor != null) {
        await load(next: true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  radar ? 'Radar' : 'Descubrir',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              IconButton(
                tooltip: radar ? 'Ver perfiles' : 'Radar de afinidades',
                onPressed: () => setState(() => radar = !radar),
                icon: Icon(
                  radar ? Icons.style_outlined : Icons.radar,
                  size: 21,
                ),
              ),
              IconButton(
                tooltip: 'Mis intereses y preferencias',
                onPressed: busy
                    ? null
                    : () =>
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const PreferencesPage(),
                            ),
                          ).then((_) {
                            if (mounted) load();
                          }),
                icon: const Icon(Icons.tune, size: 21),
              ),
              IconButton(
                tooltip: 'Actualizar',
                onPressed: busy ? null : () => load(),
                icon: const Icon(Icons.refresh, size: 21),
              ),
            ],
          ),
        ),
      ),
      if (searching) const SearchingStudentsRadar(),
      if (busy && !searching) const LinearProgressIndicator(),
      if (error != null)
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(error!),
              TextButton(
                onPressed: () => load(),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      if (!busy && error == null && items.isEmpty)
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Icon(
                  Icons.favorite_border,
                  size: 28,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 8),
                Text(
                  cursor == null
                      ? 'No hay perfiles disponibles con estos filtros.'
                      : 'No hubo coincidencias en esta página; puedes buscar más perfiles.',
                  textAlign: TextAlign.center,
                ),
                if (activeFilters != null)
                  DiscoveryFiltersHint(
                    filters: activeFilters!,
                    onEdit: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const PreferencesPage(),
                        ),
                      );
                      if (mounted) load();
                    },
                  ),
                if (cursor != null)
                  TextButton(
                    onPressed: () => load(next: true),
                    child: const Text('Buscar más perfiles'),
                  ),
              ],
            ),
          ),
        ),
      if (radar && error == null && !searching)
        MatchRadar(
          items: items,
          busy: busy,
          onSearch: () => load(),
          onSelect: (index) => setState(() {
            final selected = items.removeAt(index);
            items.insert(0, selected);
            radar = false;
          }),
        ),
      if (!radar && items.isNotEmpty && error == null && !searching)
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            children: [
              DiscoverySwipe(
                key: ValueKey(items.first['uid']),
                enabled: !busy,
                onVote: vote,
                child: DiscoveredCard(profile: items.first),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '← PASS · Desliza la tarjeta · MATCH →',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(112, 44),
                    ),
                    onPressed: busy ? null : () => vote('pass'),
                    icon: const Icon(Icons.close, size: 19),
                    label: const Text('PASS'),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(112, 44),
                    ),
              onPressed: busy ? null : () => vote('match'),
                    icon: const Icon(Icons.favorite, size: 19),
                    label: const Text('MATCH'),
                  ),
                ],
              ),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: busy
                        ? null
                        : () async {
                            final target = items.first['uid'];
                            try {
                              await Backend.call('/social/block', {
                                'uid': target,
                              });
                              if (mounted) setState(() => items.removeAt(0));
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(
                                  context,
                                ).showSnackBar(SnackBar(content: Text('$e')));
                              }
                            }
                          },
                    icon: const Icon(Icons.block, size: 16),
                    label: const Text('Bloquear perfil'),
                  ),
                  TextButton.icon(
                    onPressed: busy
                        ? null
                        : () => showReportDialog(
                            context,
                            targetUid: items.first['uid'],
                            targetName:
                                items.first['displayName'] ?? 'este perfil',
                          ),
                    icon: const Icon(Icons.flag_outlined, size: 16),
                    label: const Text('Denunciar perfil'),
                  ),
                ],
              ),
            ],
          ),
        ),
    ],
  );
}

class DiscoveredCard extends StatefulWidget {
  const DiscoveredCard({super.key, required this.profile});
  final Map<String, dynamic> profile;
  @override
  State<DiscoveredCard> createState() => _DiscoveredCardState();
}

class _DiscoveredCardState extends State<DiscoveredCard> {
  late final Future<List<Map<String, dynamic>>> photos = load();
  Future<List<Map<String, dynamic>>> load() async {
    final ids = List<String>.from(widget.profile['photoIds'] ?? []);
    ids.sort(
      (a, b) => a == widget.profile['mainPhotoId']
          ? -1
          : b == widget.profile['mainPhotoId']
          ? 1
          : 0,
    );
    return Future.wait(
      ids.map(
        (id) async => {
          'id': id,
          'bytes': await Backend.image('/social/photo', {
            'uid': widget.profile['uid'],
            'id': id,
          }),
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: FutureBuilder<List<Map<String, dynamic>>>(
      future: photos,
      builder: (context, s) {
        if (s.hasError) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No se pudieron abrir las fotos de este perfil. Actualiza para reintentar.',
            ),
          );
        }
        if (!s.hasData) {
          return const SizedBox(
            height: 280,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return PublicProfileCard(
          profile: widget.profile,
          photos: s.data!,
          swipePhotos: false,
        );
      },
    ),
  );
}

class PreferencesPage extends StatefulWidget {
  const PreferencesPage({super.key, this.persistence, this.categoryValues});
  final PreferencePersistence? persistence;
  final Map<String, List<String>>? categoryValues;
  @override
  State<PreferencesPage> createState() => _PreferencesPageState();
}

class _PreferencesPageState extends State<PreferencesPage> {
  late final categoryStreams = {
    for (final type in [
      'career',
      'interests',
      'interestCategory',
      'hobbies',
      'intention',
    ])
      type: FirebaseFirestore.instance
          .collection('categories')
          .where('type', isEqualTo: type)
          .snapshots(),
  };
  late final persistence =
      widget.persistence ?? PreferencePersistence.current();
  bool loaded = false;
  final city = TextEditingController();
  bool filterCity = false, locationConsent = false;
  bool showBirthday = false, showZodiac = false;
  Map<String, dynamic> birth = {};
  Map<String, double>? location;
  double radius = 50;
  RangeValues ages = const RangeValues(18, 100);
  String gender = 'Todos';
  bool busy = true;
  String? error;
  final selections = <String, List<String>>{
    'interests': [],
    'hobbies': [],
    'careers': [],
    'intentions': [],
    'zodiacSigns': [],
  };
  @override
  void initState() {
    super.initState();
    persistence.addListener(statusChanged);
    city.addListener(cityChanged);
    load();
  }

  @override
  void dispose() {
    persistence.removeListener(statusChanged);
    city.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final p = await persistence.read();
      if (!mounted) return;
      birth = persistence.birth;
      {
        for (final k in selections.keys) {
          selections[k] = List<String>.from(p[k] ?? []);
        }
        showBirthday = p['showBirthday'] == true;
        showZodiac = p['showZodiac'] == true;
        city.text = p['city'] ?? '';
        filterCity = p['filterCity'] as bool? ?? city.text.isNotEmpty;
        locationConsent = p['locationConsent'] == true;
        if (p['location'] is Map) {
          location = Map<String, dynamic>.from(p['location'])
              .map((k, v) => MapEntry(k, (v as num).toDouble()));
        }
        radius = (p['radiusKm'] as num?)?.toDouble() ?? 50;
        gender = p['gender'] ?? 'Todos';
        ages = RangeValues(
          (p['minAge'] ?? 18).toDouble(),
          (p['maxAge'] ?? 100).toDouble(),
        );
      }
      loaded = true;
    } catch (e) {
      error = '$e';
    }
    if (mounted) setState(() => busy = !loaded);
  }

  Map<String, dynamic> payload() => {
    ...selections,
    'showBirthday': showBirthday,
    'showZodiac': showZodiac,
    'city': filterCity ? city.text : '',
    'filterCity': filterCity,
    'locationConsent': locationConsent,
    'location': location,
    'radiusKm': radius.round(),
    'gender': gender,
    'minAge': ages.start.round(),
    'maxAge': ages.end.round(),
  };
  void statusChanged() {
    if (mounted) setState(() {});
  }

  void cityChanged() {
    if (loaded && !busy) persistence.update(payload());
  }

  void edit(VoidCallback change) {
    if (!loaded || busy) return;
    setState(change);
    persistence.update(payload());
  }

  Future<void> save() async {
    if (!loaded || busy) return;
    setState(() => busy = true);
    final ok = await persistence.flush();
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Intereses y preferencias guardados.'),
        ),
      );
      Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mis intereses y preferencias')),
    body: MatchPageBackground(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (busy) const LinearProgressIndicator(),
                if (error != null) ...[
                  Text(error!),
                  TextButton(
                    onPressed: load,
                    child: const Text('Reintentar carga'),
                  ),
                ],
                if (loaded && !persistence.saving && !persistence.pending)
                  Text(
                    'Preferencias guardadas',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                if (persistence.error != null)
                  TextButton(
                    onPressed: () => persistence.flush(),
                    child: const Text('Reintentar guardado'),
                  ),
                ProfileSection(
                  title: 'Intereses',
                  icon: Icons.interests,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      options('interests', 'Mis intereses', 'interests'),
                      const SizedBox(height: 20),
                      options('hobbies', 'Hobbies', 'hobbies'),
                      const SizedBox(height: 20),
                      options('careers', 'Carreras de interés', 'career'),
                      const Text(
                        'Carreras de personas que quieres conocer. No modifica tu carrera propia.',
                      ),
                      const SizedBox(height: 20),
                      options(
                        'intentions',
                        'Busco una conexión de',
                        'intention',
                      ),
                    ],
                  ),
                ),
                ProfileSection(
                  title: 'Personas que quiero conocer',
                  icon: Icons.tune,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),
                      Text('Edad: ${ages.start.round()}–${ages.end.round()}'),
                      RangeSlider(
                        values: ages,
                        min: 18,
                        max: 100,
                        divisions: 82,
                        onChanged: busy ? null : (v) => edit(() => ages = v),
                      ),
                      CompactDropdown<String>(
                        initialValue: gender,
                        decoration: const InputDecoration(labelText: 'Género'),
                        items:
                            ['Todos', 'Mujer', 'Hombre', 'Prefiero no decirlo']
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(s),
                                  ),
                                )
                                .toList(),
                        onChanged: busy ? null : (v) => edit(() => gender = v!),
                      ),
                      const SizedBox(height: 16),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Filtrar por ciudad'),
                        value: filterCity,
                        onChanged: busy
                            ? null
                            : (v) => edit(() => filterCity = v),
                      ),
                      if (filterCity)
                        TextField(
                          controller: city,
                          decoration: const InputDecoration(
                            labelText: 'Ciudad del filtro',
                            helperText: 'Escribe la ciudad que quieres usar como filtro.',
                          ),
                        ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Usar distancia aproximada'),
                        subtitle: const Text(
                          'Opcional. Solo se guarda una zona redondeada; nunca se publica tu ubicación precisa.',
                        ),
                        value: locationConsent,
                        onChanged: busy
                            ? null
                            : (v) => edit(() {
                                locationConsent = v;
                                if (!v) location = null;
                              }),
                      ),
                      if (locationConsent) ...[
                        OutlinedButton.icon(
                          onPressed: busy
                              ? null
                              : () async {
                                  setState(() => busy = true);
                                  try {
                                    final p =
                                        await requestApproximateLocation();
                                    if (mounted) {
                                      setState(() => location = p);
                                      persistence.update(payload());
                                    }
                                  } catch (e) {
                                    if (mounted) setState(() => error = '$e');
                                  } finally {
                                    if (mounted) setState(() => busy = false);
                                  }
                                },
                          icon: const Icon(Icons.my_location),
                          label: Text(
                            location == null
                                ? 'Autorizar ubicación aproximada'
                                : 'Actualizar zona aproximada',
                          ),
                        ),
                        Text('Distancia: aproximadamente ${radius.round()} km'),
                        Slider(
                          value: radius,
                          min: 5,
                          max: 500,
                          divisions: 99,
                          onChanged: busy
                              ? null
                              : (v) => edit(() => radius = v),
                        ),
                        const Text(
                          'Solo se mostrarán perfiles que también hayan consentido compartir una zona aproximada.',
                        ),
                      ],
                    ],
                  ),
                ),
                ProfileSection(
                  title: 'Signos y privacidad',
                  icon: Icons.auto_awesome_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Edad: ${birth['age'] ?? 'Guarda tu fecha de nacimiento'} · Signo: ${birth['zodiac'] ?? 'Sin calcular'}',
                      ),
                      const Text(
                        'Calculados desde tu fecha de nacimiento privada. Tu carrera propia se edita en Mi perfil; aquí eliges carreras de personas que deseas conocer.',
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Signos de interés (opcional; ninguno = todos)',
                      ),
                      MatchOptionWrap(
                        children: [
                          for (final sign in zodiacSigns)
                            FilterChip(
                              label: Text(sign),
                              selected: selections['zodiacSigns']!.contains(
                                sign,
                              ),
                              onSelected: busy
                                  ? null
                                  : (selected) => edit(() {
                                      if (selected) {
                                        selections['zodiacSigns']!.add(sign);
                                      } else {
                                        selections['zodiacSigns']!.remove(sign);
                                      }
                                    }),
                            ),
                        ],
                      ),
                      const Text(
                        'El filtro solo incluye personas que decidieron mostrar su signo.',
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Mostrar mi signo'),
                        value: showZodiac,
                        onChanged: busy
                            ? null
                            : (v) => edit(() => showZodiac = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Mostrar día y mes de mi cumpleaños'),
                        subtitle: const Text(
                          'Nunca se publica el año ni la fecha completa.',
                        ),
                        value: showBirthday,
                        onChanged: busy
                            ? null
                            : (v) => edit(() => showBirthday = v),
                      ),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: busy ? null : save,
                    icon: const Icon(Icons.check),
                    label: const Text('Guardar preferencias'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  Widget options(String key, String title, String type) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleSmall),
      if (key == 'hobbies')
        const Text('¿Qué te gusta hacer en tu tiempo libre?'),
      const SizedBox(height: 8),
      if (selections[key]!.isEmpty)
        Text('Aún no has elegido opciones.', style: Theme.of(context).textTheme.bodySmall)
      else
        MatchOptionWrap(
          runSpacing: 6,
          children: [
            for (final value in selections[key]!)
              InputChip(
                visualDensity: VisualDensity.compact,
                selected: true,
                showCheckmark: false,
                label: Text(value),
                onDeleted: busy
                    ? null
                    : () => edit(() => selections[key]!.remove(value)),
              ),
          ],
        ),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: widget.categoryValues == null ? categoryStreams[type] : null,
        builder: (ctx, s) {
          if (s.hasError) {
            return const Text('No se pudieron cargar las categorías.');
          }
          final names = List<String>.from(
            widget.categoryValues?[type] ??
                (s.data?.docs
                        .where((d) => d.data()['enabled'] == true)
                        .map((d) => d.data()['label'] as String)
                        .where((v) => v != 'Otros')
                        .toSet()
                        .toList() ??
                    []),
          )..sort();
          if (key == 'careers') {
            return CareerInterestPicker(
              careers: names,
              selected: selections[key]!,
              enabled: !busy,
              onAdd: (v) => addSelection(key, v),
              onOther: () => custom(key),
              onRemove: (v) => edit(() => selections[key]!.remove(v)),
            );
          }

          Widget choices(
            Iterable<String> entries, {
            bool customOption = false,
            String? title,
          }) {
            final available = entries
                .where((name) => !selections[key]!.contains(name))
                .toList();
            if (available.isEmpty && !customOption) return const SizedBox.shrink();
            return ExpansionTile(
              tilePadding: EdgeInsets.zero,
              dense: true,
              visualDensity: VisualDensity.compact,
              leading: const Icon(Icons.add_circle_outline, size: 18),
              title: Text(title ?? 'Agregar opciones (${available.length})'),
              childrenPadding: const EdgeInsets.only(bottom: 8),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: MatchOptionWrap(
                    children: [
                      for (final name in available)
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(name),
                          onPressed: busy ? null : () => addSelection(key, name),
                        ),
                      if (customOption)
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(key == 'hobbies' ? 'Otros…' : 'Otros'),
                          avatar: const Icon(Icons.add, size: 16),
                          onPressed: busy ? null : () => custom(key),
                        ),
                    ],
                  ),
                ),
              ],
            );
          }
          if (key != 'interests' || widget.categoryValues != null) {
            return choices(names, customOption: true, title: 'Agregar opciones (${names.length})');
          }
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: categoryStreams['interestCategory'],
            builder: (context, categories) {
              final groups =
                  categories.data?.docs
                      .where((d) => d.data()['enabled'] == true)
                      .toList() ??
                  [];
              if (groups.isEmpty) return choices(names, customOption: true, title: 'Agregar opciones (${names.length})');
              groups.sort(
                (a, b) =>
                    '${a.data()['label']}'.compareTo('${b.data()['label']}'),
              );
              final ids = groups.map((group) => group.id).toSet();
              final catalog =
                  s.data?.docs
                      .where(
                        (d) =>
                            d.data()['enabled'] == true &&
                            ids.contains(d.data()['categoryId']),
                      )
                      .map((d) => d.data())
                      .toList() ??
                  [];
              final grouped = catalog.map((d) => d['label']).toSet();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  choices(
                    names.where((name) => !grouped.contains(name)),
                    title: 'Sin categoría (${names.where((name) => !grouped.contains(name)).length})',
                  ),
                  for (final category in groups) ...[
                    const SizedBox(height: 8),
                    Text(
                      category.data()['label'],
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    choices(
                      catalog
                          .where((d) => d['categoryId'] == category.id)
                          .map((d) => d['label'] as String)
                          .toList()
                        ..sort(),
                      title: '${category.data()['label']}',
                    ),
                  ],
                  choices(
                    const <String>[],
                    customOption: true,
                    title: 'Agregar opción personalizada',
                  ),
                ],
              );
            },
          );
        },
      ),
    ],
  );
  void addSelection(String key, String value) {
    if (selections[key]!.any(
      (s) => academicSearchKey(s) == academicSearchKey(value),
    )) {
      return;
    }
    if (selections[key]!.length >= 30) {
      setState(() => error = 'Selecciona hasta 30 opciones.');
      return;
    }
    edit(() => selections[key]!.add(value));
  }

  Future<void> custom(String key) async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _CustomPreferenceDialog(existing: selections[key]!),
    );
    if (value != null && mounted) addSelection(key, value);
  }
}

class SocialConnections extends StatefulWidget {
  const SocialConnections({super.key, this.chats = false});
  final bool chats;
  @override
  State<SocialConnections> createState() => _SocialConnectionsState();
}

class _SocialConnectionsState extends State<SocialConnections> {
  late final uid = FirebaseAuth.instance.currentUser!.uid;
  late final baseQuery = FirebaseFirestore.instance
      .collection('matches')
      .where('members', arrayContains: uid)
      .orderBy(FieldPath.documentId);
  QueryDocumentSnapshot<Map<String, dynamic>>? cursor;
  final previous = <QueryDocumentSnapshot<Map<String, dynamic>>?>[];
  late Stream<QuerySnapshot<Map<String, dynamic>>> pageStream = baseQuery
      .limit(50)
      .snapshots();
  void selectPage() {
    pageStream =
        (cursor == null ? baseQuery : baseQuery.startAfterDocument(cursor!))
            .limit(50)
            .snapshots();
  }

  void nextPage(QueryDocumentSnapshot<Map<String, dynamic>> last) {
    if (cursor?.id == last.id) return;
    setState(() {
      previous.add(cursor);
      cursor = last;
      selectPage();
    });
  }

  void backPage() {
    if (previous.isEmpty) return;
    setState(() {
      cursor = previous.removeLast();
      selectPage();
    });
  }

  void resetPage() {
    setState(() {
      previous.clear();
      cursor = null;
      selectPage();
    });
  }

  @override
  void didUpdateWidget(covariant SocialConnections oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chats != widget.chats) {
      previous.clear();
      cursor = null;
      selectPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    if (currentUid == null) {
      return const Text('Inicia sesión para consultar tus conexiones.');
    }
    if (currentUid != uid) {
      return const Text('Tu sesión cambió. Vuelve a abrir esta sección.');
    }
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: pageStream,
      builder: (ctx, s) {
        if (s.hasError) {
          return const Text(
            'No se pudieron cargar tus conexiones. Comprueba tu conexión.',
          );
        }
        if (!s.hasData || s.connectionState == ConnectionState.waiting) {
          return const LinearProgressIndicator();
        }
        final rows = s.data!.docs
            .where(
              (d) =>
                  (d.data()['active'] == true ||
                      (widget.chats &&
                          d.data()['deletedParticipant'] == true)) &&
                  (!widget.chats || d.data()['lastMessageAt'] != null),
            )
            .toList();
        rows.sort(
          (a, b) =>
              ((b.data()['updatedAt'] as Timestamp?)?.millisecondsSinceEpoch ??
                      0)
                  .compareTo(
                    (a.data()['updatedAt'] as Timestamp?)
                            ?.millisecondsSinceEpoch ??
                        0,
                  ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                widget.chats ? 'Chats' : 'Tus matches',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            if (rows.isEmpty)
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: Icon(
                    widget.chats
                        ? Icons.chat_bubble_outline
                        : Icons.favorite_border,
                  ),
                  title: Text(
                    widget.chats
                        ? 'No hay conversaciones iniciadas en esta página.'
                        : 'No hay conexiones activas en esta página. Un Match aparece cuando ambos expresan interés.',
                  ),
                ),
              ),
            if (s.data!.docs.length == 50 || previous.isNotEmpty)
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Página ${previous.length + 1}'),
                  TextButton(
                    onPressed: previous.isEmpty ? null : backPage,
                    child: const Text('Anterior'),
                  ),
                  TextButton(
                    onPressed: s.data!.docs.length < 50
                        ? null
                        : () => nextPage(s.data!.docs.last),
                    child: const Text('Siguiente'),
                  ),
                  IconButton(
                    tooltip: 'Volver a la primera página',
                    onPressed: resetPage,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ...rows.map((d) {
              final p = d.data();
              final other = (p['members'] as List).firstWhere((v) => v != uid);
              final name = (p['names'] as Map?)?[other] ?? 'Estudiante';
              final unread = widget.chats && hasUnreadChat(p, uid);
              final colors = Theme.of(context).colorScheme;
              void openConversation() {
                Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => SocialChat(
                      matchId: d.id,
                      name: name,
                      readOnly: p['deletedParticipant'] == true,
                    ),
                  ),
                );
              }
              if (widget.chats) {
                return _ChatConversationTile(
                  matchId: d.id,
                  uid: uid,
                  otherUid: other,
                  name: name,
                  match: p,
                  unread: unread,
                  onTap: openConversation,
                  onPortraitTap: p['deletedParticipant'] == true
                      ? null
                      : () => showMatchProfilePreview(ctx, d.id),
                );
              }
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  leading: Tooltip(
                    message: 'Ver perfil',
                    child: InkWell(
                      onTap: p['deletedParticipant'] == true
                          ? null
                          : () => showMatchProfilePreview(ctx, d.id),
                      customBorder: const CircleBorder(),
                      child: CircleAvatar(
                        radius: 24,
                        backgroundColor: colors.surfaceContainerHighest,
                        child: ClipOval(
                          child: SizedBox.square(
                            dimension: 48,
                            child: p['deletedParticipant'] == true
                                ? Icon(
                                    Icons.person_outline_rounded,
                                    color: colors.onSurfaceVariant,
                                  )
                                : MatchPortrait(
                                    matchId: d.id,
                                    side: 'other',
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          style: unread
                              ? const TextStyle(fontWeight: FontWeight.w700)
                              : null,
                        ),
                      ),
                      if (unread) ...[
                        const SizedBox(width: 8),
                        const SocialUnreadDot(),
                      ],
                    ],
                  ),
                  subtitle: const Text('Conexión mutua · Abrir conversación', maxLines: 2, overflow: TextOverflow.ellipsis),
                  onTap: openConversation,
                  trailing: p['deletedParticipant'] == true
                      ? null
                      : IconButton(
                          tooltip: 'Finalizar conexión',
                          icon: const Icon(
                            Icons.person_remove_outlined,
                            size: 19,
                          ),
                          onPressed: () async {
                            final yes = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('¿Finalizar esta conexión?'),
                                content: const Text(
                                  'Ya no podrán enviar mensajes.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: const Text('Cancelar'),
                                  ),
                                  FilledButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('Finalizar'),
                                  ),
                                ],
                              ),
                            );
                            if (yes == true) {
                              try {
                                await Backend.call('/social/unmatch', {
                                  'uid': other,
                                });
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(
                                    context,
                                  ).showSnackBar(SnackBar(content: Text('$e')));
                                }
                              }
                            }
                          },
                        ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class _ChatConversationTile extends StatelessWidget {
  const _ChatConversationTile({
    required this.matchId,
    required this.uid,
    required this.otherUid,
    required this.name,
    required this.match,
    required this.unread,
    required this.onTap,
    required this.onPortraitTap,
  });

  final String matchId, uid, otherUid, name;
  final Map<String, dynamic> match;
  final bool unread;
  final VoidCallback onTap;
  final VoidCallback? onPortraitTap;

  String _time(BuildContext context, Timestamp? stamp) {
    if (stamp == null) return '';
    final date = boliviaChatTime(stamp.toDate());
    final now = boliviaChatTime(DateTime.now());
    if (date.year == now.year && date.month == now.month && date.day == now.day) {
      return TimeOfDay.fromDateTime(date).format(context);
    }
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final lastAt = match['lastMessageAt'] as Timestamp?;
    final receivedAt = (match['lastReceivedAt'] as Map?)?[otherUid] as Timestamp?;
    final mine = lastAt != null &&
        receivedAt != null &&
        receivedAt.compareTo(lastAt) >= 0;
    final receipt = (match['receipts'] as Map?)?[otherUid] as Map?;
    final readThrough = receipt?['readThrough'] as Timestamp?;
    final deliveredThrough = receipt?['deliveredThrough'] as Timestamp?;
    final seen = mine &&
        readThrough != null &&
        readThrough.compareTo(lastAt) >= 0;
    final delivered = mine &&
        deliveredThrough != null &&
        deliveredThrough.compareTo(lastAt) >= 0;
    final preview = (match['lastMessagePreview'] as String?)?.trim();

    return Card(
      margin: const EdgeInsets.only(bottom: 7),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Tooltip(
                message: 'Ver perfil',
                child: InkWell(
                  onTap: onPortraitTap,
                  customBorder: const CircleBorder(),
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: colors.surfaceContainerHighest,
                    child: ClipOval(
                      child: SizedBox.square(
                        dimension: 48,
                        child: match['deletedParticipant'] == true
                            ? Icon(Icons.person_outline, color: colors.primary)
                            : MatchPortrait(matchId: matchId, side: 'other'),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: unread ? FontWeight.w800 : FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _time(context, lastAt),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: unread ? colors.primary : colors.onSurfaceVariant,
                            fontWeight: unread ? FontWeight.w700 : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (mine) ...[
                          Tooltip(
                            message: seen ? 'Leído' : delivered ? 'Entregado' : 'Enviado',
                            child: Icon(
                              delivered || seen ? Icons.done_all : Icons.done,
                              size: 16,
                              color: seen ? const Color(0xFF258D58) : colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Text(
                            preview?.isNotEmpty == true
                                ? preview!
                                : 'Abre para ver tus mensajes',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: unread ? colors.onSurface : colors.onSurfaceVariant,
                              fontWeight: unread ? FontWeight.w700 : FontWeight.w400,
                            ),
                          ),
                        ),
                        if (unread) ...[
                          const SizedBox(width: 8),
                          _UnreadMessagesBadge(matchId: matchId, uid: uid, readThrough: (match['receipts'] as Map?)?[uid] is Map ? ((match['receipts'] as Map)[uid] as Map)['readThrough'] as Timestamp? : null),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UnreadMessagesBadge extends StatelessWidget {
  const _UnreadMessagesBadge({
    required this.matchId,
    required this.uid,
    required this.readThrough,
  });

  final String matchId, uid;
  final Timestamp? readThrough;

  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance
        .collection('matches/$matchId/messages')
        .orderBy('createdAt', descending: true)
        .limit(100);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        var count = 0;
        if (snapshot.hasData) {
          count = snapshot.data!.docs.where((message) {
            final data = message.data();
            final createdAt = data['createdAt'] as Timestamp?;
            return data['senderUid'] != uid &&
                createdAt != null &&
                (readThrough == null || createdAt.compareTo(readThrough!) > 0) &&
                !(data['hiddenBy'] as List? ?? const []).contains(uid);
          }).length;
        }
        if (snapshot.hasError || !snapshot.hasData || count == 0) {
          return const SocialUnreadDot();
        }
        final label = count >= 100 ? '99+' : '$count';
        return Semantics(
          label: '$count mensajes sin leer',
          child: Container(
            constraints: const BoxConstraints(minWidth: 21, minHeight: 21),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFF218B52),
              shape: BoxShape.circle,
            ),
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        );
      },
    );
  }
}

class SocialChat extends StatefulWidget {
  const SocialChat({
    super.key,
    required this.matchId,
    required this.name,
    this.readOnly = false,
  });
  final String matchId, name;
  final bool readOnly;
  @override
  State<SocialChat> createState() => _SocialChatState();
}

class _SocialChatState extends State<SocialChat> {
  final text = TextEditingController();
  bool busy = false;
  String? pendingId, pendingText;
  late final connection = FirebaseFirestore.instance
      .doc('matches/${widget.matchId}')
      .snapshots();
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> send() async {
    if (widget.readOnly || text.text.trim().isEmpty || busy) return;
    setState(() => busy = true);
    final message = text.text.trim();
    if (pendingText != message) {
      pendingText = message;
      pendingId = null;
    }
    pendingId ??= List.generate(
      16,
      (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    try {
      await Backend.call('/social/message', {
        'matchId': widget.matchId,
        'text': message,
        'requestId': pendingId,
      });
      if (!mounted) return;
      text.clear();
      pendingId = null;
      pendingText = null;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(
        body: Center(
          child: Text('Tu sesión terminó. Vuelve a iniciar sesión.'),
        ),
      );
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: connection,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final match = snapshot.data?.data();
        final member = (match?['members'] as List?)?.contains(uid) == true;
        final archived =
            widget.readOnly && match?['deletedParticipant'] == true;
        if (snapshot.hasError ||
            !member ||
            (match?['active'] != true && !archived)) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Conversación no disponible.')),
          );
        }
        final active = !widget.readOnly && match?['active'] == true;
        return conversation(context, uid, active);
      },
    );
  }

  Widget conversation(BuildContext context, String uid, bool active) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        leading: const BackButton(),
        title: ChatContactTitle(
          name: widget.name,
          portrait: widget.readOnly
              ? const Icon(Icons.person_outline)
              : MatchPortrait(matchId: widget.matchId, side: 'other'),
          onPortraitTap: widget.readOnly
              ? null
              : () => showMatchProfilePreview(context, widget.matchId),
        ),
        actions: [
          if (!widget.readOnly)
            PopupMenuButton<String>(
              tooltip: 'Opciones de conversación',
              icon: const Icon(Icons.more_vert),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'report', child: Text('Denunciar')),
                PopupMenuItem(value: 'block', child: Text('Bloquear')),
                PopupMenuItem(value: 'unmatch', child: Text('Eliminar Match')),
              ],
              onSelected: (action) async {
                try {
                  final match = await FirebaseFirestore.instance
                      .doc('matches/${widget.matchId}')
                      .get();
                  final members = List<String>.from(
                    match.data()?['members'] ?? [],
                  );
                  if (!members.contains(uid)) {
                    throw const ApiException(
                      'No tienes acceso a esta conversación.',
                    );
                  }
                  final other = members.firstWhere((m) => m != uid);
                  if (!context.mounted) return;
                  if (action == 'report') {
                    await showReportDialog(
                      context,
                      targetUid: other,
                      targetName: widget.name,
                    );
                  } else {
                    final yes = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(
                          action == 'block'
                              ? '¿Bloquear esta cuenta?'
                              : '¿Eliminar este Match?',
                        ),
                        content: const Text(
                          'Se detendrá la conversación y ya no podrán enviarse mensajes.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancelar'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Confirmar'),
                          ),
                        ],
                      ),
                    );
                    if (yes != true || !context.mounted) return;
                    await Backend.call(
                      action == 'block' ? '/social/block' : '/social/unmatch',
                      {'uid': other},
                    );
                    if (context.mounted) Navigator.pop(context);
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
            ),
        ],
      ),
      body: MatchPageBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: ChatDock(
              messages: ChatTimeline(
                key: ValueKey(widget.matchId),
                matchId: widget.matchId,
                uid: uid,
              ),
              composer: widget.readOnly
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Cuenta eliminada · Historial de solo lectura.',
                      ),
                    )
                  : active
                  ? Material(
                      color: Theme.of(context).colorScheme.surface,
                      shape: Border(
                        top: BorderSide(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(6, 8, 8, 8),
                        child: ChatAttachmentComposer(
                          matchId: widget.matchId,
                          input: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              IconButton(
                                tooltip: 'Insertar emoji',
                                onPressed: busy
                                    ? null
                                    : () async {
                                        final emoji = await pickChatEmoji(
                                          context,
                                        );
                                        if (emoji == null || !mounted) return;
                                        final selected = text.selection;
                                        final start = selected.isValid
                                                ? selected.start
                                                : text.text.length,
                                            end = selected.isValid
                                                ? selected.end
                                                : text.text.length;
                                        final value = text.text.replaceRange(
                                          start,
                                          end,
                                          emoji,
                                        );
                                        if (value.length > 2000) return;
                                        text.value = TextEditingValue(
                                          text: value,
                                          selection: TextSelection.collapsed(
                                            offset: start + emoji.length,
                                          ),
                                        );
                                        pendingId = null;
                                      },
                                icon: const Icon(
                                  Icons.emoji_emotions_outlined,
                                  size: 21,
                                ),
                              ),
                              Expanded(
                                child: TextField(
                                  controller: text,
                                  enabled: !busy,
                                  maxLength: 2000,
                                  minLines: 1,
                                  maxLines: 4,
                                  onChanged: (_) => pendingId = null,
                                  decoration: const InputDecoration(
                                    hintText: 'Escribe un mensaje…',
                                    counterText: '',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filled(
                                tooltip: 'Enviar mensaje',
                                style: IconButton.styleFrom(
                                  backgroundColor: Theme.of(context)
                                      .colorScheme
                                      .primaryContainer,
                                  foregroundColor: Theme.of(context)
                                      .colorScheme
                                      .onPrimaryContainer,
                                ),
                                onPressed: busy ? null : send,
                                icon: busy
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.send, size: 19),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomPreferenceDialog extends StatefulWidget {
  const _CustomPreferenceDialog({required this.existing});
  final List<String> existing;
  @override
  State<_CustomPreferenceDialog> createState() =>
      _CustomPreferenceDialogState();
}

class _CustomPreferenceDialogState extends State<_CustomPreferenceDialog> {
  final text = TextEditingController();
  String? validation;
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Agregar opción personalizada'),
    content: TextField(
      controller: text,
      maxLength: 100,
      decoration: InputDecoration(
        labelText: 'Escribe una opción',
        errorText: validation,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          final v = text.text.trim();
          if (v.length < 2 ||
              v.toLowerCase() == 'otros' ||
              widget.existing.any((s) => s.toLowerCase() == v.toLowerCase())) {
            setState(
              () => validation =
                  'Escribe una opción válida que no esté repetida.',
            );
            return;
          }
          Navigator.pop(context, v);
        },
        child: const Text('Agregar'),
      ),
    ],
  );
}
