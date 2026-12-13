import 'dart:math';
 
import 'package:flutter/material.dart';
 
void main() => runApp(const PatternPuzzleApp());
 
// ============================================================
// DATA: difficulty levels, best scores, puzzle model
// ============================================================
 
enum Difficulty { easy, medium, hard }
 
extension DifficultyInfo on Difficulty {
  String get label => switch (this) {
        Difficulty.easy => 'Easy',
        Difficulty.medium => 'Medium',
        Difficulty.hard => 'Hard',
      };
 
  String get description => switch (this) {
        Difficulty.easy => 'Shape patterns and simple counting',
        Difficulty.medium => 'Bigger jumps and longer patterns',
        Difficulty.hard => 'Doubling, squares and tricky rules',
      };
 
  Color get color => switch (this) {
        Difficulty.easy => Colors.green,
        Difficulty.medium => Colors.orange,
        Difficulty.hard => Colors.red,
      };
 
  IconData get icon => switch (this) {
        Difficulty.easy => Icons.sentiment_satisfied_alt,
        Difficulty.medium => Icons.trending_up,
        Difficulty.hard => Icons.local_fire_department,
      };
}
 
/// Best score per level (kept in memory while the app is open).
final Map<Difficulty, ValueNotifier<int>> bestScores = {
  for (final d in Difficulty.values) d: ValueNotifier<int>(0),
};
 
class Puzzle {
  const Puzzle({
    required this.shown,
    required this.options,
    required this.answer,
    required this.explanation,
  });
 
  final List<String> shown; // last item is '?'
  final List<String> options; // 4 choices
  final String answer;
  final String explanation;
}
 
// Shapes are drawn with built-in Flutter icons, so they work offline.
const Map<String, (IconData, Color)> shapeTokens = {
  'star': (Icons.star, Colors.amber),
  'heart': (Icons.favorite, Colors.redAccent),
  'circle': (Icons.circle, Colors.blue),
  'square': (Icons.square, Colors.green),
  'triangle': (Icons.change_history, Colors.deepPurple),
  'moon': (Icons.dark_mode, Colors.indigo),
  'bolt': (Icons.bolt, Colors.orange),
  'flower': (Icons.local_florist, Colors.pink),
};
 
// ============================================================
// PUZZLE GENERATOR: every puzzle is created by code
// ============================================================
 
class PuzzleGenerator {
  PuzzleGenerator() : _rng = Random();
 
  final Random _rng;
 
  Puzzle generate(Difficulty d) {
    switch (d) {
      case Difficulty.easy:
        return _rng.nextBool() ? _shapePuzzle(2) : _arithmetic(easy: true);
      case Difficulty.medium:
        final pick = _rng.nextInt(3);
        if (pick == 0) return _shapePuzzle(3);
        if (pick == 1) return _arithmetic(easy: false);
        return _alternating();
      case Difficulty.hard:
        final pick = _rng.nextInt(4);
        if (pick == 0) return _geometric();
        if (pick == 1) return _squares();
        if (pick == 2) return _fibonacci();
        return _alternating();
    }
  }
 
  // ---- Shape patterns: star, heart, star, heart, star, ? ----
  Puzzle _shapePuzzle(int unitLength) {
    final pool = shapeTokens.keys.toList()..shuffle(_rng);
    final unit = pool.take(unitLength).toList();
    final full = List<String>.generate(6, (i) => unit[i % unitLength]);
    final answer = full[5];
    final distractors = pool.where((t) => t != answer).take(3);
    final options = [answer, ...distractors]..shuffle(_rng);
    return Puzzle(
      shown: [...full.take(5), '?'],
      options: options,
      answer: answer,
      explanation:
          'The same $unitLength shape${unitLength > 1 ? 's' : ''} repeat again and again, so the next one is the $answer.',
    );
  }
 
