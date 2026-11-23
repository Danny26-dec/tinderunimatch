import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/browser_media_stub.dart'
    if (dart.library.js_interop) 'package:tinderunimatch/browser_media_web.dart';

void main() {
  test('El reproductor Web avanza, pausa y reanuda el mismo audio', () async {
    final bytes = Uint8List(44 + 80000);
    final header = ByteData.sublistView(bytes);
    bytes.setRange(0, 4, 'RIFF'.codeUnits);
    header.setUint32(4, bytes.length - 8, Endian.little);
    bytes.setRange(8, 16, 'WAVEfmt '.codeUnits);
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, 1, Endian.little);
    header.setUint32(24, 8000, Endian.little);
    header.setUint32(28, 16000, Endian.little);
    header.setUint16(32, 2, Endian.little);
    header.setUint16(34, 16, Endian.little);
    bytes.setRange(36, 40, 'data'.codeUnits);
    header.setUint32(40, bytes.length - 44, Endian.little);
    final audio = InlineAudio(bytes, 'audio/wav', () {});
    addTearDown(audio.dispose);
    await audio.play();
    expect(audio.playing, isTrue);
    expect(audio.duration, closeTo(5, .01));
    await Future<void>.delayed(const Duration(milliseconds: 400));
    audio.pause();
    final pausedAt = audio.position;
    expect(audio.playing, isFalse);
    expect(pausedAt, greaterThan(0));
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(audio.position, closeTo(pausedAt, .05));
    await audio.play();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(audio.position, greaterThan(pausedAt));
  }, skip: !kIsWeb);
}
