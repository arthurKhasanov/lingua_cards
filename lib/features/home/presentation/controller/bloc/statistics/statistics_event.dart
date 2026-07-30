part of 'statistics_bloc.dart';

sealed class StatisticsEvent extends Equatable {
  const StatisticsEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

/// Subscribes to the numbers. Fired by the page, and fired again on every return
/// from a round — see the `droppable()` transformer in the bloc.
final class StatisticsStarted extends StatisticsEvent {
  const StatisticsStarted();
}
