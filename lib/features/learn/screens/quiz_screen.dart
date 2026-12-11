import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';

/// A short multiple-choice quiz made fresh by AutoLearn. One question per
/// screen; the answer and a one-line reason show as soon as you choose.
///
/// Pops with a follow-up question if the learner taps "Ask AutoLearn more".
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.topic, required this.level, required this.language});

  /// Empty means a mix of topics.
  final String topic;
  final String level;
  final String language;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  List<QuizQuestion>? _questions;
  Object? _error;
  int _index = 0;
  int? _picked;
  int _score = 0;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _questions = null;
      _error = null;
      _index = 0;
      _picked = null;
      _score = 0;
      _finished = false;
    });
    try {
      final q = await backend.learnQuiz(topic: widget.topic, level: widget.level, language: widget.language);
      if (mounted) setState(() => _questions = q);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _pick(int i) {
    final q = _questions![_index];
    if (_picked != null) return;
    setState(() {
      _picked = i;
      if (i == q.answerIndex) _score++;
    });
  }

  void _next() {
    if (_index + 1 >= _questions!.length) {
      setState(() => _finished = true);
    } else {
      setState(() {
        _index++;
        _picked = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(
              total: _questions?.length ?? 0,
              index: _finished ? (_questions?.length ?? 0) : _index,
              onClose: () => Navigator.pop(context),
            ),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (_error != null) {
      return Center(
        child: EmptyState(
          icon: Icons.quiz_outlined,
          title: 'No quiz right now',
          message: friendlyError(_error!),
          action: ElevatedButton(onPressed: _load, child: const Text('Try again')),
        ),
      );
    }
    final questions = _questions;
    if (questions == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: AppSpace.lg),
            Text('Writing your questions…', style: AppText.small),
          ],
        ),
      );
    }
    if (_finished) {
      return _Result(
        score: _score,
        total: questions.length,
        topic: widget.topic,
        onAgain: _load,
        onAsk: () => Navigator.pop(
          context,
          widget.topic.isEmpty ? 'Explain more about cars, batteries and the environment.' : 'Explain more about: ${widget.topic}',
        ),
        onDone: () => Navigator.pop(context),
      );
    }

    final q = questions[_index];
    final answered = _picked != null;
    final last = _index + 1 == questions.length;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpace.page, AppSpace.lg, AppSpace.page, AppSpace.lg),
            children: [
              Text(
                'Question ${_index + 1} of ${questions.length}',
                style: AppText.small.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.3),
              ),
              const SizedBox(height: AppSpace.md),
              Text(q.question, style: AppText.h2.copyWith(fontSize: 23, height: 1.25)),
              const SizedBox(height: AppSpace.xl),
              for (var i = 0; i < q.options.length; i++) ...[
                _Option(
                  letter: String.fromCharCode(65 + i),
                  text: q.options[i],
                  state: !answered
                      ? _OptionState.idle
                      : i == q.answerIndex
                          ? _OptionState.correct
                          : i == _picked
                              ? _OptionState.wrong
                              : _OptionState.dimmed,
                  onTap: () => _pick(i),
                ),
                const SizedBox(height: AppSpace.md),
              ],
              if (answered && q.explanation.isNotEmpty) ...[
                const SizedBox(height: AppSpace.xs),
                Container(
                  padding: const EdgeInsets.all(AppSpace.lg),
                  decoration: BoxDecoration(color: AppColors.canvas, borderRadius: BorderRadius.circular(AppRadius.surface)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _picked == q.answerIndex ? 'Correct' : 'Not quite',
                        style: AppText.title.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(q.explanation, style: AppText.body.copyWith(color: AppColors.ink)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.page, 0, AppSpace.page, AppSpace.lg),
          child: ElevatedButton(onPressed: answered ? _next : null, child: Text(last ? 'See my score' : 'Next')),
        ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.total, required this.index, required this.onClose});

  final int total;
  final int index;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.sm, AppSpace.sm, AppSpace.page, 0),
      child: Row(
        children: [
          IconButton(tooltip: 'Close', onPressed: onClose, icon: const Icon(Icons.close_rounded)),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Row(
              children: [
                for (var i = 0; i < (total == 0 ? 5 : total); i++)
                  Expanded(
                    child: Container(
                      height: 4,
                      margin: EdgeInsets.only(right: i == (total == 0 ? 5 : total) - 1 ? 0 : 5),
                      decoration: BoxDecoration(
                        color: i < index || (total > 0 && i == index && index < total) ? AppColors.ink : AppColors.line,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _OptionState { idle, correct, wrong, dimmed }

class _Option extends StatelessWidget {
  const _Option({required this.letter, required this.text, required this.state, required this.onTap});

  final String letter;
  final String text;
  final _OptionState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final correct = state == _OptionState.correct;
    final wrong = state == _OptionState.wrong;
    final dimmed = state == _OptionState.dimmed;
    final fg = correct ? Colors.white : AppColors.ink;

    return Opacity(
      opacity: dimmed ? 0.45 : 1,
      child: Material(
        color: correct ? AppColors.ink : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.surface - 4),
          side: BorderSide(color: wrong ? AppColors.alert : (correct ? AppColors.ink : AppColors.line), width: wrong ? 2 : 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: state == _OptionState.idle ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: correct ? AppColors.inkRaised : AppColors.canvas,
                  ),
                  child: Text(letter, style: AppText.small.copyWith(color: fg, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 14),
                Expanded(child: Text(text, style: AppText.title.copyWith(color: fg, fontWeight: FontWeight.w600))),
                if (correct) const Icon(Icons.check_circle_rounded, color: Colors.white),
                if (wrong) const Icon(Icons.cancel_rounded, color: AppColors.alert),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({
    required this.score,
    required this.total,
    required this.topic,
    required this.onAgain,
    required this.onAsk,
    required this.onDone,
  });

  final int score;
  final int total;
  final String topic;
  final VoidCallback onAgain;
  final VoidCallback onAsk;
  final VoidCallback onDone;

  String get _message {
    final share = total == 0 ? 0 : score / total;
    if (share == 1) return 'Perfect score. You really know your stuff.';
    if (share >= 0.8) return 'Excellent work. Almost flawless.';
    if (share >= 0.5) return 'Good effort. A little more practice and you\'ll ace it.';
    return 'A solid start. Ask AutoLearn to explain, then try again.';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.page, AppSpace.xl, AppSpace.page, AppSpace.lg),
      child: Column(
        children: [
          const Spacer(),
          Text('Your score', style: AppText.small.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.4)),
          const SizedBox(height: AppSpace.md),
          Text('$score/$total', style: AppText.figure.copyWith(fontSize: 76)),
          const SizedBox(height: AppSpace.lg),
          Text(_message, textAlign: TextAlign.center, style: AppText.body.copyWith(color: AppColors.muted, fontSize: 16)),
          const Spacer(),
          ElevatedButton(onPressed: onAgain, child: const Text('Try another quiz')),
          const SizedBox(height: AppSpace.md),
          OutlinedButton(onPressed: onAsk, child: const Text('Ask AutoLearn to explain')),
          const SizedBox(height: AppSpace.sm),
          TextButton(onPressed: onDone, child: const Text('Done')),
        ],
      ),
    );
  }
}
