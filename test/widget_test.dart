import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/auth_service.dart';

void main() {
  test('Rechaza correos inválidos', () {
    expect(validateEmail('hola'), isNotNull);
    expect(validateEmail('a@b.com'), isNull);
  });
  test('Registro exige una contraseña larga', () {
    expect(validatePassword('123456'), isNotNull);
    expect(validatePassword('UnaClaveLarga123!'), isNull);
  });
  test('Mensajes seguros de credenciales y duplicados', () {
    expect(authMessage('user-not-found'), authMessage('wrong-password'));
    expect(
      authMessage('email-already-in-use'),
      contains('ya tiene una cuenta'),
    );
  });
}
