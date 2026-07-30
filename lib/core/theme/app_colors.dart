import 'package:flutter/material.dart';

/// The 15 colour tokens of `02_design/outputs/design_tokens.md` §1.
///
/// Names match the design file letter for letter on purpose: a value has to be
/// findable by search, not by eye. Values live in two schemes; only the value
/// changes between them, never the name.
///
/// Contrast pairs behind these numbers are computed, not estimated — §10 of the
/// same file. Two of them were darkened by that check, so do not "clean up" a
/// hex without redoing the math.
@immutable
final class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bgGradientStart,
    required this.bgGradientEnd,
    required this.surface,
    required this.surfaceAlt,
    required this.surfaceGlass,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.indicatorBorder,
    required this.primary,
    required this.onPrimary,
    required this.verdictTrue,
    required this.verdictFalse,
    required this.overlayTrue,
    required this.overlayFalse,
    required this.streak,
    required this.confettiAccent,
  });

  static const AppColors light = AppColors(
    bgGradientStart: Color(0xFFFFF4E8),
    bgGradientEnd: Color(0xFFFCE7EF),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFFFF9F2),
    surfaceGlass: Color(0xD9FFFFFF), // #FFFFFF @ 85%
    textPrimary: Color(0xFF2B1B14),
    textSecondary: Color(0xFF7A6258),
    border: Color(0xFFE5D2C5),
    indicatorBorder: Color(0xFF967D70),
    primary: Color(0xFFC2410C),
    onPrimary: Color(0xFFFFFFFF),
    verdictTrue: Color(0xFF166534),
    verdictFalse: Color(0xFFBE123C),
    // Same two in both schemes, on purpose — see the field doc.
    overlayTrue: Color(0xFF4ADE80),
    overlayFalse: Color(0xFFFB7185),
    streak: Color(0xFFC2410C),
    confettiAccent: Color(0xFFDB2777),
  );

  static const AppColors dark = AppColors(
    bgGradientStart: Color(0xFF241812),
    bgGradientEnd: Color(0xFF1B1420),
    surface: Color(0xFF302119),
    surfaceAlt: Color(0xFF3A2A21),
    surfaceGlass: Color(0xCC302119), // #302119 @ 80%: less transparent than
    // the light scheme, otherwise the chip dissolves into the gradient
    textPrimary: Color(0xFFFBEFE6),
    textSecondary: Color(0xFFC0A697),
    border: Color(0xFF4E382B),
    indicatorBorder: Color(0xFF8A7365),
    primary: Color(0xFFFDBA74), // desaturated light tone, not the same orange
    onPrimary: Color(0xFF241812), // dark text on the button in the dark scheme
    verdictTrue: Color(0xFF4ADE80),
    verdictFalse: Color(0xFFFB7185),
    overlayTrue: Color(0xFF4ADE80),
    overlayFalse: Color(0xFFFB7185),
    streak: Color(0xFFFB923C),
    confettiAccent: Color(0xFFF472B6),
  );

  /// Background gradient stops. Static and meaningless by decision: the whole
  /// dynamic colour range belongs to the verdict overlay (§«rule 2»).
  final Color bgGradientStart;
  final Color bgGradientEnd;

  final Color surface;
  final Color surfaceAlt;

  /// Needs `ImageFilter.blur(sigma: 12)` under it — the colour alone does not
  /// give the chip an edge over the gradient.
  final Color surfaceGlass;

  final Color textPrimary;
  final Color textSecondary;

  /// Decorative only: below the contrast threshold and not checked against it.
  final Color border;

  /// Outline of an empty pip and an empty tick — carries state, so it is held
  /// to 3:1, not to 4.5:1.
  final Color indicatorBorder;

  final Color primary;
  final Color onPrimary;

  /// The verdict wash that answers the drag, **identical in both schemes**
  /// *(added 2026-07-30, founder's call: the dark scheme's pair read better and
  /// was taken for the light one too)*.
  ///
  /// Separate from [verdictTrue]/[verdictFalse] rather than replacing them. The
  /// overlay is a translucent field with nothing drawn on it, so contrast rules do
  /// not reach it; the same two colours on a pip, a tick or a count **are** text
  /// and glyphs on `surface`, and `#4ADE80` on white is about 1.7:1 — nowhere near
  /// AA (`design_tokens.md` §10). One pair could not be both.
  final Color overlayTrue;
  final Color overlayFalse;

  /// Verdict colours: round pips, result ring, the counts on home. Never a word
  /// tick —
  /// green there would read as "answer correct" (§8).
  final Color verdictTrue;
  final Color verdictFalse;

  final Color streak;
  final Color confettiAccent;

  @override
  AppColors copyWith({
    Color? bgGradientStart,
    Color? bgGradientEnd,
    Color? surface,
    Color? surfaceAlt,
    Color? surfaceGlass,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? indicatorBorder,
    Color? primary,
    Color? onPrimary,
    Color? verdictTrue,
    Color? verdictFalse,
    Color? overlayTrue,
    Color? overlayFalse,
    Color? streak,
    Color? confettiAccent,
  }) {
    return AppColors(
      bgGradientStart: bgGradientStart ?? this.bgGradientStart,
      bgGradientEnd: bgGradientEnd ?? this.bgGradientEnd,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      surfaceGlass: surfaceGlass ?? this.surfaceGlass,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      indicatorBorder: indicatorBorder ?? this.indicatorBorder,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      verdictTrue: verdictTrue ?? this.verdictTrue,
      verdictFalse: verdictFalse ?? this.verdictFalse,
      overlayTrue: overlayTrue ?? this.overlayTrue,
      overlayFalse: overlayFalse ?? this.overlayFalse,
      streak: streak ?? this.streak,
      confettiAccent: confettiAccent ?? this.confettiAccent,
    );
  }

  @override
  AppColors lerp(covariant AppColors? other, double t) {
    if (other == null) {
      return this;
    }
    return AppColors(
      bgGradientStart: Color.lerp(bgGradientStart, other.bgGradientStart, t)!,
      bgGradientEnd: Color.lerp(bgGradientEnd, other.bgGradientEnd, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      surfaceGlass: Color.lerp(surfaceGlass, other.surfaceGlass, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      indicatorBorder: Color.lerp(indicatorBorder, other.indicatorBorder, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      verdictTrue: Color.lerp(verdictTrue, other.verdictTrue, t)!,
      verdictFalse: Color.lerp(verdictFalse, other.verdictFalse, t)!,
      overlayTrue: Color.lerp(overlayTrue, other.overlayTrue, t)!,
      overlayFalse: Color.lerp(overlayFalse, other.overlayFalse, t)!,
      streak: Color.lerp(streak, other.streak, t)!,
      confettiAccent: Color.lerp(confettiAccent, other.confettiAccent, t)!,
    );
  }
}
