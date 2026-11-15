import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'backend.dart';

abstract class ProfileRepository {
  Future<Map<String, dynamic>> read();
  Stream<Map<String, dynamic>> watch();
  Future<void> save(Map<String, dynamic> fields);
  Future<void> setVisible(bool visible);
}

class FirebaseProfileRepository implements ProfileRepository {
  String get uid => FirebaseAuth.instance.currentUser!.uid;
  @override
  Future<Map<String, dynamic>> read() async {
    final private = await FirebaseFirestore.instance.doc('users/$uid').get();
    final public = await FirebaseFirestore.instance.doc('profiles/$uid').get();
    return {
      'private': private.data() ?? <String, dynamic>{},
      'public': public.data() ?? <String, dynamic>{},
    };
  }

  @override
  Stream<Map<String, dynamic>> watch() => FirebaseFirestore.instance
      .doc('profiles/$uid')
      .snapshots()
      .map((doc) => doc.data() ?? <String, dynamic>{});
  @override
  Future<void> save(Map<String, dynamic> fields) async {
    await Backend.call('/profile/save', fields);
    await FirebaseAuth.instance.currentUser!.updateDisplayName(
      fields['firstName'],
    );
  }

  @override
  Future<void> setVisible(bool visible) async {
    await Backend.call('/profile/visibility', {'visible': visible});
  }
}
