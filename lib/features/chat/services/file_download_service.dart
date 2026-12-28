import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/message_attachment.dart';
import 'chat_service.dart';

class FileDownloadService {
  FileDownloadService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<void> openAttachment(MessageAttachment attachment) async {
    final url = attachment.url.trim();
    if (url.isEmpty) {
      throw const ChatFailure('File URL is unavailable.');
    }

    if (kIsWeb) {
      final uri = Uri.tryParse(url);
      if (uri == null ||
          !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw const ChatFailure('Could not open this file.');
      }
      return;
    }

    final file = await _resolveLocalFile(attachment);
    if (!await file.exists()) {
      final response = await _client
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 60));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw const ChatFailure('Could not download file. Please try again.');
      }
      await file.writeAsBytes(response.bodyBytes, flush: true);
    }

    final result = await OpenFilex.open(file.path);
    if (result.type != ResultType.done) {
      throw ChatFailure(
        result.message.trim().isNotEmpty
            ? result.message
            : 'No app found to open this file.',
      );
    }
  }

  Future<File> _resolveLocalFile(MessageAttachment attachment) async {
    final cacheDir = await getTemporaryDirectory();
    final folder = Directory('${cacheDir.path}/convo_files');
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }

    final safeId = attachment.publicId.replaceAll(
      RegExp(r'[^a-zA-Z0-9._-]'),
      '_',
    );
    final safeName = attachment.fileName.replaceAll(
      RegExp(r'[^a-zA-Z0-9._-]'),
      '_',
    );
    final filename = safeId.isNotEmpty
        ? '${safeId}_$safeName'
        : (safeName.isNotEmpty ? safeName : 'file_${attachment.url.hashCode}');

    return File('${folder.path}/$filename');
  }

  void dispose() => _client.close();
}
