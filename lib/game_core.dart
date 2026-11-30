import 'dart:math';

enum Difficulty { easy, medium, challenge }

extension DifficultyInfo on Difficulty {
  String get id => name;
  String get label => switch (this) {
        Difficulty.easy => 'সহজ • ২–৪ বছর',
        Difficulty.medium => 'মাঝারি • ৫–৬ বছর',
        Difficulty.challenge => 'চ্যালেঞ্জ • ৭–৮ বছর',
      };
  int get rounds => switch (this) {
        Difficulty.easy => 5,
        Difficulty.medium => 8,
        Difficulty.challenge => 10,
      };
  int get maxNumber => switch (this) {
        Difficulty.easy => 10,
        Difficulty.medium => 50,
        Difficulty.challenge => 100,
      };
  int get choiceCount => switch (this) {
        Difficulty.easy => 3,
        Difficulty.medium => 4,
        Difficulty.challenge => 6,
      };
}

int quizRoundCount(Difficulty difficulty) => switch (difficulty) {
      Difficulty.easy => 10,
      Difficulty.medium => 15,
      Difficulty.challenge => 20,
    };

class QuestionDeck<T> {
  QuestionDeck(Iterable<T> values, {Random? random})
      : _source = List<T>.unmodifiable(values),
        _random = random ?? Random() {
    if (_source.length < 2) {
      throw ArgumentError('A question deck needs at least two items.');
    }
    _refill();
  }

  final List<T> _source;
  final Random _random;
  final List<T> _remaining = [];
  T? _previous;

  T next() {
    if (_remaining.isEmpty) _refill();
    final value = _remaining.removeLast();
    _previous = value;
    return value;
  }

  List<T> takeUnique(int count) {
    if (count > _source.length) {
      throw ArgumentError(
          'Requested $count unique items from ${_source.length}.');
    }
    final values = [..._source]..shuffle(_random);
    return values.take(count).toList(growable: false);
  }

  void _refill() {
    _remaining
      ..clear()
      ..addAll(_source)
      ..shuffle(_random);
    if (_previous != null &&
        _remaining.length > 1 &&
        _remaining.last == _previous) {
      final swap = _remaining.length - 2;
      final value = _remaining[swap];
      _remaining[swap] = _remaining.last;
      _remaining[_remaining.length - 1] = value;
    }
  }
}

class GameResult {
  const GameResult({
    required this.gameId,
    required this.difficulty,
    required this.rounds,
    required this.correct,
    required this.score,
    required this.earnedStars,
    required this.xp,
  });

  final String gameId;
  final Difficulty difficulty;
  final int rounds, correct, score, earnedStars, xp;
}

String banglaNumber(int value) {
  const digits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
  return value.toString().split('').map((d) => digits[int.parse(d)]).join();
}

List<int> answerChoices(int answer, int max, int count, Random random) {
  final values = <int>{answer};
  while (values.length < count) {
    final spread = max <= 10
        ? 3
        : max <= 50
            ? 8
            : 15;
    final candidate =
        (answer + random.nextInt(spread * 2 + 1) - spread).clamp(0, max);
    values.add(candidate);
  }
  final result = values.toList()..shuffle(random);
  return result;
}
