import 'package:flutter/material.dart';

@immutable
class ConvoPalette extends ThemeExtension<ConvoPalette> {
  const ConvoPalette({
    required this.background,
    required this.topBarBg,
    required this.cardBg,
    required this.cardBorder,
    required this.cardDivider,
    required this.inputFill,
    required this.inputBorder,
    required this.searchFill,
    required this.navBarBg,
    required this.navBarBorder,
    required this.navActiveBg,
    required this.navActiveIcon,
    required this.filterActiveBg,
    required this.filterInactiveBg,
    required this.filterBorder,
    required this.toggleTrackBg,
    required this.toggleActiveBg,
    required this.avatarPlaceholder,
    required this.badgeBg,
    required this.badgeIcon,
    required this.primary,
    required this.link,
    required this.success,
    required this.online,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.sectionLabel,
    required this.chevron,
    required this.dangerText,
    required this.dangerBorder,
    required this.dangerPressedBg,
    required this.dividerLine,
    required this.chipBg,
    required this.chipDot,
    required this.chipText,
    required this.chipActiveBg,
    required this.chipActiveText,
    required this.googleBg,
    required this.googleText,
  });

  final Color background;
  final Color topBarBg;
  final Color cardBg;
  final Color cardBorder;
  final Color cardDivider;
  final Color inputFill;
  final Color inputBorder;
  final Color searchFill;
  final Color navBarBg;
  final Color navBarBorder;
  final Color navActiveBg;
  final Color navActiveIcon;
  final Color filterActiveBg;
  final Color filterInactiveBg;
  final Color filterBorder;
  final Color toggleTrackBg;
  final Color toggleActiveBg;
  final Color avatarPlaceholder;
  final Color badgeBg;
  final Color badgeIcon;
  final Color primary;
  final Color link;
  final Color success;
  final Color online;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color sectionLabel;
  final Color chevron;
  final Color dangerText;
  final Color dangerBorder;
  final Color dangerPressedBg;
  final Color dividerLine;
  final Color chipBg;
  final Color chipDot;
  final Color chipText;
  final Color chipActiveBg;
  final Color chipActiveText;
  final Color googleBg;
  final Color googleText;

