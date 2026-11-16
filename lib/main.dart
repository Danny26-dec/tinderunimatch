import 'account_deletion_page.dart';
import 'social_settings_pages.dart';
import 'match_theme.dart';
export 'match_theme.dart' show matchTheme;
import 'match_visuals.dart';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_options.dart';
import 'auth_service.dart';
import 'account_views.dart';
import 'backend.dart';
import 'settings_pages.dart';
import 'theme_store.dart';
import 'notifications_menu.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final options = DefaultFirebaseOptions.currentPlatform;
  if (options.projectId != 'base-af85d') {
    throw StateError('Proyecto no autorizado');
  }
  await Firebase.initializeApp(options: options);
  await FirebaseAuth.instance.setLanguageCode('es');
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: false,
  );
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool dark = true;
  @override
  void initState() {
    super.initState();
    ThemeStore.load().then((value) {
      if (mounted) setState(() => dark = value);
    });
  }

  Future<void> toggleTheme() async {
    setState(() => dark = !dark);
    await ThemeStore.save(dark);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'MatchU',
    locale: const Locale('es'),
    supportedLocales: const [Locale('es')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    debugShowCheckedModeBanner: false,
    themeAnimationDuration: Duration.zero,
    theme: matchTheme(false),
    darkTheme: matchTheme(true),
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    home: AccessPage(onTheme: toggleTheme),
  );
}

class AccessPage extends StatefulWidget {
  const AccessPage({super.key, required this.onTheme});
  final VoidCallback onTheme;
  @override
  State<AccessPage> createState() => _AccessPageState();
}

