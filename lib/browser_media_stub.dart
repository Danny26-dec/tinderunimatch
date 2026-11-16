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
bool chatDocumentVisible() => true;

class AudioCapture {
  Future<void> start() async =>
      throw UnsupportedError('Micrófono disponible en Web.');
  Future<ChosenAttachment?> stop() async => null;
  void cancel() {}
}
