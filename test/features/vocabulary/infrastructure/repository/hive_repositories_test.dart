import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:lingua_cards/core/error/result.dart';
import 'package:lingua_cards/core/storage/hive_boxes.dart';
import 'package:lingua_cards/features/vocabulary/application/repository/word_pool_repository.dart';
import 'package:lingua_cards/features/vocabulary/application/use_case/seed_vocabulary.dart';
import 'package:lingua_cards/features/vocabulary/domain/entity/word/word.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/answer_tally/answer_tally.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/streak/streak.dart';
import 'package:lingua_cards/features/vocabulary/domain/value_object/word_pool/word_pool.dart';
import 'package:lingua_cards/features/vocabulary/infrastructure/repository/hive_answer_tally_repository.dart';
import 'package:lingua_cards/features/vocabulary/infrastructure/repository/hive_streak_repository.dart';
import 'package:lingua_cards/features/vocabulary/infrastructure/repository/hive_word_pool_repository.dart';

import '../../fake/fake_repositories.dart';

List<Word> _dictionary(int count) {
  return List<Word>.generate(
    count,
    (int i) => Word(id: 'w-$i', word: 'word-$i', translation: 'перевод-$i'),
  );
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('lingua_cards_test');
    Hive.init(tempDir.path);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<HiveBoxes> openBoxes() => HiveBoxes.open();

  group('HiveWordPoolRepository', () {
    test('a saved snapshot is read back after reopening the box', () async {
      final HiveBoxes boxes = await openBoxes();
      final HiveWordPoolRepository repository = HiveWordPoolRepository(boxes);

      await repository.save(
        const PoolsSnapshot(
          wordIdsByPool: <WordPool, List<String>>{
            WordPool.unseen: <String>['w-2'],
            WordPool.learning: <String>['w-1'],
            WordPool.learned: <String>['w-0'],
          },
          progressByWordId: <String, int>{'w-0': 3, 'w-1': 1},
        ),
      );
      await repository.dispose();

      // A different instance over the same box: this is what a relaunch looks
      // like, and progress has to survive it.
      final HiveWordPoolRepository reopened = HiveWordPoolRepository(
        await openBoxes(),
      );
      final Result<PoolsSnapshot> result = await reopened.read();
      final PoolsSnapshot snapshot = (result as Ok<PoolsSnapshot>).value;

      expect(snapshot.idsIn(WordPool.learned), <String>['w-0']);
      expect(snapshot.idsIn(WordPool.learning), <String>['w-1']);
      expect(snapshot.idsIn(WordPool.unseen), <String>['w-2']);
      expect(snapshot.progressOf('w-0'), 3);
      expect(snapshot.progressOf('w-1'), 1);
      expect(snapshot.progressOf('unknown'), 0);

      await reopened.dispose();
    });

    test('every write reaches the stream home listens to', () async {
      final HiveWordPoolRepository repository = HiveWordPoolRepository(
        await openBoxes(),
      );
      final Future<PoolsSnapshot> emitted = repository.watch().first;

      await repository.save(
        const PoolsSnapshot(
          wordIdsByPool: <WordPool, List<String>>{
            WordPool.learned: <String>['w-0'],
          },
          progressByWordId: <String, int>{'w-0': 3},
        ),
      );

      // This is how home stays current without knowing that study exists.
      expect((await emitted).idsIn(WordPool.learned), <String>['w-0']);

      await repository.dispose();
    });

    test('an unavailable box degrades instead of throwing', () async {
      const HiveBoxes broken = HiveBoxes(pools: null, streak: null, answers: null, settings: null);
      final HiveWordPoolRepository repository = HiveWordPoolRepository(broken);

      final Result<PoolsSnapshot> read = await repository.read();
      final Result<void> written = await repository.save(
        const PoolsSnapshot.empty(),
      );

      expect(read, isA<Err<PoolsSnapshot>>());
      expect(written, isA<Err<void>>());

      await repository.dispose();
    });

    test('garbage in the box reads as empty, not as a crash', () async {
      final Box<dynamic> box = await Hive.openBox<dynamic>('pools');
      await box.putAll(<String, Object>{
        WordPool.unseen.name: 'not a list',
        HiveWordPoolRepository.progressKey: <String, Object>{
          'w-0': 'not an int',
        },
      });

      final HiveWordPoolRepository repository = HiveWordPoolRepository(
        await openBoxes(),
      );
      final Result<PoolsSnapshot> result = await repository.read();
      final PoolsSnapshot snapshot = (result as Ok<PoolsSnapshot>).value;

      expect(snapshot.idsIn(WordPool.unseen), isEmpty);
      expect(snapshot.progressOf('w-0'), 0);

      await repository.dispose();
    });
  });

  group('HiveAnswerTallyRepository', () {
    test('both counts survive a relaunch', () async {
      final HiveAnswerTallyRepository repository = HiveAnswerTallyRepository(
        await openBoxes(),
      );
      for (final bool isCorrect in <bool>[true, false, true, true]) {
        await repository.registerAnswer(isCorrect: isCorrect);
      }
      await repository.dispose();

      final HiveAnswerTallyRepository relaunched = HiveAnswerTallyRepository(
        await openBoxes(),
      );
      final Result<AnswerTally> after = await relaunched.read();

      // Accuracy on home is all-time, so a launch that forgot the counts would
      // reset the percentage to the last session's — a number that means nothing.
      expect((after as Ok<AnswerTally>).value, const AnswerTally(correct: 3, wrong: 1));
      expect(after.value.accuracyPercent, 75);

      await relaunched.dispose();
    });

    test('an unavailable box degrades to zeros instead of throwing', () async {
      const HiveBoxes broken = HiveBoxes(pools: null, streak: null, answers: null, settings: null);
      final HiveAnswerTallyRepository repository = HiveAnswerTallyRepository(
        broken,
      );

      final Result<AnswerTally> read = await repository.read();
      expect((read as Ok<AnswerTally>).value, const AnswerTally.empty());

      // The write fails, and that failure is returned rather than thrown: the
      // round goes on, the number is simply not remembered.
      final Result<AnswerTally> written = await repository.registerAnswer(
        isCorrect: true,
      );
      expect(written, isA<Err<AnswerTally>>());

      await repository.dispose();
    });
  });

  group('HiveStreakRepository', () {
    test(
      'both the record and the current streak survive a relaunch',
      () async {
        final HiveStreakRepository repository = HiveStreakRepository(
          await openBoxes(),
        );

        for (final bool isCorrect in <bool>[true, true, false, true]) {
          await repository.registerAnswer(isCorrect: isCorrect);
        }
        final Result<Streak> before = await repository.read();
        expect((before as Ok<Streak>).value, const Streak(current: 1, best: 2));
        await repository.dispose();

        final HiveStreakRepository relaunched = HiveStreakRepository(
          await openBoxes(),
        );
        final Result<Streak> after = await relaunched.read();

        // Revision 2026-07-30: the current streak is persisted too. Killing the
        // app used to drop a run of correct answers, and from the user's side that
        // is indistinguishable from a wrong answer they never gave.
        expect((after as Ok<Streak>).value, const Streak(current: 1, best: 2));

        await relaunched.dispose();
      },
    );

    test('the same instance keeps the current streak across reads', () async {
      // Standing in for leaving to home and coming back: the bloc is gone, the
      // repository is not.
      final HiveStreakRepository repository = HiveStreakRepository(
        await openBoxes(),
      );

      await repository.registerAnswer(isCorrect: true);
      await repository.registerAnswer(isCorrect: true);
      final Result<Streak> result = await repository.read();

      expect((result as Ok<Streak>).value.current, 2);

      await repository.dispose();
    });

    test('a reset survives a relaunch too', () async {
      // The half that is easy to forget. Persisting only growth would resurrect a
      // streak the user already broke — worse than losing it, because the number
      // would then be a lie rather than a loss.
      final HiveStreakRepository repository = HiveStreakRepository(
        await openBoxes(),
      );
      for (int i = 0; i < 4; i++) {
        await repository.registerAnswer(isCorrect: true);
      }
      await repository.registerAnswer(isCorrect: false);
      await repository.dispose();

      final HiveStreakRepository relaunched = HiveStreakRepository(
        await openBoxes(),
      );
      final Result<Streak> after = await relaunched.read();

      expect((after as Ok<Streak>).value, const Streak(current: 0, best: 4));

      await relaunched.dispose();
    });

    test('a stored current above the record is repaired on read', () async {
      // Only a corrupted box can produce this, and «the record is the maximum» is
      // cheaper to restore here than to explain to the user.
      final HiveBoxes boxes = await openBoxes();
      await boxes.streak!.putAll(<String, int>{
        HiveStreakRepository.currentKey: 7,
        HiveStreakRepository.bestKey: 3,
      });

      final HiveStreakRepository repository = HiveStreakRepository(boxes);
      final Result<Streak> read = await repository.read();

      expect((read as Ok<Streak>).value, const Streak(current: 7, best: 7));

      await repository.dispose();
    });

    test('the record is never lowered by a later, shorter streak', () async {
      final HiveStreakRepository repository = HiveStreakRepository(
        await openBoxes(),
      );

      for (int i = 0; i < 5; i++) {
        await repository.registerAnswer(isCorrect: true);
      }
      await repository.registerAnswer(isCorrect: false);
      await repository.registerAnswer(isCorrect: true);

      final Result<Streak> result = await repository.read();
      expect((result as Ok<Streak>).value, const Streak(current: 1, best: 5));

      await repository.dispose();
    });

    test('an unavailable box gives a zero record and keeps working', () async {
      const HiveBoxes broken = HiveBoxes(pools: null, streak: null, answers: null, settings: null);
      final HiveStreakRepository repository = HiveStreakRepository(broken);

      final Result<Streak> initial = await repository.read();
      expect((initial as Ok<Streak>).value, const Streak.initial());

      final Result<Streak> registered = await repository.registerAnswer(
        isCorrect: true,
      );
      // The write failed, but the streak still moved for this session.
      expect(registered, isA<Err<Streak>>());
      final Result<Streak> current = await repository.read();
      expect((current as Ok<Streak>).value.current, 1);

      await repository.dispose();
    });
  });

  group('SeedVocabulary', () {
    test('a first launch puts every word into the unseen pool', () async {
      final FakeWordPoolRepository pools = FakeWordPoolRepository();
      final SeedVocabulary seed = SeedVocabulary(
        wordSource: FakeWordSourceRepository(_dictionary(50)),
        pools: pools,
      );

      await seed();

      expect(pools.snapshot.idsIn(WordPool.unseen), hasLength(50));

      pools.dispose();
    });

    test('a second run changes nothing', () async {
      final FakeWordPoolRepository pools = FakeWordPoolRepository();
      final SeedVocabulary seed = SeedVocabulary(
        wordSource: FakeWordSourceRepository(_dictionary(50)),
        pools: pools,
      );

      await seed();
      await seed();

      // Idempotent, which is why it can run on every launch and needs no version
      // counter to stay honest.
      expect(pools.saves, hasLength(1));
      expect(pools.snapshot.idsIn(WordPool.unseen), hasLength(50));

      pools.dispose();
    });

    test(
      'a grown dictionary adds only the new words and keeps progress',
      () async {
        final FakeWordPoolRepository pools = FakeWordPoolRepository(
          pools: <WordPool, List<String>>{
            WordPool.learned: const <String>['w-0'],
            WordPool.learning: const <String>['w-1'],
            WordPool.unseen: const <String>['w-2'],
          },
          progress: const <String, int>{'w-0': 3, 'w-1': 2},
        );
        final SeedVocabulary seed = SeedVocabulary(
          wordSource: FakeWordSourceRepository(_dictionary(5)),
          pools: pools,
        );

        await seed();

        expect(pools.snapshot.idsIn(WordPool.unseen), <String>[
          'w-2',
          'w-3',
          'w-4',
        ]);
        expect(pools.snapshot.idsIn(WordPool.learned), <String>['w-0']);
        // The whole reason ids are never regenerated.
        expect(pools.snapshot.progressOf('w-0'), 3);
        expect(pools.snapshot.progressOf('w-1'), 2);

        pools.dispose();
      },
    );
  });
}
