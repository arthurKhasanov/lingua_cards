part of 'statistics_bloc.dart';

/// Data common to every state lives in the base class, so a widget reads
/// `state.stats` without switching on the type.
sealed class StatisticsState extends Equatable {
  const StatisticsState({required this.stats});

  final VocabularyStats stats;

  @override
  List<Object?> get props => [stats];
}

/// Before the first value arrives. Not a loading state in the UI sense: reading
/// two local boxes takes no visible time, and `product_spec.md` §6.4 forbids
/// spinners here.
final class StatisticsInitial extends StatisticsState {
  const StatisticsInitial() : super(stats: const VocabularyStats.empty());
}

/// Numbers on screen, deck available.
final class StatisticsLoaded extends StatisticsState {
  const StatisticsLoaded({required super.stats});
}

/// Every word is learned. A separate state rather than a flag: the deck is not
/// disabled here, it is absent — offering what cannot be done is worse than
/// offering nothing (`screens.md` §1.3).
final class StatisticsAllLearned extends StatisticsState {
  const StatisticsAllLearned({required super.stats});
}
