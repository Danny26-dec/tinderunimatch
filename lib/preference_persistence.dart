import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backend.dart';

typedef PreferenceRequest = Future<Map<String, dynamic>> Function(
  String,
  Map<String, dynamic>,
);

/// One ordered writer per account. A failed write never discards the latest draft.
class PreferencePersistence extends ChangeNotifier {
  PreferencePersistence(this.uid, this.request);
  final String uid;
  final PreferenceRequest request;
  static final _accounts = <String, PreferencePersistence>{};
  static PreferencePersistence current() {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return _accounts.putIfAbsent(
      uid,
      () => PreferencePersistence(uid, (path, data) {
        if (FirebaseAuth.instance.currentUser?.uid != uid) {
          throw const ApiException(
            'La sesión cambió. Tus cambios pendientes siguen protegidos en esta cuenta.',
          );
        }
        return Backend.call(path, data);
      }),
    );
  }

  String get key => 'matchu.preferenceDraft.$uid';
  Map<String, dynamic>? _latest;
  Map<String, dynamic> birth = {};
  int revision = 0, savedRevision = 0;
  bool loaded = false;
  String? error;
  Future<void>? _writer;
  Future<void> _disk = Future.value();
  bool get saving => _writer != null;
  bool get pending => revision > savedRevision;
  static Map<String, dynamic> clone(Map<String, dynamic> value) =>
      Map<String, dynamic>.from(jsonDecode(jsonEncode(value)));
  Future<Map<String, dynamic>> read() async {
    final hadLocal = pending, startedRevision = revision;
    final result = await request('/social/preferences/get', {});
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    Map<String, dynamic>? draft;
    if (raw != null) {
      try {
        draft = Map<String, dynamic>.from(jsonDecode(raw));
      } catch (_) {
        /* Never replace remote data with malformed local state. */
      }
    }
    birth = Map<String, dynamic>.from(result['birth'] ?? {});
    final local = (hadLocal || pending || revision != startedRevision)
        ? _latest
        : draft;
    _latest = clone(
      local ?? Map<String, dynamic>.from(result['preferences'] ?? {}),
    );
    loaded = true;
    if (local != null && !pending) {
      revision++;
    }
    if (pending) _start();
    return clone(_latest!);
  }

  void update(Map<String, dynamic> value) {
    if (!loaded) return;
    _latest = clone(value);
    revision++;
    error = null;
    final encoded = jsonEncode(_latest);
    _disk = _disk.catchError((Object _) {}).then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, encoded);
    });
    _start();
  }

  void _start() {
    if (_writer != null || !pending) return;
    _writer = _drain();
    notifyListeners();
    _writer!.whenComplete(() {
      _writer = null;
      notifyListeners();
      if (pending && error == null) _start();
    });
  }

  Future<void> _drain() async {
    while (pending) {
      try {
        // Coalesce rapid edits (for example, selecting several chips) into one save.
        await Future<void>.delayed(const Duration(milliseconds: 300));
        await _disk;
        final version = revision, data = clone(_latest!);
        await request('/social/preferences/save', data);
        savedRevision = version;
        error = null;
        if (version == revision) {
          _disk = _disk.then((_) async {
            if (version == revision) {
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove(key);
            }
          });
          await _disk;
        }
      } catch (e) {
        error = '$e';
        notifyListeners();
        return;
      }
      notifyListeners();
    }
  }

  Future<bool> flush() async {
    _start();
    while (_writer != null) {
      await _writer;
      await Future<void>.delayed(Duration.zero);
      if (error != null) break;
    }
    return !pending;
  }
}
