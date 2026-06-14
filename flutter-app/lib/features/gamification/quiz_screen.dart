import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/providers/visit_provider.dart';
import '../exhibits/providers/exhibit_provider.dart';

// ---------------------------------------------------------------------------
// Data model
// ---------------------------------------------------------------------------
class QuizQuestion {
  final String       question;
  final List<String> options;
  final int          correctIndex;
  final String       explanation;

  const QuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });
}

// ---------------------------------------------------------------------------
// Fallback question bank (populated from exhibit.quizData in production)
// ---------------------------------------------------------------------------
const List<QuizQuestion> _defaultQuestions = [
  QuizQuestion(
    question:     'Approximately how old is this artifact?',
    options:      ['500 years', '2,000 years', '5,000 years', '10,000 years'],
    correctIndex: 2,
    explanation:  'This artifact dates back approximately 5,000 years to the early Bronze Age.',
  ),
  QuizQuestion(
    question:     'Which civilisation created this object?',
    options:      ['Ancient Egypt', 'Ancient Rome', 'Ancient Greece', 'Mesopotamia'],
    correctIndex: 0,
    explanation:  'This piece is characteristic of Ancient Egyptian craftsmanship from the Middle Kingdom period.',
  ),
  QuizQuestion(
    question:     'What material was primarily used?',
    options:      ['Bronze', 'Gold', 'Limestone', 'Obsidian'],
    correctIndex: 2,
    explanation:  'Limestone was the most accessible material in the Nile region and was widely used for sculpture.',
  ),
];

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------
class QuizScreen extends ConsumerStatefulWidget {
  final String exhibitId;
  const QuizScreen({super.key, required this.exhibitId});

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progressCtrl;

  List<QuizQuestion> _questions = [];
  int  _currentQ   = 0;
  int  _score      = 0;
  int? _selectedIdx;
  bool _answered   = false;
  bool _completed  = false;

  @override
  void initState() {
    super.initState();
    _progressCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _progressCtrl.forward();
    _loadQuestions();
  }

  @override
  void dispose() {
    _progressCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadQuestions() async {
    // In production: read exhibit.quizData and deserialise into QuizQuestion list.
    final exhibit = await ref.read(exhibitByIdProvider(widget.exhibitId).future);
    final raw     = exhibit?.quizData;

    if (raw != null && raw['questions'] is List) {
      final list = (raw['questions'] as List).cast<Map<String, dynamic>>();
      setState(() {
        _questions = list.map((q) => QuizQuestion(
          question:     q['question'] as String,
          options:      (q['options'] as List).cast<String>(),
          correctIndex: q['correctIndex'] as int,
          explanation:  q['explanation'] as String,
        )).toList();
      });
    } else {
      setState(() => _questions = _defaultQuestions);
    }
  }

  void _selectAnswer(int idx) {
    if (_answered || _questions.isEmpty) return;
    setState(() {
      _selectedIdx = idx;
      _answered    = true;
      if (idx == _questions[_currentQ].correctIndex) _score++;
    });
  }

  void _next() {
    if (_currentQ < _questions.length - 1) {
      setState(() {
        _currentQ++;
        _selectedIdx = null;
        _answered    = false;
      });
      _progressCtrl
        ..reset()
        ..forward();
    } else {
      setState(() => _completed = true);
      ref.read(visitProvider.notifier).logInteraction(
        exhibitId: widget.exhibitId,
        type:      'quiz_completed',
      );
    }
  }

  // ── Build ────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_questions.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_completed) return _buildResults(context);

    final q   = _questions[_currentQ];
    final pct = (_currentQ + 1) / _questions.length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Quiz · ${_currentQ + 1} / ${_questions.length}'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: AnimatedBuilder(
            animation: _progressCtrl,
            builder:   (_, __) => LinearProgressIndicator(
              value:           pct * _progressCtrl.value,
              backgroundColor: Colors.grey.shade200,
              valueColor:      AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Question number badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color:        AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Question ${_currentQ + 1}',
                style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Question text
            Text(q.question, style: Theme.of(context).textTheme.headlineMedium)
              .animate().fadeIn(duration: 300.ms).slideX(begin: 0.08),
            const SizedBox(height: 28),

            // Answer options
            ...List.generate(q.options.length, (i) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _AnswerOption(
                label: String.fromCharCode(65 + i), // A B C D
                text:  q.options[i],
                state: _optionState(i, q.correctIndex),
                onTap: () => _selectAnswer(i),
              ).animate().fadeIn(delay: (80 + i * 60).ms).slideX(begin: 0.06),
            )),

            // Explanation + next button
            if (_answered) ...[
              const SizedBox(height: 18),
              _ExplanationCard(
                correct:     _selectedIdx == q.correctIndex,
                explanation: q.explanation,
              ).animate().fadeIn(duration: 350.ms),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _next,
                  child: Text(_currentQ < _questions.length - 1
                    ? 'Next Question →'
                    : 'See Results'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  _OptionState _optionState(int i, int correctIdx) {
    if (!_answered) return _OptionState.neutral;
    if (i == correctIdx)  return _OptionState.correct;
    if (i == _selectedIdx) return _OptionState.wrong;
    return _OptionState.neutral;
  }

  // ── Results screen ───────────────────────────────────────────
  Widget _buildResults(BuildContext context) {
    final pct   = (_score / _questions.length * 100).round();
    final emoji = pct >= 80 ? '🏆' : pct >= 60 ? '⭐' : '📚';
    final msg   = pct >= 80
      ? 'Excellent work!'
      : pct >= 60 ? 'Good effort!'
      : 'Keep exploring!';

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 72))
                .animate().scale(duration: 600.ms, curve: Curves.elasticOut),
              const SizedBox(height: 20),
              Text('$pct%',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  color: AppColors.primary, fontWeight: FontWeight.w700))
                .animate().fadeIn(delay: 200.ms),
              const SizedBox(height: 8),
              Text('$_score of ${_questions.length} correct',
                style: Theme.of(context).textTheme.titleMedium)
                .animate().fadeIn(delay: 300.ms),
              const SizedBox(height: 6),
              Text(msg,
                style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.primary))
                .animate().fadeIn(delay: 350.ms),
              const SizedBox(height: 40),

