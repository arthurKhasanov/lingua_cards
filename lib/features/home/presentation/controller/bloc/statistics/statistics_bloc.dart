import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:lingua_cards/features/vocabulary/application/use_case/watch_stats.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/vocabulary_stats/vocabulary_stats.dart';

part 'statistics_event.dart';
part 'statistics_state.dart';

/// Named after what it manages, not after the screen it happens to serve
/// (`architecture.md` §5). A future progress screen watches the same numbers.
///
/// It computes nothing: `WatchStats` hands it three ready numbers. Anything more
/// than choosing a state here would be domain logic leaking into presentation.
@injectable
class StatisticsBloc extends Bloc<StatisticsEvent, StatisticsState> {
  StatisticsBloc({required WatchStats watchStats})
    : _watchStats = watchStats,
      super(const StatisticsInitial()) {
    // droppable: coming back from a round re-enters the screen and fires Started
    // again. A second subscription would double every update.
    on<StatisticsStarted>(_onStarted, transformer: droppable());
  }

  final WatchStats _watchStats;

  Future<void> _onStarted(
    StatisticsStarted event,
    Emitter<StatisticsState> emit,
  ) {
    return emit.forEach<VocabularyStats>(_watchStats(), onData: _stateFor);
  }

  /// Picks a state. The *question* «всё ли выучено» is answered by the domain —
  /// the bloc only chooses which widgets that answer maps to. A comparison with a
  /// literal 50 here would break silently on a 51st word.
  StatisticsState _stateFor(VocabularyStats stats) {
    if (stats.isEverythingLearned) {
      return StatisticsAllLearned(stats: stats);
    }
    return StatisticsLoaded(stats: stats);
  }
}
