import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lingua_cards/core/router/app_router.gr.dart';
import 'package:lingua_cards/core/theme/app_spacing.dart';
import 'package:lingua_cards/features/home/presentation/controller/bloc/statistics/statistics_bloc.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/deck/home_deck.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/states/home_all_learned_panel.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/stats/home_accuracy_bar.dart';
import 'package:lingua_cards/features/home/presentation/view/widget/stats/home_stats_row.dart';
import 'package:lingua_cards/features/settings/presentation/view/widget/settings_button.dart';

/// Composition only. No screen title: the captions explain themselves, and on an
/// SE vertical space is worth more than decoration (`screens.md` §1).
class HomeContent extends StatelessWidget {
  const HomeContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.screenPaddingH),
          child: Column(
            children: <Widget>[
              SizedBox(height: AppSpacing.sm),
              // The gear sits on its own line above the numbers, left. Over the
              // chips it would have to overlap one of them; beside them it would
              // make the three unequal, and equal width is what makes them read
              // as one rank (`screens.md` §1.1).
              Align(alignment: Alignment.centerLeft, child: SettingsButton()),
              SizedBox(height: AppSpacing.md),
              HomeStatsRow(),
              SizedBox(height: AppSpacing.md),
              HomeAccuracyBar(),
              // Expanded rather than two Spacers around a fixed card: the deck
              // keeps its 3:4 proportion but sizes itself to the height left over,
              // so on an SE it narrows instead of pushing the numbers off screen.
              Expanded(child: Center(child: _HomeEntry())),
            ],
          ),
        ),
      ),
    );
  }
}

/// The deck, or the congratulation that replaces it.
///
/// Its own `BlocSelector` rather than a flag from above: the choice is between two
/// widgets, and only this spot needs to know which.
class _HomeEntry extends StatelessWidget {
  const _HomeEntry();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<StatisticsBloc, StatisticsState, bool>(
      selector: (StatisticsState state) => state is StatisticsAllLearned,
      builder: (BuildContext context, bool isEverythingLearned) {
        // Not a disabled deck: in this state there is no deck in the tree at all.
        return isEverythingLearned
            ? const HomeAllLearnedPanel()
            : HomeDeck(onOpen: () => context.router.push(const StudyRoute()));
      },
    );
  }
}
