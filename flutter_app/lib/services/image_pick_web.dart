import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';
import 'picked_image.dart';

Future<PickedImage?> pickImageBytes() async {
  final input = html.FileUploadInputElement()..accept = 'image/*';
  input.click();
  await input.onChange.first;
  final files = input.files;
  if (files == null || files.isEmpty) return null;
  final file = files.first;
  final reader = html.FileReader();
  final completer = Completer<PickedImage?>();
  reader.onLoad.listen((_) {
    final result = reader.result;
    if (result is ByteBuffer) {
      completer.complete(PickedImage(bytes: result.asUint8List(), mimeType: file.type.isEmpty ? 'image/jpeg' : file.type, name: file.name));
    } else if (result is Uint8List) {
      completer.complete(PickedImage(bytes: result, mimeType: file.type.isEmpty ? 'image/jpeg' : file.type, name: file.name));
    } else {
      completer.complete(null);
    }
  });
  reader.onError.listen((_) => completer.complete(null));
  reader.readAsArrayBuffer(file);
  return completer.future;
}