  // ---- Counting patterns: +3 each time, or -7 each time ----
  Puzzle _arithmetic({required bool easy}) {
    int delta;
    int start;
    if (easy) {
      delta = const [1, 2, 3, 5, 10][_rng.nextInt(5)];
      start = 1 + _rng.nextInt(10);
    } else {
      final size = 4 + _rng.nextInt(9); // 4..12
      final goingUp = _rng.nextBool();
      delta = goingUp ? size : -size;
      start = goingUp ? 1 + _rng.nextInt(30) : 5 * size + 1 + _rng.nextInt(20);
    }
    final full = List<int>.generate(6, (i) => start + i * delta);
    final rule = delta > 0
        ? 'Each number goes up by $delta.'
        : 'Each number goes down by ${-delta}.';
    return _numberPuzzle(full, rule);
  }
 
  // ---- Alternating jumps: +2, +5, +2, +5 ... ----
  Puzzle _alternating() {
    final a = 2 + _rng.nextInt(5); // 2..6
    var b = 1 + _rng.nextInt(4); // 1..4
    if (b == a) b = a + 1;
    final start = 1 + _rng.nextInt(10);
    final full = <int>[start];
    for (var i = 1; i < 6; i++) {
      full.add(full.last + (i.isOdd ? a : b));
    }
    return _numberPuzzle(
      full,
      'The jumps take turns: +$a, +$b, +$a, +$b, and then +$a again.',
    );
  }
 
  // ---- Doubling or tripling ----
  Puzzle _geometric() {
    final ratio = 2 + _rng.nextInt(2); // 2 or 3
    final start = 1 + _rng.nextInt(2); // 1 or 2
    final full = <int>[start];
    for (var i = 1; i < 6; i++) {
      full.add(full.last * ratio);
    }
    final word = ratio == 2 ? 'doubled' : 'tripled';
    return _numberPuzzle(full, 'Each number is $word (multiplied by $ratio).');
  }
 
  // ---- Square numbers ----
  Puzzle _squares() {
    final n0 = 1 + _rng.nextInt(4); // 1..4
    final full = List<int>.generate(6, (i) => (n0 + i) * (n0 + i));
    final last = n0 + 5;
    return _numberPuzzle(
      full,
      'These are square numbers: $n0×$n0, ${n0 + 1}×${n0 + 1}, and so on. Next is $last×$last.',
    );
  }
 
  // ---- Add the two numbers before ----
  Puzzle _fibonacci() {
    final a = 1 + _rng.nextInt(3);
    final b = 1 + _rng.nextInt(3);
    final full = <int>[a, b];
    for (var i = 2; i < 6; i++) {
      full.add(full[i - 1] + full[i - 2]);
    }
    return _numberPuzzle(
      full,
      'Each number is the sum of the two numbers before it.',
    );
  }
 
  // ---- Shared helper: turn 6 numbers into a puzzle ----
  Puzzle _numberPuzzle(List<int> full, String explanation) {
    final answerValue = full.last;
    final spread = max(4, answerValue ~/ 4);
    final choices = <int>{answerValue};
    while (choices.length < 4) {
      final offset = _rng.nextInt(2 * spread + 1) - spread;
      final candidate = answerValue + offset;
      if (offset != 0 && candidate > 0) choices.add(candidate);
    }
    final options = choices.map((v) => '$v').toList()..shuffle(_rng);
    return Puzzle(
      shown: [...full.take(5).map((v) => '$v'), '?'],
      options: options,
      answer: '$answerValue',
      explanation: explanation,
    );
  }
}
 
// ============================================================
// APP + HOME SCREEN
// ============================================================
 
class PatternPuzzleApp extends StatelessWidget {
  const PatternPuzzleApp({super.key});
 
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pattern Puzzle',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      home: const HomePage(),
    );
  }
}
 
