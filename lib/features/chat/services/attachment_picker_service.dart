import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';

import 'chat_service.dart';

enum PickedAttachmentKind { image, file }

class PickedAttachment {
  const PickedAttachment({
    required this.kind,
    required this.bytes,
    required this.fileName,
    required this.extension,
    required this.mimeType,
    this.width,
    this.height,
  });

  final PickedAttachmentKind kind;
  final Uint8List bytes;
  final String fileName;
  final String extension;
  final String mimeType;
  final int? width;
  final int? height;

  int get sizeBytes => bytes.length;

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class AttachmentPickerService {
  AttachmentPickerService({ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  static const List<String> allowedFileExtensions = <String>[
    'pdf',
    'doc',
    'docx',
    'xls',
    'xlsx',
    'ppt',
    'pptx',
    'txt',
    'csv',
    'zip',
    'rar',
  ];

  /// Picks an image from [ImageSource.gallery] or [ImageSource.camera].
  /// Returns `null` if the user cancels.
  Future<PickedAttachment?> pickImage(ImageSource source) async {
    final picked = await _imagePicker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    if (picked == null) return null;

    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty) {
      throw const ChatFailure('Selected image is empty.');
    }
    if (bytes.length > ChatService.maxImageAttachmentBytes) {
      throw const ChatFailure('Images must be 10 MB or smaller.');
    }

    final ext = _extractExtension(picked.name, fallback: 'jpg');
    final dims = await _readImageDimensions(bytes);

    return PickedAttachment(
      kind: PickedAttachmentKind.image,
      bytes: bytes,
      fileName: picked.name.trim().isNotEmpty
          ? picked.name.trim()
          : 'image_${DateTime.now().millisecondsSinceEpoch}.$ext',
      extension: ext,
      mimeType: _mimeForExtension(ext),
      width: dims?.width,
      height: dims?.height,
    );
  }

  /// Picks a document/file using the OS picker. Returns `null` if canceled.
  Future<PickedAttachment?> pickFile() async {
    final dynamic result = await FilePickerPlatform.instance.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedFileExtensions,
    );
    if (result == null) return null;

    final file = result.single;
    Uint8List? bytes = (file as dynamic).bytes as Uint8List?;
    if (bytes == null && !kIsWeb && file.path != null) {
      bytes = await File(file.path!).readAsBytes();
    }
    if (bytes == null || bytes.isEmpty) {
      throw const ChatFailure('Could not read the selected file.');
    }
    if (bytes.length > ChatService.maxFileAttachmentBytes) {
      throw const ChatFailure('Files must be 10 MB or smaller.');
    }

    final ext = _extractExtension(
      file.name,
      fallback: (file.extension ?? '').toLowerCase(),
    );
    if (ext.isNotEmpty && !allowedFileExtensions.contains(ext)) {
      throw ChatFailure('.$ext files are not supported.');
    }

    return PickedAttachment(
      kind: PickedAttachmentKind.file,
      bytes: bytes,
      fileName: file.name.trim(),
      extension: ext,
      mimeType: _mimeForExtension(ext),
    );
  }

  Future<({int width, int height})?> _readImageDimensions(
    Uint8List bytes,
  ) async {
    ui.Codec? codec;
    try {
      codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final result = (width: frame.image.width, height: frame.image.height);
      frame.image.dispose();
      return result;
    } catch (_) {
      return null;
    } finally {
      codec?.dispose();
    }
  }

  String _extractExtension(String name, {String fallback = ''}) {
    final dot = name.lastIndexOf('.');
    if (dot == -1 || dot == name.length - 1) return fallback;
    return name.substring(dot + 1).toLowerCase();
  }

  String _mimeForExtension(String ext) {
    return switch (ext) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      'heic' => 'image/heic',
      'pdf' => 'application/pdf',
      'doc' => 'application/msword',
      'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xls' => 'application/vnd.ms-excel',
      'xlsx' =>
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'ppt' => 'application/vnd.ms-powerpoint',
      'pptx' => 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'txt' => 'text/plain',
      'csv' => 'text/csv',
      'zip' => 'application/zip',
      'rar' => 'application/vnd.rar',
      _ => 'application/octet-stream',
    };
  }
}
