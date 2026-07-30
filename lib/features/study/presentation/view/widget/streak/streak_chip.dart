import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/extensions/build_context_x.dart';
import 'package:lingua_cards/core/theme/app_durations.dart';
import 'package:lingua_cards/core/theme/app_radii.dart';
import 'package:lingua_cards/core/theme/app_shadows.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/core/theme/app_typography.dart';
import 'package:lingua_cards/features/study/presentation/controller/bloc/study/study_bloc.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/streak/streak.dart';

/// Streak and record, top left — where a back button would be.
///
/// There is no back button by design (`product_spec.md` §6.1): the system swipe
/// still works, and «Готово» in the result closes the round.
///
/// The flame is `CupertinoIcons.flame_fill`, not an emoji: an emoji ignores the
/// token colour, and this glyph has to be `streak`-coloured.
class StreakChip extends StatelessWidget {
  const StreakChip({super.key});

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
                    _CurrentStreak(value: streak.current),
                    Text(
                      context.l10n.studyBestStreakShort(streak.best),
                      style: AppTypography.tabular(
                        AppTypography.footnote,
                      ).copyWith(color: context.colors.textSecondary),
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
class _CurrentStreak extends StatefulWidget {
  const _CurrentStreak({required this.value});

  final int value;

  @override
  State<_CurrentStreak> createState() => _CurrentStreakState();
}

class _CurrentStreakState extends State<_CurrentStreak>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bump = AnimationController(
    vsync: this,
    duration: AppDurations.streakBump.duration,
  );

  late final Animation<double> _scale = Tween<double>(
    begin: 1,
    end: 1.15,
  ).chain(CurveTween(curve: AppDurations.streakBump.curve)).animate(_bump);

  @override
  void didUpdateWidget(_CurrentStreak oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value > oldWidget.value && !context.reduceMotion) {
      _bump.forward(from: 0).then((_) => _bump.reverse());
    }
  }

  @override
  void dispose() {
    _bump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          CupertinoIcons.flame_fill,
          size: AppSpacing.lg,
          color: context.colors.streak,
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          context.l10n.studyStreakLabel,
          style: AppTypography.footnote.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        ScaleTransition(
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
