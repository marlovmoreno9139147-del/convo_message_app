import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../constants/cloudinary_config.dart';

class CloudinaryUploadResult {
  const CloudinaryUploadResult({
    required this.secureUrl,
    required this.publicId,
  });

  final String secureUrl;
  final String publicId;
}

class CloudinaryFailure implements Exception {
  const CloudinaryFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

class CloudinaryService {
  Future<CloudinaryUploadResult> uploadImage({
    required Uint8List bytes,
    required String uploadPreset,
    required String filename,
    String? folder,
  }) async {
    if (CloudinaryConfig.cloudName == 'YOUR_CLOUD_NAME' ||
        uploadPreset.startsWith('YOUR_')) {
      throw const CloudinaryFailure(
        'Cloudinary is not configured yet. Update CloudinaryConfig first.',
      );
    }

    final request = http.MultipartRequest(
      'POST',
      CloudinaryConfig.imageUploadUri,
    )..fields['upload_preset'] = uploadPreset;

    if (folder != null && folder.trim().isNotEmpty) {
      request.fields['folder'] = folder.trim();
    }

    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: filename),
    );

    try {
      final streamed = await request.send().timeout(
        const Duration(seconds: 30),
      );
      final response = await http.Response.fromStream(streamed);
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final errorObj = decoded['error'] as Map<String, dynamic>?;
        final message =
            (errorObj?['message'] as String?) ?? 'Image upload failed.';
        throw CloudinaryFailure(message);
      }

      final secureUrl = decoded['secure_url'] as String?;
      final publicId = decoded['public_id'] as String?;
      if (secureUrl == null || secureUrl.isEmpty || publicId == null) {
        throw const CloudinaryFailure('Unexpected response from Cloudinary.');
      }

      return CloudinaryUploadResult(secureUrl: secureUrl, publicId: publicId);
    } on CloudinaryFailure {
      rethrow;
    } on FormatException {
      throw const CloudinaryFailure('Could not read Cloudinary response.');
    } catch (_) {
      throw const CloudinaryFailure(
        'Network error while uploading image. Please try again.',
      );
    }
  }
}