              // Score bar
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value:           pct / 100,
                  minHeight:       10,
                  backgroundColor: Colors.grey.shade200,
                  valueColor:      AlwaysStoppedAnimation<Color>(
                    pct >= 80 ? Colors.green
                      : pct >= 60 ? AppColors.accent
                      : AppColors.primary),
                ),
              ).animate().fadeIn(delay: 400.ms),
              const SizedBox(height: 40),

              FilledButton.icon(
                onPressed: () => context.pop(),
                icon:  const Icon(Icons.arrow_back_rounded),
                label: const Text('Back to Exhibit'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52)),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => context.go('/home'),
                icon:  const Icon(Icons.explore_rounded),
                label: const Text('Explore More Exhibits'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sub-widgets
// ---------------------------------------------------------------------------
enum _OptionState { neutral, correct, wrong }

class _AnswerOption extends StatelessWidget {
  final String      label;
  final String      text;
  final _OptionState state;
  final VoidCallback onTap;

  const _AnswerOption({
    required this.label,
    required this.text,
    required this.state,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg, border, textColor;
    IconData? icon;

    switch (state) {
      case _OptionState.correct:
        bg = Colors.green.shade50; border = Colors.green;
        textColor = Colors.green.shade800; icon = Icons.check_circle_rounded;
      case _OptionState.wrong:
        bg = Colors.red.shade50; border = Colors.red;
        textColor = Colors.red.shade800; icon = Icons.cancel_rounded;
      case _OptionState.neutral:
        bg = Colors.transparent; border = Colors.grey.shade300;
        textColor = Theme.of(context).colorScheme.onSurface; icon = null;
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color:        bg,
          borderRadius: BorderRadius.circular(14),
          border:       Border.all(color: border, width: 1.5),
        ),
        child: Row(children: [
          // Letter badge
          Container(
            width: 30, height: 30,
            decoration: BoxDecoration(
              color:        border.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Text(label,
              style: TextStyle(
                fontWeight: FontWeight.w700, color: border, fontSize: 13)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(text,
              style: TextStyle(color: textColor, fontSize: 14, height: 1.4)),
          ),
          if (icon != null) ...[
            const SizedBox(width: 10),
            Icon(icon, color: border, size: 20),
          ],
        ]),
      ),
    );
  }
}

class _ExplanationCard extends StatelessWidget {
  final bool   correct;
  final String explanation;

  const _ExplanationCard({required this.correct, required this.explanation});

  @override
  Widget build(BuildContext context) {
    final color = correct ? Colors.green : Colors.red;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        color.shade50,
        borderRadius: BorderRadius.circular(14),
        border:       Border.all(color: color.shade200),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(
          correct ? Icons.check_circle_rounded : Icons.info_outline_rounded,
          color: color, size: 20,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              correct ? 'Correct!' : 'Not quite',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: color.shade700, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(explanation,
              style: TextStyle(color: color.shade800, fontSize: 13, height: 1.5)),
          ]),
        ),
      ]),
    );
  }
}