class HomePage extends StatelessWidget {
  const HomePage({super.key});
 
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.extension,
                      size: 80, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 8),
                  Text('Pattern Puzzle',
                      style: text.headlineLarge
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Find the rule. Pick what comes next!',
                      textAlign: TextAlign.center, style: text.titleMedium),
                  const SizedBox(height: 32),
                  for (final d in Difficulty.values) ...[
                    _LevelCard(difficulty: d),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
 
class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.difficulty});
 
  final Difficulty difficulty;
 
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
              builder: (_) => GamePage(difficulty: difficulty)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: difficulty.color,
                child: Icon(difficulty.icon, color: Colors.white),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(difficulty.label, style: text.titleLarge),
                    Text(difficulty.description),
                  ],
                ),
              ),
              ValueListenableBuilder<int>(
                valueListenable: bestScores[difficulty]!,
                builder: (context, best, _) => Column(
                  children: [
                    const Text('Best', style: TextStyle(fontSize: 12)),
                    Text('$best', style: text.titleLarge),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
 
// ============================================================
// SMALL REUSABLE WIDGET: draws a shape icon or a number
// ============================================================
 
class ItemView extends StatelessWidget {
  const ItemView({super.key, required this.token, this.size = 32});
 
  final String token;
  final double size;
 
  @override
  Widget build(BuildContext context) {
    final shape = shapeTokens[token];
    if (shape != null) {
      return Icon(shape.$1, size: size, color: shape.$2);
    }
    return Text(
      token,
      style: TextStyle(fontSize: size, fontWeight: FontWeight.bold),
    );
  }
}
 
// ============================================================
// GAME SCREEN
// ============================================================
 
class GamePage extends StatefulWidget {
  const GamePage({super.key, required this.difficulty});
 
  final Difficulty difficulty;
 
  @override
  State<GamePage> createState() => _GamePageState();
}
 
class _GamePageState extends State<GamePage> {
  static const int totalQuestions = 10;
 
  final PuzzleGenerator _generator = PuzzleGenerator();
  late Puzzle _puzzle;
  int _index = 0;
  int _score = 0;
  int _streak = 0;
  int _correct = 0;
  int _lastPoints = 0;
  String? _selected;
 
  bool get _answered => _selected != null;
 
  @override
  void initState() {
    super.initState();
    _puzzle = _generator.generate(widget.difficulty);
  }
 
  void _choose(String option) {
    if (_answered) return;
    final isRight = option == _puzzle.answer;
    setState(() {
      _selected = option;
      if (isRight) {
        _streak++;
        _correct++;
        // 10 points, +5 for each answer in a row, up to 30 per question.
        _lastPoints = min(10 + 5 * (_streak - 1), 30);
        _score += _lastPoints;
      } else {
        _streak = 0;
        _lastPoints = 0;
      }
    });
  }
 
  void _next() {
    if (_index + 1 >= totalQuestions) {
      final best = bestScores[widget.difficulty]!;
      if (_score > best.value) best.value = _score;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ResultPage(
            difficulty: widget.difficulty,
            score: _score,
            correct: _correct,
            total: totalQuestions,
          ),
        ),
      );
      return;
    }
    setState(() {
      _index++;
      _puzzle = _generator.generate(widget.difficulty);
      _selected = null;
    });
  }
 
  Widget _sequenceTile(String token) {
    final scheme = Theme.of(context).colorScheme;
    final isQuestion = token == '?';
    final isRight = _selected == _puzzle.answer;
 
    Color fill = scheme.surfaceContainerHighest;
    Color border = Colors.transparent;
    String shownToken = token;
 
    if (isQuestion) {
      fill = scheme.primaryContainer;
      border = scheme.primary;
      if (_answered) {
        shownToken = _puzzle.answer;
        final c = isRight ? Colors.green : Colors.red;
        fill = c.withValues(alpha: 0.15);
        border = c;
      }
    }
 
    return Container(
      width: 50,
      height: 56,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border, width: 2),
      ),
      child: Center(child: ItemView(token: shownToken, size: 26)),
    );
  }
 
  Widget _optionTile(String option) {
    final scheme = Theme.of(context).colorScheme;
    Color border = scheme.outlineVariant;
    Color fill = scheme.surface;
    if (_answered) {
      if (option == _puzzle.answer) {
        border = Colors.green;
        fill = Colors.green.withValues(alpha: 0.15);
      } else if (option == _selected) {
        border = Colors.red;
        fill = Colors.red.withValues(alpha: 0.15);
      }
    }
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _choose(option),
      child: Ink(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border, width: 2),
        ),
        child: Center(child: ItemView(token: option, size: 36)),
      ),
    );
  }
 
  Widget _feedbackCard() {
    final isRight = _selected == _puzzle.answer;
    final color = isRight ? Colors.green : Colors.red;
    final title = isRight
        ? 'Correct! +$_lastPoints points'
        : 'Not quite. Look at the green answer.';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(isRight ? Icons.check_circle : Icons.cancel, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(_puzzle.explanation),
        ],
      ),
    );
  }
 
  @override
  Widget build(BuildContext context) {
    final isLast = _index + 1 >= totalQuestions;
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.difficulty.label} level'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text('Score: $_score',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Question ${_index + 1} of $totalQuestions'),
                    if (_streak >= 2)
                      Row(
                        children: [
                          const Icon(Icons.local_fire_department,
                              color: Colors.orange, size: 20),
                          Text(' $_streak in a row!'),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: (_index + (_answered ? 1 : 0)) / totalQuestions,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                ),
                const SizedBox(height: 28),
                Text('What comes next?',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [for (final t in _puzzle.shown) _sequenceTile(t)],
                ),
                const SizedBox(height: 28),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 2.2,
                  children: [for (final o in _puzzle.options) _optionTile(o)],
                ),
                const SizedBox(height: 20),
                if (_answered) ...[
                  _feedbackCard(),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _next,
                    icon: Icon(isLast ? Icons.flag : Icons.arrow_forward),
                    label: Text(isLast ? 'See result' : 'Next question'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
 
// ============================================================
// RESULT SCREEN
// ============================================================
 
class ResultPage extends StatelessWidget {
  const ResultPage({
    super.key,
    required this.difficulty,
    required this.score,
    required this.correct,
    required this.total,
  });
 
  final Difficulty difficulty;
  final int score;
  final int correct;
  final int total;
 
  int get stars => correct >= 9
      ? 3
      : correct >= 6
          ? 2
          : correct >= 3
              ? 1
              : 0;
 
  String get message => switch (stars) {
        3 => 'Amazing! You are a pattern master!',
        2 => 'Great job! Keep practising.',
        1 => 'Good try! You can do even better.',
        _ => 'Keep going. Every pattern gets easier!',
      };
 
  void _play(BuildContext context, Difficulty level) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => GamePage(difficulty: level)),
    );
  }
 
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hasNext = difficulty != Difficulty.hard;
    final nextLevel = hasNext ? Difficulty.values[difficulty.index + 1] : null;
 
    return Scaffold(
      appBar: AppBar(
        title: Text('${difficulty.label} level result'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 3; i++)
                        Icon(
                          i < stars ? Icons.star : Icons.star_border,
                          size: 60,
                          color: Colors.amber,
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(message,
                      textAlign: TextAlign.center, style: text.headlineSmall),
                  const SizedBox(height: 24),
                  Text('$score',
                      style: text.displayLarge
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const Text('points'),
                  const SizedBox(height: 8),
                  Text('$correct out of $total correct',
                      style: text.titleMedium),
                  const SizedBox(height: 32),
                  FilledButton.icon(
                    onPressed: () => _play(context, difficulty),
                    icon: const Icon(Icons.replay),
                    label: const Text('Play again'),
                  ),
                  if (nextLevel != null) ...[
                    const SizedBox(height: 12),
                    FilledButton.tonalIcon(
                      onPressed: () => _play(context, nextLevel),
                      icon: const Icon(Icons.arrow_forward),
                      label: Text('Try ${nextLevel.label} level'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.of(context).popUntil((r) => r.isFirst),
                    icon: const Icon(Icons.home),
                    label: const Text('Choose level'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
