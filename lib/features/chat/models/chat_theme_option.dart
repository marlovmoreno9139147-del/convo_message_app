import 'package:flutter/material.dart';

import '../../../core/theme/convo_palette.dart';

/// Subtle, non-distracting motion effects that can be applied to outgoing chat
/// bubbles.
enum ChatBubbleEffect {
  none,
  aurora,
  shimmer,
  pulse,
  starlight;

  bool get isAnimated => this != ChatBubbleEffect.none;
}

@immutable
class ChatThemeOption {
  const ChatThemeOption({
    required this.id,
    required this.label,
    required this.accent,
    required this.bubbleEnd,
    required this.darkForegroundTint,
    this.bubbleMid,
    this.effect = ChatBubbleEffect.none,
  });

  static const String defaultId = 'default';

  final String id;
  final String label;
  final Color accent;
  final Color bubbleEnd;

  /// Optional middle stop used by flowing/multi-stop gradient effects.
  final Color? bubbleMid;

  /// Lighter tint used for accent text/icons on dark card surfaces.
  final Color darkForegroundTint;

  /// Subtle moving effect rendered on outgoing bubbles.
  final ChatBubbleEffect effect;

  bool get isDefault => id == defaultId;
  bool get isAnimated => effect.isAnimated;

  static const ChatThemeOption defaultTheme = ChatThemeOption(
    id: defaultId,
    label: 'Convo Blue',
    accent: Color(0xFF3B82F6),
    bubbleEnd: Color(0xFF2563EB),
    darkForegroundTint: Color(0xFF60A5FA),
  );

  static const List<ChatThemeOption> classicPresets = [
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

  static const List<ChatThemeOption> animatedPresets = [
    ChatThemeOption(
      id: 'aurora',
      label: 'Aurora',
      accent: Color(0xFF0D9488),
      bubbleMid: Color(0xFF4F46E5),
      bubbleEnd: Color(0xFF7C3AED),
      darkForegroundTint: Color(0xFF5EEAD4),
      effect: ChatBubbleEffect.aurora,
    ),
    ChatThemeOption(
      id: 'nebula',
      label: 'Nebula',
      accent: Color(0xFF6D28D9),
      bubbleMid: Color(0xFF9333EA),
      bubbleEnd: Color(0xFF2563EB),
      darkForegroundTint: Color(0xFFC4B5FD),
      effect: ChatBubbleEffect.aurora,
    ),
    ChatThemeOption(
      id: 'prism',
      label: 'Prism',
      accent: Color(0xFF0284C7),
      bubbleMid: Color(0xFF0EA5E9),
      bubbleEnd: Color(0xFF14B8A6),
      darkForegroundTint: Color(0xFF7DD3FC),
      effect: ChatBubbleEffect.shimmer,
    ),
    ChatThemeOption(
      id: 'rose_glow',
      label: 'Rose Glow',
      accent: Color(0xFFBE185D),
      bubbleMid: Color(0xFFE11D48),
      bubbleEnd: Color(0xFF9333EA),
      darkForegroundTint: Color(0xFFFDA4AF),
      effect: ChatBubbleEffect.pulse,
    ),
    ChatThemeOption(
      id: 'midnight',
      label: 'Starlight',
      accent: Color(0xFF1E293B),
      bubbleMid: Color(0xFF312E81),
      bubbleEnd: Color(0xFF1E3A8A),
      darkForegroundTint: Color(0xFF93C5FD),
      effect: ChatBubbleEffect.starlight,
    ),
    ChatThemeOption(
      id: 'ember',
      label: 'Ember',
      accent: Color(0xFFB45309),
      bubbleMid: Color(0xFFDC2626),
      bubbleEnd: Color(0xFF9A3412),
      darkForegroundTint: Color(0xFFFDBA74),
      effect: ChatBubbleEffect.pulse,
    ),
  ];

  static const List<ChatThemeOption> presets = [
    ...classicPresets,
    ...animatedPresets,
  ];

  List<Color> get gradientColors => [
    accent,
    ?bubbleMid,
    bubbleEnd,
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
      colors: gradientColors,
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
      colors: gradientColors,
    );
  }
}
