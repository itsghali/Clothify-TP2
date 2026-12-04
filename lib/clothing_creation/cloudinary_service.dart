import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'image_draft.dart';

class CloudinaryService {
  const CloudinaryService(this.cloud, this.preset);

  final String cloud;
  final String preset;

  static const _timeout = Duration(seconds: 30);
  static const _extensions = {
    'image/jpeg': 'jpg',
    'image/png': 'png',
    'image/webp': 'webp',
  };

  bool get isConfigured =>
      RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(cloud) &&
      cloud != 'your-cloud-name' &&
      preset.trim().isNotEmpty &&
      preset.trim() != 'your-unsigned-upload-preset';

  Future<UploadedImage> upload(SelectedImage image) async {
    if (!isConfigured) {
      throw const ImageUploadFailure(
        'Renseignez le cloud Cloudinary et son preset Unsigned.',
      );
    }
    final extension = _extensions[image.mimeType];
    if (extension == null ||
        image.bytes.isEmpty ||
        image.bytes.length > 5 * 1024 * 1024) {
      throw const ImageUploadFailure(
        'Choisissez une image JPG, PNG ou WebP de 5 Mo maximum.',
      );
    }

    final client = http.Client();
    try {
      final request =
          http.MultipartRequest(
              'POST',
              Uri.https('api.cloudinary.com', '/v1_1/$cloud/image/upload'),
            )
            ..fields['upload_preset'] = preset
            ..files.add(
              http.MultipartFile.fromBytes(
                'file',
                image.bytes,
                filename: 'garment.$extension',
                contentType: MediaType.parse(image.mimeType),
              ),
            );
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(_timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw cloudinaryUploadFailure(response.statusCode, response.body);
      }
      final data = jsonDecode(response.body);
      final secureUrl = data is Map<String, dynamic>
          ? data['secure_url']
          : null;
      final url = secureUrl is String ? Uri.tryParse(secureUrl) : null;
      final expectedPath = '/$cloud/image/upload/';
      if (url == null ||
          url.scheme != 'https' ||
          url.authority != 'res.cloudinary.com' ||
          !url.path.startsWith(expectedPath) ||
          url.path.length == expectedPath.length) {
        throw const ImageUploadFailure(
          'Cloudinary a renvoyé une adresse d’image inattendue.',
        );
      }
      final token = (data as Map<String, dynamic>)['delete_token'];
      return UploadedImage(url, token is String ? token : null);
    } on TimeoutException {
      throw const ImageUploadFailure(
        'L’envoi a dépassé le délai. Vérifiez la connexion puis réessayez.',
      );
    } on http.ClientException {
      throw const ImageUploadFailure(
        'Connexion à Cloudinary impossible. Vérifiez la connexion puis réessayez.',
      );
    } on FormatException {
      throw const ImageUploadFailure(
        'Cloudinary a renvoyé une réponse illisible.',
      );
    } finally {
      client.close();
    }
  }

  Future<void> discard(UploadedImage image) async {
    final token = image.deleteToken;
    if (token == null || token.isEmpty) return;
    final client = http.Client();
    try {
      final response = await client
          .post(
            Uri.https('api.cloudinary.com', '/v1_1/$cloud/delete_by_token'),
            body: {'token': token},
          )
          .timeout(_timeout);
      if (response.statusCode != 200) {
        throw StateError('Cloudinary cleanup failed');
      }
    } finally {
      client.close();
    }
  }
}

ImageUploadFailure cloudinaryUploadFailure(int status, String body) {
  var detail = '';
  try {
    final data = jsonDecode(body);
    final error = data is Map<String, dynamic> ? data['error'] : null;
    final message = error is Map<String, dynamic> ? error['message'] : null;
    if (message is String) detail = message.toLowerCase();
  } on FormatException {
    // Cloudinary or an intermediary may return a non-JSON error response.
  }
  // Classify the provider's diagnostic without exposing its raw contents.
  final message = switch (detail) {
    _ when detail.contains('upload preset') || detail.contains('unsigned') =>
      'Cloudinary a refusé le preset. Vérifiez son nom et le mode Unsigned.',
    _ when detail.contains('cloud_name') || detail.contains('cloud name') => 'Cloudinary a refusé le cloud configuré. Vérifiez son nom et son activation.',
    _
        when status == 413 ||
            detail.contains('file size') ||
            detail.contains('too large') =>
      'Cloudinary a refusé la taille du fichier. Essayez une image plus légère.',
    _ when detail.contains('format') || detail.contains('invalid image file') => 'Cloudinary a refusé le format. Vérifiez les formats autorisés par le preset.',
    _ when status == 420 || status == 429 =>
      'Limite d’envoi Cloudinary atteinte. Réessayez dans quelques instants.',
    _ when status == 401 || status == 403 => 'Cloudinary refuse l’autorisation. Vérifiez le cloud et son preset Unsigned.',
    _ => 'Cloudinary a refusé l’envoi (HTTP $status).',
  };
  return ImageUploadFailure(message, statusCode: status);
}
