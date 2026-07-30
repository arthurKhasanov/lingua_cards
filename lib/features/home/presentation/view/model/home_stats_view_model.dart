import 'package:equatable/equatable.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/vocabulary_stats/vocabulary_stats.dart';

/// Which number a chip shows.
///
/// Passed to a chip through its constructor — configuration, not data. The number
/// itself each chip reads from the bloc on its own.
enum HomeStatKind { learned, currentStreak, bestStreak }

/// State → what the chips draw. Formatting only; the arithmetic happened in
/// `vocabulary` (rule 7).
final class HomeStatsViewModel extends Equatable {
  const HomeStatsViewModel({
    required this.learned,
    required this.currentStreak,
    required this.bestStreak,
    required this.correct,
    required this.wrong,
    required this.accuracyPercent,
    required this.learnedOfTotal,
    required this.accuracyFraction,
    required this.hasAnswers,
    required this.isFirstRun,
  });

  factory HomeStatsViewModel.of(VocabularyStats stats) {
    return HomeStatsViewModel(
      learned: stats.learned,
      currentStreak: stats.currentStreak,
      bestStreak: stats.bestStreak,
      correct: stats.correct,
      wrong: stats.wrong,
      accuracyPercent: stats.accuracyPercent,
      learnedOfTotal: stats.total,
      accuracyFraction: stats.accuracyFraction,
      hasAnswers: stats.answered > 0,
      isFirstRun: stats.isEmpty,
    );
  }

  final int learned;
  final int currentStreak;
  final int bestStreak;

  /// Answers given, all-time, split by outcome — `product_spec.md` §5.1.
  final int correct;
  final int wrong;

  /// Derived in the domain, never here: a percentage computed in the view could
  /// disagree with the two counts printed beside it.
  final int accuracyPercent;

  /// Size of the dictionary.
  final int learnedOfTotal;

  /// 0..1, the share of the bar the correct answers take.
  final double accuracyFraction;

  /// Whether a single answer has been given. Without one the bar has no ratio to
  /// show, and painting it all-wrong would accuse the user of nothing.
  final bool hasAnswers;

  /// Nothing has happened yet.
  ///
  /// Still asks the domain, which counts words in progress as well — a user who
  /// has answered only wrongly has learned nothing and holds no record, and the
  /// first-run hint would be a lie to them.
  ///
  /// Drives the hint under the numbers and switches the roll-up off — counting up
  /// to zero animates nothing (`screens.md` §1.3). The zeros themselves are still
  /// shown: a dash or an empty chip would hide the honest answer (rule 3).
  final bool isFirstRun;

  int valueOf(HomeStatKind kind) => switch (kind) {
    HomeStatKind.learned => learned,
    HomeStatKind.currentStreak => currentStreak,
    HomeStatKind.bestStreak => bestStreak,
  };

  @override
  List<Object?> get props => [
    learned,
    currentStreak,
    bestStreak,
    correct,
    wrong,
    learnedOfTotal,
    isFirstRun,
  ];
}
