import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'backend.dart';

Future<Map<String, double>> requestApproximateLocation() {
  final result = Completer<Map<String, double>>();
  web.window.navigator.geolocation.getCurrentPosition(
    ((web.GeolocationPosition position) {
      if (!result.isCompleted) {
        result.complete({
          'latitude': (position.coords.latitude * 20).round() / 20,
          'longitude': (position.coords.longitude * 20).round() / 20,
        });
      }
    }).toJS,
    ((web.GeolocationPositionError error) {
      if (!result.isCompleted) {
        result.completeError(
          const ApiException(
            'No se obtuvo permiso de ubicación. Puedes buscar por ciudad o sin distancia.',
          ),
        );
      }
    }).toJS,
    web.PositionOptions(
      enableHighAccuracy: false,
      timeout: 10000,
      maximumAge: 300000,
    ),
  );
  return result.future.timeout(
    const Duration(seconds: 12),
    onTimeout: () =>
        throw const ApiException('No se pudo obtener la ubicación aproximada.'),
  );
}
