import 'package:flutter/material.dart';

import '../../../core/theme/convo_palette.dart';

@immutable
class ChatThemeOption {
  const ChatThemeOption({
    required this.id,
    required this.label,
    required this.accent,
    required this.bubbleEnd,
    required this.darkForegroundTint,
  });

  static const String defaultId = 'default';

  final String id;
  final String label;
  final Color accent;
  final Color bubbleEnd;

  /// Lighter tint used for accent text/icons on dark card surfaces.
  final Color darkForegroundTint;

  bool get isDefault => id == defaultId;

  static const ChatThemeOption defaultTheme = ChatThemeOption(
    id: defaultId,
    label: 'Convo Blue',
    accent: Color(0xFF3B82F6),
    bubbleEnd: Color(0xFF2563EB),
    darkForegroundTint: Color(0xFF60A5FA),
  );

  static const List<ChatThemeOption> presets = [
    defaultTheme,
    ChatThemeOption(
      id: 'indigo',
      label: 'Indigo',
      accent: Color(0xFF4F46E5),
      bubbleEnd: Color(0xFF4338CA),
      darkForegroundTint: Color(0xFF818CF8),
    ),
    ChatThemeOption(
      id: 'violet',
      label: 'Violet',
      accent: Color(0xFF7C3AED),
      bubbleEnd: Color(0xFF6D28D9),
      darkForegroundTint: Color(0xFFA78BFA),
    ),
    ChatThemeOption(
      id: 'ocean',
      label: 'Ocean',
      accent: Color(0xFF0369A1),
      bubbleEnd: Color(0xFF0E7490),
      darkForegroundTint: Color(0xFF38BDF8),
    ),
    ChatThemeOption(
      id: 'emerald',
      label: 'Emerald',
      accent: Color(0xFF047857),
      bubbleEnd: Color(0xFF0F766E),
      darkForegroundTint: Color(0xFF34D399),
    ),
    ChatThemeOption(
      id: 'berry',
      label: 'Berry',
      accent: Color(0xFFBE185D),
      bubbleEnd: Color(0xFF9D174D),
      darkForegroundTint: Color(0xFFF472B6),
    ),
    ChatThemeOption(
      id: 'sunset',
      label: 'Sunset',
      accent: Color(0xFFC2410C),
      bubbleEnd: Color(0xFFB91C1C),
      darkForegroundTint: Color(0xFFFB923C),
    ),
    ChatThemeOption(
      id: 'slate',
      label: 'Slate',
      accent: Color(0xFF475569),
      bubbleEnd: Color(0xFF334155),
      darkForegroundTint: Color(0xFFCBD5E1),
    ),
  ];

  static ChatThemeOption fromId(String? id) {
    if (id == null || id.trim().isEmpty) return defaultTheme;
    for (final preset in presets) {
      if (preset.id == id) return preset;
    }
    return defaultTheme;
  }

  /// Solid accent used for outgoing send buttons, chips, and fills.
  Color resolveAccent(ConvoPalette palette) =>
      isDefault ? palette.primary : accent;

  /// Accessible foreground tint for text and icons over card/background fills.
  Color resolveForeground(BuildContext context) {
    final palette = context.palette;
    if (isDefault) return palette.primary;
    return context.isDarkMode ? darkForegroundTint : accent;
  }

  /// `null` for the default theme so Convo's solid `palette.primary` bubble stays intact.
  Gradient? resolveBubbleGradient(ConvoPalette palette) {
    if (isDefault) return null;
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [accent, bubbleEnd],
    );
  }

  LinearGradient resolveSwatchGradient(ConvoPalette palette) {
    if (isDefault) {
      return LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [palette.primary, palette.primary],
      );
    }
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [accent, bubbleEnd],
    );
  }
}
