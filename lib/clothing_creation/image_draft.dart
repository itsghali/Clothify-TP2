import 'dart:typed_data';

class SelectedImage {
  const SelectedImage(this.bytes, this.mimeType);

  final Uint8List bytes;
  final String mimeType;
}

class UploadedImage {
  const UploadedImage(this.url, this.deleteToken);

  final Uri url;
  final String? deleteToken;
}

class ImageUploadFailure implements Exception {
  const ImageUploadFailure(this.message, {this.statusCode});

  final String message;
  final int? statusCode;
}

const clothingSizes = {
  'Pantalon': _numericSizes,
  'Short': _numericSizes,
  'Haut': _letterSizes,
  'Veste': _letterSizes,
  'Robe': _numericSizes,
  'Jupe': _numericSizes,
};

const _numericSizes = ['34', '36', '38', '40', '42', '44', '46', '48'];
const _letterSizes = ['XS', 'S', 'M', 'L', 'XL', 'XXL'];
