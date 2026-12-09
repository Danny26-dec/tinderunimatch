import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/admin_panel.dart';
import 'package:tinderunimatch/main.dart' show notificationPreferencesAvailable;

void main() {
  test('notification preferences belong only to the Usuario view', () {
    expect(notificationPreferencesAvailable('estudiante'), isTrue);
    expect(notificationPreferencesAvailable('administrador'), isFalse);
    expect(notificationPreferencesAvailable('unknown'), isFalse);
  });

  test('Administrador settings navigation requires effective full access', () {
    expect(adminModules, isNot(contains('Configuración')));
    expect(adminModuleAllowed(7, fullAdministration: true), isFalse);
    expect(adminModuleAllowed(7, fullAdministration: false), isFalse);
  });
}
