import 'dart:typed_data';

class PickedImage {
  final Uint8List bytes;
  final String mimeType;
  final String name;
  PickedImage({required this.bytes, required this.mimeType, required this.name});
}
