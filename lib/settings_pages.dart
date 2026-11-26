import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'auth_service.dart';
import 'match_theme.dart';
import 'match_visuals.dart';

class SettingsMenuLabel extends StatelessWidget {
  const SettingsMenuLabel(this.title, this.icon, {super.key});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 18),
      const SizedBox(width: 10),
      Flexible(child: Text(title)),
    ],
  );
}

class SessionExitMenuLabel extends StatelessWidget {
  const SessionExitMenuLabel({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: MatchColors.sessionExit(theme.brightness == Brightness.dark),
        borderRadius: BorderRadius.circular(11),
      ),
      child: IconTheme.merge(
        data: const IconThemeData(color: MatchColors.onSelected),
        child: DefaultTextStyle.merge(
          style: const TextStyle(
            color: MatchColors.onSelected,
            fontWeight: FontWeight.w700,
          ),
          child: const SettingsMenuLabel('Cerrar sesión', Icons.logout_rounded),
        ),
      ),
    );
  }
}

class ThemeMenuLabel extends StatelessWidget {
  const ThemeMenuLabel({super.key});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SettingsMenuLabel(
      dark ? 'Modo claro' : 'Modo oscuro',
      dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
    );
  }
}

class PasswordPage extends StatefulWidget {
  const PasswordPage({super.key});
  @override
  State<PasswordPage> createState() => _PasswordPageState();
}

class _PasswordPageState extends State<PasswordPage> {
  final form = GlobalKey<FormState>();
  final old = TextEditingController(),
      next = TextEditingController(),
      confirm = TextEditingController();
  bool busy = false;
  bool hideCurrent = true;
  bool hideNew = true;
  String message = '';
  @override
  void dispose() {
    old.dispose();
    next.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (mounted) setState(() => message = 'Inicia sesión nuevamente.');
        return;
      }
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: user.email!, password: old.text),
      );
      await user.updatePassword(next.text);
      if (!mounted) return;
      old.clear();
      next.clear();
      confirm.clear();
      hideCurrent = true;
      hideNew = true;
      if (mounted) setState(() => message = 'Contraseña actualizada.');
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => message = authMessage(e.code));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Cambiar contraseña')),
    body: MatchPageBackground(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: 420,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Form(
                  key: form,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: old,
                        autocorrect: false,
                        enableSuggestions: false,
                        obscureText: hideCurrent,
                        decoration: InputDecoration(
                          labelText: 'Contraseña actual',
                          suffixIcon: IconButton(
                            tooltip: hideCurrent
                                ? 'Mostrar contraseña actual'
                                : 'Ocultar contraseña actual',
                            onPressed: () =>
                                setState(() => hideCurrent = !hideCurrent),
                            icon: Icon(
                              hideCurrent
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (v) => v == null || v.isEmpty
                            ? 'Introduce tu contraseña actual'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: next,
                        autocorrect: false,
                        enableSuggestions: false,
                        obscureText: hideNew,
                        decoration: InputDecoration(
                          labelText: 'Nueva contraseña',
                          suffixIcon: IconButton(
                            tooltip: hideNew
                                ? 'Mostrar nueva contraseña'
                                : 'Ocultar nueva contraseña',
                            onPressed: () => setState(() => hideNew = !hideNew),
                            icon: Icon(
                              hideNew
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: validatePassword,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: confirm,
                        autocorrect: false,
                        enableSuggestions: false,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Confirmar contraseña',
                        ),
                        validator: (v) => v != next.text
                            ? 'Las contraseñas no coinciden'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: busy ? null : submit,
                        child: const Text('Actualizar contraseña'),
                      ),
                      if (busy) const LinearProgressIndicator(),
                      Text(message),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class LegalPage extends StatelessWidget {
  const LegalPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Términos y privacidad')),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Términos y privacidad de MatchU',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              const Text(
                'Condiciones aprobadas para la etapa actual del proyecto. Algunas funciones todavía están en desarrollo y su disponibilidad se indica en la aplicación.',
              ),
              const SizedBox(height: 24),
              Text(
                'Uso de MatchU',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SelectableText(
                'MatchU es una aplicación general para estudiantes de distintas universidades mayores de 18 años. Cada persona debe proporcionar información propia y auténtica. La verificación de correo mediante enlace y la aprobación del carnet universitario son requisitos distintos.\n\nLa visibilidad del perfil requiere una cuenta habilitada, correo verificado, información completa, de una a cuatro fotografías personales, carnet aprobado y activación voluntaria. El carnet se envía por separado de las fotografías personales.',
              ),
              const SizedBox(height: 24),
              Text(
                'Protección de datos',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SelectableText(
                'Los datos de cuenta y perfiles se almacenan en Firebase; las imágenes se gestionan mediante Cloudinary. El correo, la fecha de nacimiento completa, el carnet y la ubicación precisa no forman parte de la información pública de descubrimiento. Las imágenes del carnet solo pueden ser consultadas por su titular y personal con permiso vigente de verificación.\n\nEl acceso administrativo depende de roles y permisos autorizados. El sistema no habilita acceso administrativo indiscriminado a conversaciones privadas ni a contraseñas. Las contraseñas son gestionadas por Firebase Authentication y no se guardan en texto plano por MatchU.',
              ),
              const SizedBox(height: 24),
              Text(
                'Conservación aprobada',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SelectableText(
                'Carnets universitarios: 30 días después de finalizar la verificación.\nHistorial de auditoría: 12 meses desde la fecha del evento.\n\nEliminación de cuenta: requiere contraseña y confirmación explícita desde Ajustes. Retira acceso, sesiones y visibilidad; elimina datos personales, fotos, archivos, preferencias y carnet. Solo se retiene evidencia por obligación legal o investigación documentada. El historial legítimo del otro participante se conserva anonimizado. La cuenta propietaria está protegida. Los fallos parciales se reintentan en el servidor y el estado puede consultarse con el comprobante privado. La auditoría mínima se conserva 12 meses; la depuración por vencimiento no se automatiza.',
              ),
              const SizedBox(height: 24),
              Text(
                'Contacto y soporte',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SelectableText(
                'El canal de soporte será un formulario de contacto dentro de MatchU. Su implementación está pendiente y todavía no permite enviar solicitudes. El correo personal de la propietaria se mantiene privado y no se publica como dirección de soporte.',
              ),
              const SizedBox(height: 12),
              const OutlinedButton(
                onPressed: null,
                child: Text('Formulario de contacto · pendiente'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
