import 'dart:math';
import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'auth_service.dart';
import 'backend.dart';

class AccountDeletionPage extends StatefulWidget {
  const AccountDeletionPage({super.key});
  @override
  State<AccountDeletionPage> createState() => _AccountDeletionPageState();
}

class _AccountDeletionPageState extends State<AccountDeletionPage> {
  final password = TextEditingController(),
      confirmation = TextEditingController();
  bool busy = false, hidden = true, accepted = false, complete = false;
  String? message;
  Map<String, dynamic>? receipt;
  @override
  void dispose() {
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  Future<void> refreshStatus() async {
    final proof = receipt;
    if (proof == null || busy) return;
    setState(() => busy = true);
    try {
      final r = await http
          .post(
            Uri.parse('${Backend.base}/account/deletion-status'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'id': proof['id'], 'receipt': proof['receipt']}),
          )
          .timeout(const Duration(seconds: 25));
      if (r.statusCode != 200) {
        throw const ApiException('No se pudo consultar el estado.');
      }
      final result = jsonDecode(r.body) as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          complete = result['state'] == 'complete';
          message = complete
              ? 'Eliminación completada. La auditoría mínima se conserva durante 12 meses. No se borró el historial legítimo de otras personas.'
              : 'Acceso retirado. La eliminación continúa en el servidor y se reintentará si un proveedor no responde. Puedes volver a consultar el estado.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => message = 'Acceso retirado. No se pudo confirmar la eliminación completa; vuelve a consultar. El servidor conserva la operación para reintentar.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<bool> recoverAccepted() async {
    if (receipt == null) return false;
    try {
      final r = await http
          .post(
            Uri.parse('${Backend.base}/account/deletion-status'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'id': receipt!['id'],
              'receipt': receipt!['receipt'],
            }),
          )
          .timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return false;
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        setState(() {
          accepted = true;
          message = 'Solicitud confirmada en el servidor. Acceso retirado. Consulta el estado para comprobar la eliminación completa.';
        });
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> remove() async {
    if (busy || accepted) return;
    if (confirmation.text != 'ELIMINAR MI CUENTA' || password.text.isEmpty) {
      setState(
        () => message = 'Introduce tu contraseña y escribe ELIMINAR MI CUENTA.',
      );
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user?.email == null) {
        throw const ApiException('Inicia sesión nuevamente.');
      }
      await user!.reauthenticateWithCredential(
        EmailAuthProvider.credential(
          email: user.email!,
          password: password.text,
        ),
      );
      await user.getIdToken(true);
      String nonce() => List.generate(
        32,
        (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      receipt ??= {'id': nonce(), 'receipt': nonce()};
      final r = await Backend.call('/account/delete', {
        'confirmation': confirmation.text,
        'id': receipt!['id'],
        'receipt': receipt!['receipt'],
      });
      receipt = r;
      accepted = true;
      password.clear();
      confirmation.clear();
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        setState(
          () => message = 'Solicitud confirmada. El acceso y la visibilidad están retirados. La eliminación de los datos está en proceso.',
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => message = authMessage(e.code));
    } catch (e) {
      final recovered = await recoverAccepted();
      if (!recovered && mounted) setState(() => message = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Eliminar mi cuenta')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Esta operación retira tu acceso, sesiones y perfil. Elimina tus datos personales, fotos, archivos y preferencias. El carnet también se elimina, salvo obligación legal o investigación justificada. Se conserva auditoría mínima durante 12 meses y el historial legítimo de la otra persona queda anonimizado. La cuenta propietaria está protegida.',
              ),
              const SizedBox(height: 20),
              if (!accepted) ...[
                TextField(
                  controller: password,
                  obscureText: hidden,
                  enabled: !busy,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: 'Contraseña actual',
                    suffixIcon: IconButton(
                      tooltip: hidden
                          ? 'Mostrar contraseña'
                          : 'Ocultar contraseña',
                      onPressed: () => setState(() => hidden = !hidden),
                      icon: Icon(
                        hidden
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: confirmation,
                  enabled: !busy,
                  decoration: const InputDecoration(
                    labelText: 'Escribe ELIMINAR MI CUENTA',
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: busy ? null : remove,
                  icon: const Icon(Icons.person_remove_outlined),
                  label: const Text('Confirmar eliminación'),
                ),
              ],
              if (message != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(message!, key: const Key('deletion-status')),
                ),
              if (busy) const LinearProgressIndicator(),
              if (accepted && !complete)
                OutlinedButton(
                  onPressed: busy ? null : refreshStatus,
                  child: const Text('Consultar estado de eliminación'),
                ),
              if (accepted)
                TextButton(
                  onPressed: () =>
                      Navigator.popUntil(context, (r) => r.isFirst),
                  child: const Text('Volver al inicio'),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
