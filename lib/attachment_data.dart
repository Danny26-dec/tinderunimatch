import 'dart:typed_data';

class ChosenAttachment {
  const ChosenAttachment(this.bytes, this.name, this.mime);
  final Uint8List bytes;
  final String name, mime;
}
