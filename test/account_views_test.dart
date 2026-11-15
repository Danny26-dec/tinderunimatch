import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/account_views.dart';

void main() {
  test('Estudiantes no obtienen vistas administrativas por owner aislado', () {
    expect(allowedViews({'owner': true}, true), {'estudiante'});
  });
  test(
    'Propietario superadministrador conserva modo estudiante y administración',
    () {
      expect(
        allowedViews({'role': 'superadministrador', 'owner': true}, true),
        {'estudiante', 'administrador', 'superadministrador'},
      );
    },
  );
  test('Administrador no obtiene superadministración', () {
    expect(allowedViews({'role': 'administrador'}, true), {
      'estudiante',
      'administrador',
    });
  });
  test('Correo sin verificar no habilita vistas privilegiadas', () {
    expect(allowedViews({'role': 'superadministrador'}, false), {'estudiante'});
  });
}
