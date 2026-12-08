import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;
  @override
  String toString() => userMessage(this);
}

String userMessage(Object error, {String fallback = 'No se pudo completar. Inténtalo de nuevo.'}) {
  if (error is! ApiException) return fallback;
  final message = error.message.trim();
  if (message.isEmpty ||
      RegExp(
        r'firebase|firestore|cloudinary|\bapi\b|backend|http|status|c[oó]digo|colecci[oó]n|\bdocumentos?\b|permission[-_ ]denied|invalid[-_ ]argument|stack|exception|\b\d{3}\b|requestid',
        caseSensitive: false,
      ).hasMatch(message)) {
    return fallback;
  }
  return message;
}

String resolveBackendBase(String configured, Uri page) {
  final localPage = ['localhost', '127.0.0.1', '::1'].contains(page.host);
  if (configured.trim().isEmpty) {
    if (localPage) return 'http://127.0.0.1:8787';
    return 'https://tinderunimatch.onrender.com';
  }
  final url = Uri.tryParse(configured.trim());
  if (url != null &&
      configured.trim().startsWith('/') &&
      !configured.trim().startsWith('//')) {
    if (!localPage ||
        !url.path.startsWith('/api') ||
        url.hasQuery ||
        url.hasFragment) {
      throw const ApiException(
        'La dirección del servicio seguro no es válida.',
      );
    }
    return Uri(
      scheme: page.scheme,
      host: page.host,
      port: page.hasPort ? page.port : null,
      path: url.path,
    ).toString().replaceFirst(RegExp(r'/+$'), '');
  }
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
          final supplied = data['error'];
          if (supplied is String) {
            message = userMessage(ApiException(supplied), fallback: message);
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
        final supplied = data['error'];
        throw ApiException(
          supplied is String
              ? userMessage(
                  ApiException(supplied),
                  fallback: 'No se pudo guardar la foto. Inténtalo de nuevo.',
                )
              : 'No se pudo guardar la foto. Inténtalo de nuevo.',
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
        final supplied = body['error'];
        throw ApiException(
          supplied is String
              ? userMessage(
                  ApiException(supplied),
                  fallback: 'No se pudo completar. Inténtalo de nuevo.',
                )
              : 'No se pudo completar. Inténtalo de nuevo.',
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
