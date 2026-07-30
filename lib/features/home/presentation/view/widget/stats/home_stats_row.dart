import 'package:flutter/material.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/features/home/presentation/view/model/home_stats_view_model.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/stats/home_stat_chip.dart';

/// Three chips of equal width, gap `md`: learned, current streak, record.
///
/// «Изучаю» used to be the middle one *(replaced 2026-07-30, founder's call)*: it
/// counted words with progress 1..2, the one number here that described the app's
/// bookkeeping rather than the user's result. The brief asks for the current streak
/// instead, and that is what took its place.
///
/// All three roll up at once, without a stagger: they are of one rank, and a wave
/// would read as priority (`screens.md` §1.1).
class HomeStatsRow extends StatelessWidget {
  const HomeStatsRow({super.key});

  @override
  Widget build(BuildContext context) {
    // IntrinsicHeight, because «Лучший стрик» wraps onto two lines while the other
    // two captions do not: without it the chips would end up different heights, and
    // `stretch` on its own inside a Column asks for infinite height.
    return const IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(child: HomeStatChip(kind: HomeStatKind.learned)),
          SizedBox(width: AppSpacing.md),
          Expanded(child: HomeStatChip(kind: HomeStatKind.currentStreak)),
          SizedBox(width: AppSpacing.md),
          Expanded(child: HomeStatChip(kind: HomeStatKind.bestStreak)),
        ],
      ),
    );
  }
}
