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
import 'admin_settings_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const useFirebaseEmulators = bool.fromEnvironment(
    'MATCHU_FIREBASE_EMULATORS',
  );
  final configuredOptions = DefaultFirebaseOptions.currentPlatform;
  final options = useFirebaseEmulators
      ? FirebaseOptions(
          apiKey: configuredOptions.apiKey,
          appId: configuredOptions.appId,
          messagingSenderId: configuredOptions.messagingSenderId,
          projectId: 'demo-matchu',
          authDomain: 'localhost',
        )
      : configuredOptions;
  if (options.projectId !=
      (useFirebaseEmulators ? 'demo-matchu' : 'base-af85d')) {
    throw StateError('Proyecto no autorizado');
  }
  await Firebase.initializeApp(options: options);
  if (useFirebaseEmulators) {
    await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
    FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8080);
  }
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
  String activeAccountView = 'estudiante';
  bool canManageAdministrators = false;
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

  void setAccountView(String view, bool canManage) {
    if (activeAccountView == view && canManageAdministrators == canManage)
      return;
    setState(() {
      activeAccountView = view;
      canManageAdministrators = canManage;
    });
  }

  void closeSession() => action(() async {
    await service.logout();
    password.clear();
    confirm.clear();
    name.clear();
    email.clear();
    activeAccountView = 'estudiante';
    canManageAdministrators = false;
    navigate('welcome');
  });

  Widget field(
    TextEditingController controller,
    String label,
    String? Function(String?) validator, {
    bool secret = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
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
        prefixIcon: Icon(
          controller == email
              ? Icons.alternate_email
              : secret
              ? Icons.lock_outline
              : Icons.person_outline,
        ),
        suffixIcon: secret
            ? IconButton(
                onPressed: () => setState(() => hidden = !hidden),
                icon: Icon(
                  passwordVisibilityIcon(hidden),
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              )
            : null,
      ),
    ),
  );
  Widget button(String text, VoidCallback callback) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: GradientAction(
      text: text,
      icon: text == 'Iniciar sesión' ? Icons.login_rounded : null,
      onPressed: busy ? null : callback,
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      toolbarHeight: 76,
      title: FirebaseAuth.instance.currentUser?.emailVerified == true
          ? const MatchBrand(compact: true)
          : MediaQuery.sizeOf(context).width >= 820
          ? const MatchWordmark(size: 27)
          : null,
      actions: [
        if (FirebaseAuth.instance.currentUser?.emailVerified == true)
          NotificationBell(
            key: ValueKey(FirebaseAuth.instance.currentUser!.uid),
            uid: FirebaseAuth.instance.currentUser!.uid,
          ),
        PopupMenuButton<String>(
          tooltip: 'Ajustes',
          position: PopupMenuPosition.under,
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width < 320 ? 232 : 278,
          ),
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
            if (v == 'notifications' &&
                notificationPreferencesAvailable(activeAccountView)) {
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
            if (v == 'administrators' &&
                activeAccountView == 'administrador' &&
                canManageAdministrators) {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('Administradores')),
                    body: SafeArea(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: AdminSettingsPage(
                          fullAdministration: true,
                          request: Backend.call,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }
            if (v == 'legal') {
              Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const LegalPage()),
              );
            }
            if (v == 'logout') closeSession();
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: 'theme', child: const ThemeMenuLabel()),
            if (FirebaseAuth.instance.currentUser != null)
              const PopupMenuItem(
                value: 'password',
                child: SettingsMenuLabel(
                  'Cambiar contraseña',
                  Icons.lock_outline,
                ),
              ),
            if (activeAccountView == 'administrador' && canManageAdministrators)
              const PopupMenuItem(
                value: 'administrators',
                child: SettingsMenuLabel(
                  'Agregar administrador',
                  Icons.admin_panel_settings_outlined,
                ),
              ),
            if (FirebaseAuth.instance.currentUser?.emailVerified == true) ...[
              const PopupMenuItem(
                value: 'blocked',
                child: SettingsMenuLabel(
                  'Cuentas bloqueadas',
                  Icons.block_outlined,
                ),
              ),
              if (notificationPreferencesAvailable(activeAccountView))
                const PopupMenuItem(
                  value: 'notifications',
                  child: SettingsMenuLabel(
                    'Preferencias de notificaciones',
                    Icons.notifications_outlined,
                  ),
                ),
            ],
            const PopupMenuItem(
              value: 'legal',
              child: SettingsMenuLabel(
                'Privacidad y condiciones',
                Icons.policy_outlined,
              ),
            ),
            if (FirebaseAuth.instance.currentUser != null)
              const PopupMenuItem(
                value: 'deleteAccount',
                child: SettingsMenuLabel(
                  'Eliminar mi cuenta',
                  Icons.person_remove_outlined,
                ),
              ),
            if (FirebaseAuth.instance.currentUser != null) ...[
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'logout',
                height: 56,
                child: SessionExitMenuLabel(),
              ),
            ],
          ],
        ),
      ],
    ),
    body: MatchPageBackground(
      child: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.userChanges(),
        builder: (context, snapshot) {
          final user = snapshot.data;
          final signed = user != null;
          if (signed && user.emailVerified) {
            return AccountViews(
              key: ValueKey(user.uid),
              user: user,
              onViewChanged: setAccountView,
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
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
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
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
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
                    OutlinedButton.icon(
                      onPressed: busy ? null : closeSession,
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: const Text('Cerrar sesión'),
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
                          style: TextButton.styleFrom(
                            foregroundColor: Theme.of(context)
                                .colorScheme
                                .error,
                          ),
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
                    if (page == 'login') ...[
                      const Divider(height: 19),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.error,
                        ),
                        onPressed: busy ? null : () => navigate('register'),
                        child: const Text('Crear una cuenta'),
                      ),
                    ],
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

bool notificationPreferencesAvailable(String view) => view == 'estudiante';
