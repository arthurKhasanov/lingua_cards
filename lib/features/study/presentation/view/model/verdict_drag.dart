import 'package:equatable/equatable.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/verdict/verdict.dart';

/// Where the current drag stands: how far it has been pulled, and towards which
/// judgement.
///
/// Lives outside the gesture widget because the overlay and the sign are no
/// longer painted inside the card — they cover the screen edge to edge, so they
/// hang above the whole screen while the tension that drives them is measured
/// down in the swiper. One notifier of this type is the wire between the two, and
/// it is deliberately not bloc state: a drag produces a value per frame, and the
/// bloc learns about the gesture only once it is over (rule 2).
final class VerdictDrag extends Equatable {
  const VerdictDrag({required this.tension, required this.side});

  const VerdictDrag.resting() : tension = 0, side = null;

  /// The single `t`, 0..1 — the same value that drives the tilt, so the overlay,
  /// the sign and the tilt all peak exactly at the threshold (`design_tokens.md`
  /// §7).
  final double tension;

  /// Which side is being pulled; `null` while the card rests.
  final Verdict? side;

  /// Nothing to draw: no gesture, or a gesture that has not moved yet.
  bool get isResting => side == null || tension <= 0;

  @override
  List<Object?> get props => <Object?>[tension, side];
}
