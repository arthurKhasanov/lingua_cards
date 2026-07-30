import 'package:flutter/material.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/features/home/presentation/view/model/home_stats_view_model.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/stats/home_stat_chip.dart';

/// Three chips of equal width, gap `md`.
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
          Expanded(child: HomeStatChip(kind: HomeStatKind.learning)),
          SizedBox(width: AppSpacing.md),
          Expanded(child: HomeStatChip(kind: HomeStatKind.bestStreak)),
        ],
      ),
    );
  }
}
