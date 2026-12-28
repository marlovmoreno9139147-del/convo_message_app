import 'package:flutter/material.dart';

import '../../../../../core/theme/app_text_styles.dart';

class FileTypeBadge extends StatelessWidget {
  const FileTypeBadge({
    super.key,
    required this.extension,
    this.onDarkSurface = false,
    this.size = 42,
  });

  final String extension;
  final bool onDarkSurface;
  final double size;

  @override
  Widget build(BuildContext context) {
    final clean = extension.trim().toLowerCase();
    final (Color accent, IconData icon, String label) = switch (clean) {
      'pdf' => (const Color(0xFFEF4444), Icons.picture_as_pdf_rounded, 'PDF'),
      'doc' || 'docx' => (
        const Color(0xFF3B82F6),
        Icons.description_rounded,
        clean.toUpperCase(),
      ),
      'xls' || 'xlsx' || 'csv' => (
        const Color(0xFF10B981),
        Icons.table_chart_rounded,
        clean.toUpperCase(),
      ),
      'ppt' || 'pptx' => (
        const Color(0xFFF59E0B),
        Icons.slideshow_rounded,
        clean.toUpperCase(),
      ),
      'zip' || 'rar' => (
        const Color(0xFF8B5CF6),
        Icons.folder_zip_rounded,
        clean.toUpperCase(),
      ),
      'txt' => (const Color(0xFF64748B), Icons.article_rounded, 'TXT'),
      _ => (const Color(0xFF64748B), Icons.insert_drive_file_rounded, 'FILE'),
    };

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: onDarkSurface
            ? Colors.white.withValues(alpha: 0.18)
            : accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: onDarkSurface ? Colors.white : accent),
          const SizedBox(height: 1),
          Text(
            label.length > 4 ? label.substring(0, 4) : label,
            style: AppTextStyles.chipLabel.copyWith(
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              color: onDarkSurface ? Colors.white : accent,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}
