import 'package:flutter/material.dart';

/// Clay depth of `design_tokens.md` §5.
///
/// A separate extension from [AppColors] because a shadow token is a *list* of
/// [BoxShadow], not a colour: two layers — one wide and diffuse, one short and
/// dense. A third layer costs frames and changes nothing to the eye.
@immutable
final class AppShadows extends ThemeExtension<AppShadows> {
  const AppShadows({
    required this.shadowCard,
    required this.shadowChip,
    required this.shadowAlert,
    required this.shadowButton,
  });

  static const AppShadows light = AppShadows(
    shadowCard: [
      BoxShadow(
        color: Color(0x1F000000),
        offset: Offset(0, 12),
        blurRadius: 32,
      ),
      BoxShadow(color: Color(0x0F000000), offset: Offset(0, 2), blurRadius: 6),
    ],
    shadowChip: [
      BoxShadow(color: Color(0x14000000), offset: Offset(0, 4), blurRadius: 12),
    ],
    shadowAlert: [
      BoxShadow(color: Color(0x29000000), offset: Offset(0, 8), blurRadius: 24),
    ],
    shadowButton: [
      // primary @ 24% — the only shadow tinted by a token, not black
      BoxShadow(color: Color(0x3DC2410C), offset: Offset(0, 4), blurRadius: 10),
    ],
  );

  static const AppShadows dark = AppShadows(
    shadowCard: [
      BoxShadow(
        color: Color(0x7A000000),
        offset: Offset(0, 12),
        blurRadius: 32,
      ),
      BoxShadow(color: Color(0x3D000000), offset: Offset(0, 2), blurRadius: 6),
    ],
    shadowChip: [
      BoxShadow(color: Color(0x52000000), offset: Offset(0, 4), blurRadius: 12),
    ],
    shadowAlert: [
      BoxShadow(color: Color(0x66000000), offset: Offset(0, 8), blurRadius: 24),
    ],
    shadowButton: [
      // black in the dark scheme: a tinted glow would wash out on a dark stop
      BoxShadow(color: Color(0x52000000), offset: Offset(0, 4), blurRadius: 10),
    ],
  );

  /// Card and result panel.
  final List<BoxShadow> shadowCard;

  /// Streak chip and the pip strip.
  final List<BoxShadow> shadowChip;

  /// Emoji alert.
  final List<BoxShadow> shadowAlert;

  /// «Начать заново» and «Готово».
  final List<BoxShadow> shadowButton;

  /// The thinnest line the design draws: card and chip edges, the divider on
  /// the card.
  ///
  /// Was `clayHighlightWidth` until 2026-07-30, when the clay highlight itself
  /// was dropped — every card edge is now the `border` token, face card included
  /// (`screens.md` §1.2). The width outlived the effect it was named after, so it
  /// got the name it actually has.
  static const double hairline = 1;

  /// The only blur in the app: `surfaceGlass` on top of the gradient. Blur
  /// means "a layer above", never decoration.
  static const double glassBlurSigma = 12;

  @override
  AppShadows copyWith({
    List<BoxShadow>? shadowCard,
    List<BoxShadow>? shadowChip,
    List<BoxShadow>? shadowAlert,
    List<BoxShadow>? shadowButton,
  }) {
    return AppShadows(
      shadowCard: shadowCard ?? this.shadowCard,
      shadowChip: shadowChip ?? this.shadowChip,
      shadowAlert: shadowAlert ?? this.shadowAlert,
      shadowButton: shadowButton ?? this.shadowButton,
    );
  }

  @override
  AppShadows lerp(covariant AppShadows? other, double t) {
    if (other == null) {
      return this;
    }
    return AppShadows(
      shadowCard: BoxShadow.lerpList(shadowCard, other.shadowCard, t)!,
      shadowChip: BoxShadow.lerpList(shadowChip, other.shadowChip, t)!,
      shadowAlert: BoxShadow.lerpList(shadowAlert, other.shadowAlert, t)!,
      shadowButton: BoxShadow.lerpList(shadowButton, other.shadowButton, t)!,
    );
  }
}
