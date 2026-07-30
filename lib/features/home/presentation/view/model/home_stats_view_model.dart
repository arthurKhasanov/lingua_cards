import 'package:equatable/equatable.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/vocabulary_stats/vocabulary_stats.dart';

/// Which of the three numbers a chip shows.
///
/// Passed to a chip through its constructor — configuration, not data. The number
/// itself each chip reads from the bloc on its own.
enum HomeStatKind { learned, learning, bestStreak }

/// State → what the chips draw. Formatting only; the arithmetic happened in
/// `vocabulary` (rule 7).
final class HomeStatsViewModel extends Equatable {
  const HomeStatsViewModel({
    required this.learned,
    required this.learning,
    required this.bestStreak,
    required this.isFirstRun,
  });

  factory HomeStatsViewModel.of(VocabularyStats stats) {
    return HomeStatsViewModel(
      learned: stats.learned,
      learning: stats.learning,
      bestStreak: stats.bestStreak,
      isFirstRun: stats.isEmpty,
    );
  }

  final int learned;
  final int learning;
  final int bestStreak;

  /// All three numbers are zero.
  ///
  /// Drives the hint under the numbers and switches the roll-up off — counting up
  /// to zero animates nothing (`screens.md` §1.3). The zeros themselves are still
  /// shown: a dash or an empty chip would hide the honest answer (rule 3).
  final bool isFirstRun;

  int valueOf(HomeStatKind kind) => switch (kind) {
    HomeStatKind.learned => learned,
    HomeStatKind.learning => learning,
    HomeStatKind.bestStreak => bestStreak,
  };

  @override
  List<Object?> get props => [learned, learning, bestStreak, isFirstRun];
}
