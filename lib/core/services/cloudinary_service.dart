import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../constants/cloudinary_config.dart';

class CloudinaryUploadResult {
  const CloudinaryUploadResult({
    required this.secureUrl,
    required this.publicId,
    this.resourceType = 'image',
    this.sizeBytes,
    this.width,
    this.height,
    this.durationMs,
    this.format,
  });

  final String secureUrl;
  final String publicId;
  final String resourceType;
  final int? sizeBytes;
  final int? width;
  final int? height;
  final int? durationMs;
  final String? format;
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
  }) {
    return _upload(
      resourceType: 'image',
      bytes: bytes,
      uploadPreset: uploadPreset,
      filename: filename,
      folder: folder,
      timeout: const Duration(seconds: 30),
      errorLabel: 'Image',
    );
  }

  /// Cloudinary stores audio files (`.m4a`, `.aac`, `.mp3`, `.ogg`) under the
  /// `video` resource type.
  Future<CloudinaryUploadResult> uploadAudio({
    required Uint8List bytes,
    required String uploadPreset,
    required String filename,
    String? folder,
  }) {
    return _upload(
      resourceType: 'video',
      bytes: bytes,
      uploadPreset: uploadPreset,
      filename: filename,
      folder: folder,
      timeout: const Duration(seconds: 60),
      errorLabel: 'Voice message',
    );
  }

  /// Uploads documents and arbitrary files (`.pdf`, `.docx`, `.zip`, `.txt`)
  /// preserving their original bytes.
  Future<CloudinaryUploadResult> uploadRawFile({
    required Uint8List bytes,
    required String uploadPreset,
    required String filename,
    String? folder,
  }) {
    return _upload(
      resourceType: 'raw',
      bytes: bytes,
      uploadPreset: uploadPreset,
      filename: filename,
      folder: folder,
      timeout: const Duration(seconds: 60),
      errorLabel: 'File',
    );
  }

  Uri _uploadUri(String resourceType) {
    if (resourceType == 'image') {
      return CloudinaryConfig.imageUploadUri;
    }
    return Uri.parse(
      'https://api.cloudinary.com/v1_1/${CloudinaryConfig.cloudName}/$resourceType/upload',
    );
  }

  Future<CloudinaryUploadResult> _upload({
    required String resourceType,
    required Uint8List bytes,
    required String uploadPreset,
    required String filename,
    required Duration timeout,
    required String errorLabel,
    String? folder,
  }) async {
    if (CloudinaryConfig.cloudName == 'YOUR_CLOUD_NAME' ||
        uploadPreset.startsWith('YOUR_')) {
      throw const CloudinaryFailure(
        'Cloudinary is not configured yet. Update CloudinaryConfig first.',
      );
    }
    if (bytes.isEmpty) {
      throw CloudinaryFailure('$errorLabel is empty.');
    }

    final request = http.MultipartRequest('POST', _uploadUri(resourceType))
      ..fields['upload_preset'] = uploadPreset;

    if (folder != null && folder.trim().isNotEmpty) {
      request.fields['folder'] = folder.trim();
    }

    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: filename),
    );

    try {
      final streamed = await request.send().timeout(timeout);
      final response = await http.Response.fromStream(streamed);
      final decoded = response.body.isNotEmpty
          ? jsonDecode(response.body)
          : null;

      if (decoded is! Map<String, dynamic>) {
        throw const CloudinaryFailure('Could not read Cloudinary response.');
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final errorObj = decoded['error'] as Map<String, dynamic>?;
        final message =
            (errorObj?['message'] as String?) ?? '$errorLabel upload failed.';
        throw CloudinaryFailure(message);
      }

      final secureUrl = decoded['secure_url'] as String?;
      final publicId = decoded['public_id'] as String?;
      if (secureUrl == null || secureUrl.isEmpty || publicId == null) {
        throw const CloudinaryFailure('Unexpected response from Cloudinary.');
      }

      final rawDuration = decoded['duration'];
      final durationMs = rawDuration is num
          ? (rawDuration * 1000).round()
          : null;

      return CloudinaryUploadResult(
        secureUrl: secureUrl,
        publicId: publicId,
        resourceType: (decoded['resource_type'] as String?) ?? resourceType,
        sizeBytes: (decoded['bytes'] as num?)?.toInt(),
        width: (decoded['width'] as num?)?.toInt(),
        height: (decoded['height'] as num?)?.toInt(),
        durationMs: durationMs,
        format: decoded['format'] as String?,
      );
    } on CloudinaryFailure {
      rethrow;
    } on TimeoutException {
      throw CloudinaryFailure(
        '$errorLabel upload timed out. Please try again.',
      );
    } on FormatException {
      throw const CloudinaryFailure('Could not read Cloudinary response.');
    } catch (_) {
      throw CloudinaryFailure(
        'Network error while uploading ${errorLabel.toLowerCase()}. Please try again.',
      );
    }
  }
}
