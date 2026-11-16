import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'backend.dart';
import 'logout_cleanup.dart'
    if (dart.library.js_interop) 'logout_cleanup_web.dart';

String? validateEmail(String? value) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value?.trim() ?? '')
    ? null
    : 'Introduce un correo válido.';
String? validatePassword(String? value) =>
    (value?.length ?? 0) >= 12 ? null : 'Utiliza al menos 12 caracteres.';
String authMessage(String code) => switch (code) {
  'email-already-in-use' =>
    'Este correo ya tiene una cuenta. Inicia sesión o recupera tu contraseña.',
  'invalid-email' => 'El correo no es válido.',
  'weak-password' => 'La contraseña no cumple los requisitos de seguridad.',
  'invalid-credential' ||
  'wrong-password' ||
  'user-not-found' => 'Correo o contraseña incorrectos.',
  'too-many-requests' => 'Demasiados intentos. Espera unos minutos.',
  'network-request-failed' => 'Comprueba tu conexión a Internet.',
  'user-disabled' => 'Esta cuenta está deshabilitada.',
  'email-not-verified' => 'El correo todavía no está verificado. Abre el enlace recibido y vuelve a comprobarlo.',
  'permission-denied' => 'No tienes permiso para acceder a estos datos.',
  _ => 'No se pudo completar la operación. Inténtalo nuevamente.',
};

class AuthService {
  FirebaseAuth get auth => FirebaseAuth.instance;
  Future<void> ensureProfile(User user, {String? name}) async {
    final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final doc = await tx.get(ref);
      if (!doc.exists) {
        tx.set(ref, {
          'uid': user.uid,
          'email': user.email,
          'displayName': name ?? user.displayName ?? 'Estudiante',
          'role': 'estudiante',
          'searchReady': false,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Future<void> register(String name, String email, String password) async {
    final credential = await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    await user.updateDisplayName(name.trim());
    await ensureProfile(user, name: name.trim());
    await user.sendEmailVerification();
  }

  Future<void> login(String email, String password) async {
    final credential = await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await ensureProfile(credential.user!);
  }

  Future<void> refresh() async {
    await auth.currentUser?.reload();
    await auth.currentUser?.getIdToken(true);
    final user = auth.currentUser;
    if (user != null) {
      await ensureProfile(user);
    }
  }

  Future<void> resend() async {
    final user = auth.currentUser!;
    await ensureProfile(user);
    await user.sendEmailVerification();
  }

  Future<void> reset(String email) =>
      auth.sendPasswordResetEmail(email: email.trim());
  Future<void> logout() async {
    try {
      if (auth.currentUser?.emailVerified == true) {
        await Backend.call('/logout').timeout(const Duration(seconds: 2));
      }
    } catch (_) {
      /* Local sign-out must remain available offline. */
    }
    await auth.signOut();
    reloadAfterLogout();
  }
}
