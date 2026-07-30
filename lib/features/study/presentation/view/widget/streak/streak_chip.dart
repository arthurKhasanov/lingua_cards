import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_shadows.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/core/widget/app_emoji.dart';
import 'package:lingua_cards/features/study/presentation/controller/bloc/study/study_bloc.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/streak/streak.dart';

/// Streak and record, top left — where a back button would be.
///
/// There is no back button by design (`product_spec.md` §6.1): the system swipe
/// still works, and «Готово» in the result closes the round.
///
/// The flame is the 🔥 emoji *(revision 2026-07-30, founder's call — it was
/// `CupertinoIcons.flame_fill`)*. It no longer takes the `streak` colour, which
/// costs nothing here: the number beside it is `streak`-coloured and is what the
/// eye reads, while the flame only labels it.
class StreakChip extends StatelessWidget {
  const StreakChip({super.key});

  /// The current streak *is* the all-time best — every further correct answer
  /// raises the record.
  ///
  /// `Streak.onCorrect` lifts `best` in the same step it lifts `current`, so
  /// equality is what "on a record" means; there is no window where the current
  /// value is above the best. Zero is excluded on purpose: on a fresh install both
  /// numbers are zero, and calling that a record would make the state meaningless
  /// before the first answer.
  static bool _isAtRecord(Streak streak) =>
      streak.current > 0 && streak.current == streak.best;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<StudyBloc, StudyState, Streak>(
      selector: (StudyState state) => state.streak,
      builder: (BuildContext context, Streak streak) {
        return ClipRRect(
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadii.radiusChip),
          ),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: AppShadows.glassBlurSigma,
              sigmaY: AppShadows.glassBlurSigma,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.colors.surfaceGlass,
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppRadii.radiusChip),
                ),
                boxShadow: context.shadows.shadowChip,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _CurrentStreak(
                      value: streak.current,
                      isRecord: _isAtRecord(streak),
                    ),
                    AnimatedDefaultTextStyle(
                      duration: AppDurations.fast.duration,
                      curve: AppDurations.fast.curve,
                      style: AppTypography.tabular(AppTypography.footnote).copyWith(
                        // While the current streak *is* the record, the record
                        // line turns `streak`-coloured. Without it the louder
                        // bump has no explanation on screen: the user sees a
                        // bigger jump and no reason for it.
                        color: _isAtRecord(streak)
                            ? context.colors.streak
                            : context.colors.textSecondary,
                      ),
                      child: Text(
                        context.l10n.studyBestStreakShort(streak.best),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The flame, the label and the number, with a bump when the number grows.
///
/// Growth is celebrated, a reset is not: a bump on zero would read as praise for
/// getting it wrong (`screens.md` §2.1).
///
/// Two amplitudes, one gesture. An ordinary step up is `streakBump`; a step that
/// **is** the new record is `streakRecordBump` — bigger, elastic, and it carries
/// the flame with it. Past the old best every correct answer sets a record, so this
/// is a run and not a one-off: the loud version has to survive being repeated,
/// which is why it stays a scale bump and does not grow into a celebration of its
/// own. The confetti already owns that job, and it belongs to a learned word.
class _CurrentStreak extends StatefulWidget {
  const _CurrentStreak({required this.value, required this.isRecord});

  final int value;

  /// The current streak *is* the all-time best right now.
  final bool isRecord;

  @override
  State<_CurrentStreak> createState() => _CurrentStreakState();
}

class _CurrentStreakState extends State<_CurrentStreak>
    with SingleTickerProviderStateMixin {
  /// For the parts of the chip that do not move on this kind of bump.
  static const Animation<double> _still = AlwaysStoppedAnimation<double>(1);

  /// One controller for both amplitudes: the duration and the tween are swapped
  /// on start, so the two can never run at once and fight over the scale.
  late final AnimationController _bump = AnimationController(
    vsync: this,
    duration: AppDurations.streakBump.duration,
  );

  late Animation<double> _scale = _tween(isRecord: false).animate(_bump);

  /// Out and back in one pass, so the controller only ever runs forward.
  ///
  /// A curve like `elasticOut` ends exactly on its target rather than returning,
  /// so driving it forward-then-reverse would replay the wobble backwards. The
  /// rise is a short ease and the settle carries the token's curve — the elastic
  /// belongs to coming home, which is the part the eye reads as spring.
  static Animatable<double> _tween({required bool isRecord}) {
    final AppMotion motion = isRecord
        ? AppDurations.streakRecordBump
        : AppDurations.streakBump;
    final double peak = isRecord
        ? AppDurations.streakRecordBumpScale
        : AppDurations.streakBumpScale;

    return TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(
          begin: 1,
          end: peak,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 35,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(
          begin: peak,
          end: 1,
        ).chain(CurveTween(curve: motion.curve)),
        weight: 65,
      ),
    ]);
  }

  @override
  void didUpdateWidget(_CurrentStreak oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value <= oldWidget.value || context.reduceMotion) {
      return;
    }

    final AppMotion motion = widget.isRecord
        ? AppDurations.streakRecordBump
        : AppDurations.streakBump;
    _bump.duration = motion.duration;
    _scale = _tween(isRecord: widget.isRecord).animate(_bump);
    _bump.forward(from: 0);
  }

  @override
  void dispose() {
    _bump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Three lines, not one: the flame and the label caption the number, and the
    // number is the only thing here worth reading at a glance. On one line the
    // 28 pt digits sat between two pieces of 13 pt text and stopped being the
    // subject of the chip.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ScaleTransition(
              // The flame rides along on a record and stays still otherwise: two
              // things moving is what separates "a record" from "one more right
              // answer" without a second visual language.
              scale: widget.isRecord ? _scale : _still,
              child: const Text(
                AppEmoji.flame,
                style: TextStyle(fontSize: AppSpacing.lg),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              context.l10n.studyStreakLabel,
              style: AppTypography.footnote.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
          ],
        ),
        ScaleTransition(
          // Grows out of the top-left corner: scaling about the centre would push
          // the digits over the flame on every bump.
          alignment: Alignment.centerLeft,
          scale: _scale,
          child: Text(
            '${widget.value}',
            style: AppTypography.tabular(
              AppTypography.titleLarge,
            ).copyWith(color: context.colors.streak),
          ),
        ),
      ],
    );
  }
}
