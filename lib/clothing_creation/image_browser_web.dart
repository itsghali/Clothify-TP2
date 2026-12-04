import 'dart:js_interop';

import 'image_draft.dart';

@JS('clothifyPickImage')
external JSPromise<_BrowserImage?> _pickImage();

@JS('clothifyClassifyImage')
external JSPromise<JSString> _classifyImage(JSUint8Array bytes, JSString mime);

extension type _BrowserImage(JSObject _) implements JSObject {
  external JSArrayBuffer get bytes;
  external JSString get mimeType;
}

Future<SelectedImage?> pickImage() async {
  final image = await _pickImage().toDart;
  if (image == null) return null;
  return SelectedImage(image.bytes.toDart.asUint8List(), image.mimeType.toDart);
}

Future<String> classifyImage(SelectedImage image) async =>
    (await _classifyImage(image.bytes.toJS, image.mimeType.toJS).toDart).toDart;
