import 'package:equatable/equatable.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/answer/answer.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/study_card/study_card.dart';

/// Ten cards, one per word, plus the answers given so far.
///
/// A word never repeats inside a round, which is what makes learning a word
/// faster than three rounds impossible.
///
/// Not persisted: killing the app mid-round loses the round and nothing else —
/// progress, pools and the record are written after every answer.
final class Round extends Equatable {
  const Round({required this.cards, this.answers = const <Answer>[]});

  /// Cards per full round.
  ///
  /// A round is shorter only when the unseen pool ran out; see `round_builder`.
  static const int size = 10;

  final List<StudyCard> cards;

  /// Answers in the order they were given. Its length **is** the position: there
  /// is no separate index to keep in sync.
  final List<Answer> answers;

  /// Index of the card being shown, or [cards].length when the round is over.
  int get position => answers.length;

  bool get isFinished => answers.length >= cards.length;

  StudyCard? get currentCard => isFinished ? null : cards[position];

  int get correctCount => answers.where((Answer a) => a.isCorrect).length;

  /// Accuracy in whole percent, 0 on an empty round.
  int get accuracyPercent {
    if (answers.isEmpty) {
      return 0;
    }
    return (correctCount * 100 / answers.length).round();
  }

  Round withAnswer(Answer answer) {
    return Round(cards: cards, answers: <Answer>[...answers, answer]);
  }

  @override
  List<Object?> get props => [cards, answers];
}
