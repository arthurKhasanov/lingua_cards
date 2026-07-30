/// Tags shared by two screens' `Hero` widgets.
///
/// Lives in `core` because both ends need it and neither feature may import the
/// other's `presentation` (`architecture.md` §2). A tag defined in `home` and read
/// from `study` would be exactly that import.
final class HeroTags {
  const HeroTags._();

  /// The top card of the home deck continuing into the round card. What makes the
  /// lift read as "this card became that card" rather than as two animations.
  static const String studyCard = 'study-card';
}
