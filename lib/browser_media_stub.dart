import 'dart:typed_data';

import 'attachment_data.dart';

Future<ChosenAttachment?> pickAttachment(String kind) async =>
    throw UnsupportedError('Esta entrega es Web.');
Future<void> downloadAttachment(
  Uint8List bytes,
  String mime,
  String name,
) async => throw UnsupportedError('Disponible en Web.');
Future<void> playAttachment(Uint8List bytes, String mime) async =>
    throw UnsupportedError('Disponible en Web.');
void stopAttachmentPlayback() {}

class InlineAudio {
  InlineAudio(Uint8List bytes, String mime, void Function() onChange);
  bool get playing => false;
  double get position => 0;
  double? get duration => null;
  Future<void> play() async => throw UnsupportedError('Disponible en Web.');
  void pause() {}
  void dispose() {}
}

bool chatDocumentVisible() => true;
Stream<double?> chatViewportBottom() => const Stream<double?>.empty();

class AudioCapture {
  Future<void> start() async =>
      throw UnsupportedError('Micrófono disponible en Web.');
  Future<ChosenAttachment?> stop() async => null;
  void cancel() {}
}