  static const ConvoPalette dark = ConvoPalette(
    background: Color(0xFF0B1220),
    topBarBg: Color(0xFF2B3648),
    cardBg: Color(0xFF162032),
    cardBorder: Color(0xFF2F3D52),
    cardDivider: Color(0xFF263347),
    inputFill: Color(0xFF151F30),
    inputBorder: Color(0xFF334155),
    searchFill: Color(0xFF283344),
    navBarBg: Color(0xFF2F3A4B),
    navBarBorder: Colors.transparent,
    navActiveBg: Color(0xFFC5B4FF),
    navActiveIcon: Color(0xFF0F172A),
    filterActiveBg: Color(0xFF264273),
    filterInactiveBg: Color(0xFF172133),
    filterBorder: Color(0xFF475569),
    toggleTrackBg: Color(0xFF101929),
    toggleActiveBg: Color(0xFF33445C),
    avatarPlaceholder: Color(0xFFD9D9D9),
    badgeBg: Color(0xFF374357),
    badgeIcon: Color(0xFFFFFFFF),
    primary: Color(0xFF3B82F6),
    link: Color(0xFF0099FF),
    success: Color(0xFF10B981),
    online: Color(0xFF00E63A),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFCBD5E1),
    textMuted: Color(0xFF6B778C),
    sectionLabel: Color(0xFF94A3B8),
    chevron: Color(0xFF94A3B8),
    dangerText: Color(0xFFF2B8B5),
    dangerBorder: Color(0xFF5E3F4B),
    dangerPressedBg: Color(0xFF2A1922),
    dividerLine: Color(0xFFCBD5E1),
    chipBg: Color(0xFFE5E7EB),
    chipDot: Color(0xFF5D6B7E),
    chipText: Color(0xFF0F172A),
    chipActiveBg: Color(0xFFD1FAE5),
    chipActiveText: Color(0xFF065F46),
    googleBg: Color(0xFFFFFFFF),
    googleText: Color(0xFF0F172A),
  );

  static const ConvoPalette light = ConvoPalette(
    background: Color(0xFFF8FAFC),
    topBarBg: Color(0xFFFFFFFF),
    cardBg: Color(0xFFFFFFFF),
    cardBorder: Color(0xFFE2E8F0),
    cardDivider: Color(0xFFE2E8F0),
    inputFill: Color(0xFFF1F5F9),
    inputBorder: Color(0xFFCBD5E1),
    searchFill: Color(0xFFE8EEF5),
    navBarBg: Color(0xFFFFFFFF),
    navBarBorder: Color(0xFFE2E8F0),
    navActiveBg: Color(0xFFDDD6FE),
    navActiveIcon: Color(0xFF0F172A),
    filterActiveBg: Color(0xFFDBEAFE),
    filterInactiveBg: Color(0xFFFFFFFF),
    filterBorder: Color(0xFFCBD5E1),
    toggleTrackBg: Color(0xFFE2E8F0),
    toggleActiveBg: Color(0xFFFFFFFF),
    avatarPlaceholder: Color(0xFFCBD5E1),
    badgeBg: Color(0xFFE2E8F0),
    badgeIcon: Color(0xFF0F172A),
    primary: Color(0xFF3B82F6),
    link: Color(0xFF0284C7),
    success: Color(0xFF059669),
    online: Color(0xFF16A34A),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF64748B),
    sectionLabel: Color(0xFF64748B),
    chevron: Color(0xFF64748B),
    dangerText: Color(0xFFDC2626),
    dangerBorder: Color(0xFFFCA5A5),
    dangerPressedBg: Color(0xFFFEF2F2),
    dividerLine: Color(0xFFCBD5E1),
    chipBg: Color(0xFFE2E8F0),
    chipDot: Color(0xFF64748B),
    chipText: Color(0xFF0F172A),
    chipActiveBg: Color(0xFFD1FAE5),
    chipActiveText: Color(0xFF065F46),
    googleBg: Color(0xFFFFFFFF),
    googleText: Color(0xFF0F172A),
  );

  @override
  ConvoPalette copyWith({
    Color? background,
    Color? topBarBg,
    Color? cardBg,
    Color? cardBorder,
    Color? cardDivider,
    Color? inputFill,
    Color? inputBorder,
    Color? searchFill,
    Color? navBarBg,
    Color? navBarBorder,
    Color? navActiveBg,
    Color? navActiveIcon,
    Color? filterActiveBg,
    Color? filterInactiveBg,
    Color? filterBorder,
    Color? toggleTrackBg,
    Color? toggleActiveBg,
    Color? avatarPlaceholder,
    Color? badgeBg,
    Color? badgeIcon,
    Color? primary,
    Color? link,
    Color? success,
    Color? online,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? sectionLabel,
    Color? chevron,
    Color? dangerText,
    Color? dangerBorder,
    Color? dangerPressedBg,
    Color? dividerLine,
    Color? chipBg,
    Color? chipDot,
    Color? chipText,
    Color? chipActiveBg,
    Color? chipActiveText,
    Color? googleBg,
    Color? googleText,
  }) {
    return ConvoPalette(
      background: background ?? this.background,
      topBarBg: topBarBg ?? this.topBarBg,
      cardBg: cardBg ?? this.cardBg,
      cardBorder: cardBorder ?? this.cardBorder,
      cardDivider: cardDivider ?? this.cardDivider,
      inputFill: inputFill ?? this.inputFill,
      inputBorder: inputBorder ?? this.inputBorder,
      searchFill: searchFill ?? this.searchFill,
      navBarBg: navBarBg ?? this.navBarBg,
      navBarBorder: navBarBorder ?? this.navBarBorder,
      navActiveBg: navActiveBg ?? this.navActiveBg,
      navActiveIcon: navActiveIcon ?? this.navActiveIcon,
      filterActiveBg: filterActiveBg ?? this.filterActiveBg,
      filterInactiveBg: filterInactiveBg ?? this.filterInactiveBg,
      filterBorder: filterBorder ?? this.filterBorder,
      toggleTrackBg: toggleTrackBg ?? this.toggleTrackBg,
      toggleActiveBg: toggleActiveBg ?? this.toggleActiveBg,
      avatarPlaceholder: avatarPlaceholder ?? this.avatarPlaceholder,
      badgeBg: badgeBg ?? this.badgeBg,
      badgeIcon: badgeIcon ?? this.badgeIcon,
      primary: primary ?? this.primary,
      link: link ?? this.link,
      success: success ?? this.success,
      online: online ?? this.online,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      sectionLabel: sectionLabel ?? this.sectionLabel,
      chevron: chevron ?? this.chevron,
      dangerText: dangerText ?? this.dangerText,
      dangerBorder: dangerBorder ?? this.dangerBorder,
      dangerPressedBg: dangerPressedBg ?? this.dangerPressedBg,
      dividerLine: dividerLine ?? this.dividerLine,
      chipBg: chipBg ?? this.chipBg,
      chipDot: chipDot ?? this.chipDot,
      chipText: chipText ?? this.chipText,
      chipActiveBg: chipActiveBg ?? this.chipActiveBg,
      chipActiveText: chipActiveText ?? this.chipActiveText,
      googleBg: googleBg ?? this.googleBg,
      googleText: googleText ?? this.googleText,
    );
  }

  @override
  ConvoPalette lerp(covariant ThemeExtension<ConvoPalette>? other, double t) {
    if (other is! ConvoPalette) return this;
    return ConvoPalette(
      background: Color.lerp(background, other.background, t)!,
      topBarBg: Color.lerp(topBarBg, other.topBarBg, t)!,
      cardBg: Color.lerp(cardBg, other.cardBg, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      cardDivider: Color.lerp(cardDivider, other.cardDivider, t)!,
      inputFill: Color.lerp(inputFill, other.inputFill, t)!,
      inputBorder: Color.lerp(inputBorder, other.inputBorder, t)!,
      searchFill: Color.lerp(searchFill, other.searchFill, t)!,
      navBarBg: Color.lerp(navBarBg, other.navBarBg, t)!,
      navBarBorder: Color.lerp(navBarBorder, other.navBarBorder, t)!,
      navActiveBg: Color.lerp(navActiveBg, other.navActiveBg, t)!,
      navActiveIcon: Color.lerp(navActiveIcon, other.navActiveIcon, t)!,
      filterActiveBg: Color.lerp(filterActiveBg, other.filterActiveBg, t)!,
      filterInactiveBg: Color.lerp(
        filterInactiveBg,
        other.filterInactiveBg,
        t,
      )!,
      filterBorder: Color.lerp(filterBorder, other.filterBorder, t)!,
      toggleTrackBg: Color.lerp(toggleTrackBg, other.toggleTrackBg, t)!,
      toggleActiveBg: Color.lerp(toggleActiveBg, other.toggleActiveBg, t)!,
      avatarPlaceholder: Color.lerp(
        avatarPlaceholder,
        other.avatarPlaceholder,
        t,
      )!,
      badgeBg: Color.lerp(badgeBg, other.badgeBg, t)!,
      badgeIcon: Color.lerp(badgeIcon, other.badgeIcon, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      link: Color.lerp(link, other.link, t)!,
      success: Color.lerp(success, other.success, t)!,
      online: Color.lerp(online, other.online, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      sectionLabel: Color.lerp(sectionLabel, other.sectionLabel, t)!,
      chevron: Color.lerp(chevron, other.chevron, t)!,
      dangerText: Color.lerp(dangerText, other.dangerText, t)!,
      dangerBorder: Color.lerp(dangerBorder, other.dangerBorder, t)!,
      dangerPressedBg: Color.lerp(dangerPressedBg, other.dangerPressedBg, t)!,
      dividerLine: Color.lerp(dividerLine, other.dividerLine, t)!,
      chipBg: Color.lerp(chipBg, other.chipBg, t)!,
      chipDot: Color.lerp(chipDot, other.chipDot, t)!,
      chipText: Color.lerp(chipText, other.chipText, t)!,
      chipActiveBg: Color.lerp(chipActiveBg, other.chipActiveBg, t)!,
      chipActiveText: Color.lerp(chipActiveText, other.chipActiveText, t)!,
      googleBg: Color.lerp(googleBg, other.googleBg, t)!,
      googleText: Color.lerp(googleText, other.googleText, t)!,
    );
  }
}

extension ConvoThemeContext on BuildContext {
  ConvoPalette get palette =>
      Theme.of(this).extension<ConvoPalette>() ?? ConvoPalette.dark;

  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}
