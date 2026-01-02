import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/api_service.dart';
import '../../core/services/supabase_service.dart';

class QuizPlayScreen extends ConsumerStatefulWidget {
  final String quizId;
  const QuizPlayScreen({required this.quizId, super.key});

  @override
  ConsumerState<QuizPlayScreen> createState() => _QuizPlayScreenState();
}

class _QuizPlayScreenState extends ConsumerState<QuizPlayScreen>
    with WidgetsBindingObserver {
  bool _isLoading = true;
  List<dynamic> _questions = [];
  String? _attemptId;
  int _currentIndex = 0;

  // Timer State
  Timer? _totalTimer;
  Timer? _questionTimer;
  int _totalTimeLeft = 1800; // 30 mins
  int _questionTimeLeft = 60; // 1 min per question

  // Answers State
  final List<Map<String, dynamic>> _answers = [];
  int? _selectedOptionIndex;
  bool _isSubmitting = false;

  DateTime? _startTime;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startQuiz();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _totalTimer?.cancel();
    _questionTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      if (_questions.isNotEmpty && !_isSubmitting) {
        // Auto submit on background (anti-cheat)
        _submitQuiz(autoSubmit: true);
      }
    }
  }

  Future<void> _startQuiz() async {
    try {
      final supabase = SupabaseService().client;
      final session = supabase.auth.currentSession;
      if (session == null) throw Exception('Not authenticated');

      final result = await ApiService().startAttempt(
        widget.quizId,
        session.accessToken,
      );

      if (mounted) {
        setState(() {
          _questions = result['questions'] as List<dynamic>;
          _attemptId = result['attempt_id'];
          _isLoading = false;
          _startTime = DateTime.now();
        });
        _startTimers();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to start quiz: $e')));
        context.pop();
      }
    }
  }

  void _startTimers() {
    _totalTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_totalTimeLeft <= 1) {
        _handleTimeUp();
      } else {
        setState(() {
          _totalTimeLeft--;
        });
      }
    });

    _startQuestionTimer();
  }

  void _startQuestionTimer() {
    _questionTimer?.cancel();
    setState(() {
      _questionTimeLeft = 60;
    });

    _questionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_questionTimeLeft <= 1) {
        _handleTimeUp(); // Go to next question or submit
      } else {
        setState(() {
          _questionTimeLeft--;
        });
      }
    });
  }

  void _handleTimeUp() {
    if (_isSubmitting) return;

    // Auto select/skip current question
    _recordAnswer();

    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedOptionIndex = null;
      });
      _startQuestionTimer();
    } else {
      _submitQuiz();
    }
  }

  void _recordAnswer() {
    final question = _questions[_currentIndex];
    final answer = {
      'question_id': question['question_id'],
      'answered_at': DateTime.now().toIso8601String(),
    };

    if (_selectedOptionIndex != null) {
      answer['selected_index'] = _selectedOptionIndex;
    }

    // Remove existing answer for this question if any (though flow is linear)
    _answers.removeWhere((a) => a['question_id'] == question['question_id']);
    _answers.add(answer);
  }

  void _nextQuestion() {
    _recordAnswer();

    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedOptionIndex = null;
      });
      _startQuestionTimer();
    } else {
      _submitQuiz();
    }
  }

  Future<void> _submitQuiz({bool autoSubmit = false}) async {
    if (_isSubmitting) return;

    setState(() {
      _isSubmitting = true;
    });
    _totalTimer?.cancel();
    _questionTimer?.cancel();

    try {
      final supabase = SupabaseService().client;
      final session = supabase.auth.currentSession;
      if (session == null) throw Exception('Not authenticated');

      final duration = DateTime.now().difference(_startTime!).inSeconds;

      final result = await ApiService().submitAttempt(
        quizId: widget.quizId,
        attemptId: _attemptId!,
        answers: _answers,
        clientDuration: duration,
        token: session.accessToken,
      );

      if (mounted) {
        // Go to result screen
        // Need to pass result clearly
        context.pushReplacement('/quiz/result/${widget.quizId}', extra: result);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Submission failed: $e')));
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final question = _questions[_currentIndex];
    final options = (question['options'] as List).cast<String>();
    final progress = (_currentIndex + 1) / _questions.length;

    return WillPopScope(
      onWillPop: () async {
        // Confirm exit
        return await showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Exit Quiz?'),
                content: const Text('Your progress will be lost.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Stay'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Exit'),
                  ),
                ],
              ),
            ) ??
            false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Quiz'),
          automaticallyImplyLeading: false, // Handle back manually
        ),
        body: Column(
          children: [
            // Timer & Progress Header
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Question ${_currentIndex + 1}/${_questions.length}',
                      ),
                      Row(
                        children: [
                          Column(
                            children: [
                              Text(
                                _formatTime(_questionTimeLeft),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: _questionTimeLeft < 10
                                      ? Colors.red
                                      : Colors.black,
                                ),
                              ),
                              const Text(
                                'Question',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 16),
                          Column(
                            children: [
                              Text(
                                _formatTime(_totalTimeLeft),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: _totalTimeLeft < 300
                                      ? Colors.red
                                      : Colors.blue,
                                ),
                              ),
                              const Text(
                                'Total',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: progress),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Question Text
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Text(
                        question['text'],
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Options
                    ...options.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final text = entry.value;
                      final isSelected = _selectedOptionIndex == idx;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _selectedOptionIndex = idx;
                            });
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Colors.blue[50]
                                  : Colors.white,
                              border: Border.all(
                                color: isSelected
                                    ? Colors.blue
                                    : Colors.grey[300]!,
                                width: isSelected ? 2 : 1,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isSelected
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_unchecked,
                                  color: isSelected ? Colors.blue : Colors.grey,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    text,
                                    style: TextStyle(
                                      color: isSelected
                                          ? Colors.blue
                                          : Colors.black87,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),
            ),

            // Footer Action
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: (_selectedOptionIndex == null && !_isSubmitting)
                      ? null
                      : _nextQuestion,
                  child: _isSubmitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          _currentIndex == _questions.length - 1
                              ? 'Submit Quiz'
                              : 'Next Question',
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
