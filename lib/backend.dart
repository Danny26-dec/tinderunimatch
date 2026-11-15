import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

String resolveBackendBase(String configured, Uri page) {
  final localPage = ['localhost', '127.0.0.1', '::1'].contains(page.host);
  if (configured.trim().isEmpty) {
    if (localPage) return 'http://127.0.0.1:8787';
    throw const ApiException(
      'El servicio seguro todavía no está disponible en esta versión publicada. '
      'Inténtalo cuando se complete la conexión del servidor.',
    );
  }
  final url = Uri.tryParse(configured.trim());
  final host = url?.host.toLowerCase() ?? '';
  final privateHost =
      host == 'localhost' ||
      host == '::1' ||
      host.startsWith('127.') ||
      host.startsWith('10.') ||
      host.startsWith('192.168.') ||
      RegExp(r'^172\.(1[6-9]|2\d|3[01])\.').hasMatch(host);
  if (url == null ||
      host.isEmpty ||
      url.userInfo.isNotEmpty ||
      url.hasQuery ||
      url.hasFragment ||
      (!localPage && (url.scheme != 'https' || privateHost)) ||
      (localPage && !['http', 'https'].contains(url.scheme))) {
    throw const ApiException('La dirección del servicio seguro no es válida.');
  }
  return url.toString().replaceFirst(RegExp(r'/+$'), '');
}

class Backend {
  static Future<Uint8List> image(String path, Map<String, dynamic> body) async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null) {
      throw const ApiException('Inicia sesión para continuar.');
    }
    try {
      final response = await http
          .post(
            Uri.parse('$base$path'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 25));
      if (response.statusCode != 200) {
        String message =
            'No se pudo abrir la imagen privada. Actualiza e inténtalo nuevamente.';
        try {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          message = data['error'] as String? ?? message;
          if (data['requestId'] != null) {
            message += ' (Referencia: ${data['requestId']})';
          }
        } catch (_) {}
        throw ApiException(message);
      }
      return response.bodyBytes;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        'No se pudo abrir la imagen privada. Comprueba tu conexión.',
      );
    }
  }

  static Future<Map<String, dynamic>> upload(
    String path,
    Uint8List bytes,
    String requestId, {
    String? replaceId,
  }) async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null) {
      throw const ApiException('Inicia sesión para continuar.');
    }
    try {
      final response = await http
          .post(
            Uri.parse('$base$path'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/octet-stream',
              'X-Request-Id': requestId,
              'X-Replace-Id': ?replaceId,
            },
            body: bytes,
          )
          .timeout(const Duration(seconds: 110));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200) {
        throw ApiException(
          data['error'] as String? ?? 'La carga fue rechazada.',
        );
      }
      return data;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        'No se pudo completar la carga. Comprueba tu conexión y vuelve a intentarlo.',
      );
    }
  }

  static String get base =>
      resolveBackendBase(const String.fromEnvironment('MATCHU_API'), Uri.base);
  static Future<Map<String, dynamic>> call(
    String path, [
    Map<String, dynamic> data = const {},
  ]) async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null) {
      throw const ApiException('Inicia sesión para continuar.');
    }
    try {
      final response = await http
          .post(
            Uri.parse('$base$path'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(data),
          )
          .timeout(const Duration(seconds: 90));
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200) {
        throw ApiException(
          (body['error'] as String? ?? 'Operación rechazada.') +
              (body['requestId'] == null
                  ? ''
                  : ' (Referencia: ${body['requestId']})'),
        );
      }
      return body;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        'No se pudo conectar al servicio seguro. Espera un momento y vuelve a intentarlo.',
      );
    }
  }
}
