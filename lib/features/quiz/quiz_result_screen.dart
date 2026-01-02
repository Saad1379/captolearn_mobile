import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class QuizResultScreen extends StatelessWidget {
  final String quizId;
  final Map<String, dynamic> result;

  const QuizResultScreen({
    required this.quizId,
    required this.result,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final score = result['score'] as int;
    final totalQuestions = result['total_questions'] as int;
    final correctAnswers = result['correct_answers'] as int;
    final durationSeconds =
        result['duration_seconds'] as int; // Assuming backend returns this

    final percentage = (score / totalQuestions * 100).round();

    String message = 'Keep studying! 💪';
    Color color = Colors.red;

    if (percentage >= 90) {
      message = 'Excellent! 🎉';
      color = Colors.green;
    } else if (percentage >= 80) {
      message = 'Great job! 👏';
      color = Colors.green;
    } else if (percentage >= 70) {
      message = 'Good work! 👍';
      color = Colors.blue;
    } else if (percentage >= 60) {
      message = 'Not bad! 📚';
      color = Colors.orange;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Quiz Result')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Score Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withOpacity(0.1),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$percentage%',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    message,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You scored $score out of $totalQuestions',
                    style: const TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StatItem(
                        label: 'Correct',
                        value: '$correctAnswers',
                        color: Colors.green,
                      ),
                      _StatItem(
                        label: 'Incorrect',
                        value: '${totalQuestions - correctAnswers}',
                        color: Colors.red,
                      ),
                      _StatItem(
                        label: 'Time',
                        value: _formatTime(durationSeconds),
                        color: Colors.blue,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Actions
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  // Retake: Go to play screen logic (might need to reset stack or just push)
                  // Simply pushing play again works if PlayScreen handles new attempt
                  context.pushReplacement('/quiz/play/$quizId');
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Retake Quiz'),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () {
                  // Go back to list
                  context.go('/quiz');
                },
                icon: const Icon(Icons.list),
                label: const Text('Back to Quizzes'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}
