import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/account_views.dart';

void main() {
  test('owner alone does not grant administrative view', () {
    expect(allowedViews({'owner': true}, true), {'estudiante'});
  });

  test('the valid Administrator keeps both approved views', () {
    expect(allowedViews({'role': 'administrador', 'owner': true}, true), {
      'estudiante',
      'administrador',
    });
    expect(allowedViews({'role': 'administrador'}, true), {
      'estudiante',
      'administrador',
    });
  });

  test('SEGURIDAD NEGATIVA: legacy and unknown claims get no admin view', () {
    expect(
      allowedViews({'role': 'superadministrador', 'owner': true}, true),
      {'estudiante'},
    );
    expect(allowedViews({'role': 'ADMINISTRADOR'}, true), {'estudiante'});
    expect(allowedViews({'role': 'moderador'}, true), {'estudiante'});
  });

  test('unverified email does not enable privileged views', () {
    expect(allowedViews({'role': 'administrador'}, false), {'estudiante'});
  });
}
