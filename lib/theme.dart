import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  final Color background;
  final Color card;
  final Color cardLight;
  final Color border;
  final Color text;
  final Color textMuted;
  final Color cyan;
  final Color purple;
  final Color success;
  final Color danger;
  final Color warning;
  final Color rowAlt;

  const AppColors._({
    required this.background,
    required this.card,
    required this.cardLight,
    required this.border,
    required this.text,
    required this.textMuted,
    required this.cyan,
    required this.purple,
    required this.success,
    required this.danger,
    required this.warning,
    required this.rowAlt,
  });

  static const AppColors dark = AppColors._(
    background: Color(0xFF0F1117),
    card:       Color(0xFF1A1D27),
    cardLight:  Color(0xFF252838),
    border:     Color(0xFF2E3250),
    text:       Color(0xFFE8EAF6),
    textMuted:  Color(0xFF8B93B8),
    cyan:       Color(0xFF00E5FF),
    purple:     Color(0xFFCE93D8),
    success:    Color(0xFF69F0AE),
    danger:     Color(0xFFFF5252),
    warning:    Color(0xFFFFD740),
    rowAlt:     Color(0xFF1E2133),
  );

  // ✨ Enhanced light theme – premium, distinct, not plain white
  static const AppColors light = AppColors._(
    background: Color(0xFFF0F2F5),      // soft grey‑blue
    card:       Color(0xFFFFFFFF),      // pure white for cards
    cardLight:  Color(0xFFF7F8FA),      // very light grey for subtle backgrounds
    border:     Color(0xFFDDE1E8),      // soft grey border
    text:       Color(0xFF1A1D27),      // deep dark blue‑grey
    textMuted:  Color(0xFF6B7299),      // muted purple‑grey
    cyan:       Color(0xFF007A8A),      // deeper, richer cyan (better contrast)
    purple:     Color(0xFF7B1FA2),      // vibrant purple
    success:    Color(0xFF1F8B4C),      // deep green
    danger:     Color(0xFFC62828),      // rich red
    warning:    Color(0xFFE65100),      // deep orange
    rowAlt:     Color(0xFFEDEFF4),      // subtle row alternate
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? AppColors.dark : AppColors.light;
}

// ── Typography helpers ────────────────────────────────────────────────────────

TextStyle appTitle(AppColors c) =>
    GoogleFonts.dmSans(fontSize: 22, fontWeight: FontWeight.w800, color: c.text, letterSpacing: -0.5);

TextStyle appHeading(AppColors c) =>
    GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w700, color: c.text);

TextStyle appLabel(AppColors c) =>
    GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w500, color: c.textMuted);

TextStyle appBody(AppColors c) =>
    GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w400, color: c.text);

TextStyle appMono(Color color, {double size = 18}) =>
    GoogleFonts.dmMono(fontSize: size, fontWeight: FontWeight.w600, color: color);

// ── Category colour ───────────────────────────────────────────────────────────

Color categoryColor(String category, List<String> allCategories) {
  const palette = [
    Color(0xFF00E5FF),
    Color(0xFFCE93D8),
    Color(0xFF69F0AE),
    Color(0xFFFFD740),
    Color(0xFFFF5252),
    Color(0xFF82B1FF),
    Color(0xFFFFAB40),
    Color(0xFFF48FB1),
    Color(0xFF80CBC4),
    Color(0xFFE6EE9C),
    Color(0xFF80DEEA),
    Color(0xFFBCAAA4),
  ];
  final idx = allCategories.indexOf(category);
  if (idx < 0) return palette[category.hashCode.abs() % palette.length];
  return palette[idx % palette.length];
}

// ── Category emoji ────────────────────────────────────────────────────────────

String categoryEmoji(String category) {
  final cat = category.toLowerCase();
  if (cat.contains('food') || cat.contains('dining') || cat.contains('restaurant') || cat.contains('coffee')) return '🍱';
  if (cat.contains('bill') || cat.contains('subscription') || cat.contains('utility')) return '🧾';
  if (cat.contains('transport') || cat.contains('car') || cat.contains('fuel') || cat.contains('commute')) return '🚗';
  if (cat.contains('shop') || cat.contains('buy') || cat.contains('market') || cat.contains('cloth')) return '🛍️';
  if (cat.contains('entertainment') || cat.contains('movie') || cat.contains('game') || cat.contains('stream')) return '🎮';
  if (cat.contains('health') || cat.contains('med') || cat.contains('gym') || cat.contains('doctor')) return '💊';
  if (cat.contains('salary') || cat.contains('income') || cat.contains('pay') || cat.contains('earn')) return '💰';
  if (cat.contains('home') || cat.contains('rent') || cat.contains('house')) return '🏠';
  if (cat.contains('education') || cat.contains('school') || cat.contains('book') || cat.contains('tuition')) return '📚';
  if (cat.contains('travel') || cat.contains('flight') || cat.contains('hotel')) return '✈️';
  if (cat.contains('pet')) return '🐾';
  if (cat.contains('gift') || cat.contains('present')) return '🎁';
  if (cat.contains('freelance') || cat.contains('contract') || cat.contains('gig')) return '💻';
  if (cat.contains('investment') || cat.contains('dividend') || cat.contains('stock')) return '📈';
  if (cat.contains('business') || cat.contains('side')) return '🏢';
  if (cat.contains('refund') || cat.contains('return') || cat.contains('cashback')) return '🔄';
  return '📦';
}