class _AccessPageState extends State<AccessPage> {
  final service = AuthService();
  final form = GlobalKey<FormState>();
  final email = TextEditingController(),
      password = TextEditingController(),
      name = TextEditingController(),
      confirm = TextEditingController();
  String page = 'login', message = '';
  bool busy = false, hidden = true;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> action(
    Future<void> Function() task, {
    String success = '',
  }) async {
    setState(() {
      busy = true;
      message = '';
    });
    try {
      await task();
      if (mounted) {
        setState(() => message = success);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => message = e.message);
      }
    } on FirebaseException catch (e) {
      if (mounted) {
        setState(() => message = authMessage(e.code));
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => message =
              'No se pudo completar la operación. Puedes volver a intentarlo.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  void navigate(String target) {
    setState(() {
      page = target == 'welcome' ? 'login' : target;
      message = '';
      password.clear();
      confirm.clear();
    });
  }

  Widget field(
    TextEditingController controller,
    String label,
    String? Function(String?) validator, {
    bool secret = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: controller,
      validator: validator,
      enabled: !busy,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurface,
        fontSize: 16,
      ),
      obscureText: secret && hidden,
      autocorrect: !secret,
      enableSuggestions: !secret,
      keyboardType: controller == email
          ? TextInputType.emailAddress
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        prefixIcon: Icon(
          controller == email
              ? Icons.alternate_email
              : secret
              ? Icons.lock_outline
              : Icons.person_outline,
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
        suffixIcon: secret
            ? IconButton(
                onPressed: () => setState(() => hidden = !hidden),
                icon: Icon(
                  hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              )
            : null,
      ),
    ),
  );
  Widget button(String text, VoidCallback callback) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: GradientAction(text: text, onPressed: busy ? null : callback),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      toolbarHeight: 76,
      title: FirebaseAuth.instance.currentUser?.emailVerified == true
          ? const MatchBrand(compact: true)
          : const Text(
              'Bienvenido',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
            ),
      actions: [
        if (FirebaseAuth.instance.currentUser?.emailVerified == true)
          NotificationBell(
            key: ValueKey(FirebaseAuth.instance.currentUser!.uid),
            uid: FirebaseAuth.instance.currentUser!.uid,
          ),
        PopupMenuButton<String>(
          tooltip: 'Ajustes',
          icon: CircleAvatar(
            key: ValueKey(Theme.of(context).brightness),
            radius: 20,
            backgroundColor: Theme.of(context).brightness == Brightness.dark
                ? MatchColors.nightSurface
                : MatchColors.white,
            child: Icon(
              Icons.settings_outlined,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          onSelected: (v) {
            if (v == 'deleteAccount') {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const AccountDeletionPage(),
                ),
              );
            }
            if (v == 'theme') widget.onTheme();
            if (v == 'blocked') {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const BlockedAccountsPage(),
                ),
              );
            }
            if (v == 'notifications') {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationPreferencesPage(),
                ),
              );
            }
            if (v == 'password') {
              Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const PasswordPage()),
              );
            }
            if (v == 'legal') {
              Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const LegalPage()),
              );
            }
            if (v == 'logout') {
              action(() async {
                await service.logout();
                password.clear();
                confirm.clear();
                name.clear();
                email.clear();
                navigate('welcome');
              });
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: 'theme', child: const ThemeMenuLabel()),
            if (FirebaseAuth.instance.currentUser != null)
              const PopupMenuItem(
                value: 'password',
                child: Text('Cambiar contraseña'),
              ),
            if (FirebaseAuth.instance.currentUser?.emailVerified == true) ...[
              const PopupMenuItem(
                value: 'blocked',
                child: Text('Cuentas bloqueadas'),
              ),
              const PopupMenuItem(
                value: 'notifications',
                child: Text('Preferencias de notificaciones'),
              ),
            ],
            const PopupMenuItem(
              value: 'legal',
              child: Text('Privacidad y condiciones'),
            ),
            if (FirebaseAuth.instance.currentUser != null)
              const PopupMenuItem(
                value: 'deleteAccount',
                child: Text('Eliminar mi cuenta'),
              ),
            if (FirebaseAuth.instance.currentUser != null)
              const PopupMenuItem(
                value: 'logout',
                child: Text('Cerrar sesión'),
              ),
          ],
        ),
      ],
    ),
    body: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: Theme.of(context).brightness == Brightness.dark
              ? const [MatchColors.night, MatchColors.night]
              : const [MatchColors.lilac, MatchColors.pink, MatchColors.peach],
        ),
      ),
      child: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.userChanges(),
        builder: (context, snapshot) {
          final user = snapshot.data;
          final signed = user != null;
          if (signed && user.emailVerified) {
            return MatchPageBackground(
              child: AccountViews(key: ValueKey(user.uid), user: user),
            );
          }
          return MatchAuthShell(
            showIntro: !signed,
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    signed
                        ? 'Verifica tu correo'
                        : page == 'register'
                        ? 'Crea tu cuenta'
                        : page == 'reset'
                        ? 'Recupera tu contraseña'
                        : 'Inicia sesión',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    signed
                        ? 'Abre el enlace enviado a ${user.email}. Si no aparece, revisa spam. Después vuelve y comprueba tu correo.'
                        : page == 'register'
                        ? 'Tu próxima historia comienza contigo.'
                        : page == 'reset'
                        ? 'Te enviaremos un enlace para volver a tu cuenta.'
                        : 'Qué bonito volver a encontrarte.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (signed) ...[
                    if (user.emailVerified)
                      AccountViews(key: ValueKey(user.uid), user: user),
                    if (!user.emailVerified) ...[
                      button(
                        'Ya verifiqué mi correo',
                        () => action(() async {
                          await service.refresh();
                          if (service.auth.currentUser?.emailVerified != true) {
                            throw FirebaseAuthException(
                              code: 'email-not-verified',
                            );
                          }
                        }, success: 'Correo actualizado.'),
                      ),
                      button(
                        'Reenviar enlace',
                        () => action(
                          service.resend,
                          success: 'Enlace enviado. Revisa tu correo.',
                        ),
                      ),
                    ],
                    button(
                      'Cerrar sesión',
                      () => action(() async {
                        await service.logout();
                        password.clear();
                        confirm.clear();
                        name.clear();
                        email.clear();
                        navigate('welcome');
                      }),
                    ),
                  ] else ...[
                    if (page == 'register')
                      field(
                        name,
                        'Tu nombre',
                        (v) =>
                            (v?.trim().length ?? 0) < 2 || v!.trim().length > 80
                            ? 'Introduce entre 2 y 80 caracteres.'
                            : null,
                      ),
                    field(email, 'Correo electrónico', validateEmail),
                    if (page != 'reset')
                      field(
                        password,
                        'Contraseña',
                        page == 'register'
                            ? validatePassword
                            : (v) => v == null || v.isEmpty
                                  ? 'Introduce tu contraseña.'
                                  : null,
                        secret: true,
                      ),
                    if (page == 'register')
                      field(
                        confirm,
                        'Confirma tu contraseña',
                        (v) => v != password.text
                            ? 'Las contraseñas no coinciden.'
                            : null,
                        secret: true,
                      ),
                    if (page == 'login')
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: busy ? null : () => navigate('reset'),
                          child: const Text('¿Olvidaste tu contraseña?'),
                        ),
                      ),
                    button(
                      page == 'register'
                          ? 'Crear cuenta'
                          : page == 'reset'
                          ? 'Enviar enlace'
                          : 'Iniciar sesión',
                      () {
                        if (!form.currentState!.validate()) {
                          return;
                        }
                        action(
                          () async {
                            if (page == 'register') {
                              await service.register(
                                name.text,
                                email.text,
                                password.text,
                              );
                            } else if (page == 'reset') {
                              await service.reset(email.text);
                            } else {
                              await service.login(email.text, password.text);
                            }
                          },
                          success: page == 'reset'
                              ? 'Si existe una cuenta con ese correo, recibirás un enlace de recuperación.'
                              : '',
                        );
                      },
                    ),
                    if (page == 'login')
                      TextButton(
                        onPressed: busy ? null : () => navigate('register'),
                        child: const Text('Crear una cuenta'),
                      ),
                    if (page != 'login')
                      TextButton(
                        onPressed: busy ? null : () => navigate('welcome'),
                        child: const Text('Volver al inicio'),
                      ),
                  ],
                  if (busy) const LinearProgressIndicator(),
                  if (message.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(
                        message,
                        semanticsLabel: message,
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}
