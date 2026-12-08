import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/backend.dart';

void main() {
  final published = Uri.parse('https://base-af85d.web.app');
  test('la web pública nunca usa el backend local por defecto', () {
    expect(
      resolveBackendBase('', published),
      'https://tinderunimatch.onrender.com',
    );
    for (final value in [
      'http://127.0.0.1:8787',
      'https://localhost:8787',
      'https://192.168.1.5',
      'https://172.16.0.1',
      'http://api.example.com',
      'https://user:secret@api.example.com',
      'https://api.example.com?token=private',
    ]) {
      expect(
        () => resolveBackendBase(value, published),
        throwsA(isA<ApiException>()),
      );
    }
  });
  test('HTTPS explícito y desarrollo local se mantienen separados', () {
    expect(
      resolveBackendBase('https://api.example.com/', published),
      'https://api.example.com',
    );
    expect(
      resolveBackendBase('', Uri.parse('http://localhost:5858')),
      'http://127.0.0.1:8787',
    );
    expect(
      resolveBackendBase(
        'http://127.0.0.1:8787',
        Uri.parse('http://localhost:5858'),
      ),
      'http://127.0.0.1:8787',
    );
    expect(
      resolveBackendBase(
        'http://127.0.0.1:8788',
        Uri.parse('http://localhost:64091'),
      ),
      'http://127.0.0.1:8788',
    );
    expect(
      resolveBackendBase('/api', Uri.parse('http://127.0.0.1:64101')),
      'http://127.0.0.1:64101/api',
    );
    expect(
      resolveBackendBase('/api', Uri.parse('http://localhost:64101')),
      'http://localhost:64101/api',
    );
    expect(
      () => resolveBackendBase('/api', published),
      throwsA(isA<ApiException>()),
    );
  });
  test('los errores técnicos se sustituyen por mensajes breves', () {
    expect(
      userMessage(const ApiException('Firebase Firestore HTTP 503 requestId: x')),
      'No se pudo completar. Inténtalo de nuevo.',
    );
    expect(
      userMessage(const ApiException('No se pudo guardar. Inténtalo de nuevo.')),
      'No se pudo guardar. Inténtalo de nuevo.',
    );
  });
}
