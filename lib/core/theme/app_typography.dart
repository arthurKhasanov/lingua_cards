import 'package:flutter/material.dart';

/// The 8 text styles of `design_tokens.md` §2.
///
/// System SF Pro, no bundled font: HIG, Dynamic Type for free and zero
/// kilobytes in the bundle. Getting it on iOS is *not* automatic — see
/// `AppTheme`, which sets `Typography.material2021(platform: iOS)`.
///
/// Styles carry no colour. Colour comes from [AppColors] at the call site,
/// because the same style is used on `surface` and on `surfaceGlass`.
///
/// **Every style states its own weight, including Regular.** A `TextStyle` with
/// `inherit: true` takes anything it leaves out from the ambient
/// [DefaultTextStyle], and the ambient default is not always the one under a
/// `Material`: inside a `Hero` flight it is `MaterialApp`'s deliberately ugly
/// `_errorTextStyle` — `w900`, monospace, double yellow underline. Naming the
/// weight makes the token table above true wherever the widget is built.
final class AppTypography {
  const AppTypography._();

  /// Three numbers on home. Tabular: counter roll-up must not shift layout.
  static const TextStyle displayNumber = TextStyle(
    fontSize: 44,
    fontWeight: FontWeight.bold,
    height: 1.1,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// English word on the card.
  static const TextStyle wordPrimary = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.bold,
    height: 1.15,
  );

  /// «N из 10» in the ring, «Все 50 слов выучены». Tabular for the same reason
  /// as [displayNumber].
  static const TextStyle titleLarge = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    height: 1.2,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Proposed translation.
  static const TextStyle translation = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w400,
    height: 1.25,
  );

  /// Home state texts.
  static const TextStyle body = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  /// «Начать заново», «Готово», deck caption.
  static const TextStyle button = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  /// Number captions, «% точность».
  static const TextStyle label = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );

  /// «рекорд 7».
  static const TextStyle footnote = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.3,
  );

  /// Upper bound of the system text scale factor.
  ///
  /// Applied once, in `AppTheme`-fed `MaterialApp.builder`. Reason: the pip
  /// strip has to stay on one line and the word must not be clipped
  /// (`product_spec.md` §13).
  static const double textScaleClamp = 1.3;

  /// Auto-shrink floors on the card. Clipping is forbidden — the word is always
  /// readable in full (§2).
  static const double wordMinFontSize = 22;
  static const double translationMinFontSize = 15;

  /// Tabular digits for a style that does not carry them by default — the
  /// streak value, whose style is picked by the study screen.
  static TextStyle tabular(TextStyle style) {
    return style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
  }
}
