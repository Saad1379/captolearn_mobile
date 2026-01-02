import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/services/api_service.dart';
import '../../core/services/supabase_service.dart';

// Providers for fetching quiz details and attempts
final quizDetailsProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, quizId) async {
      final supabase = SupabaseService().client;
      final session = supabase.auth.currentSession;
      if (session == null) throw Exception('Not authenticated');
      return ApiService().getQuiz(quizId, session.accessToken);
    });

final quizAttemptsProvider = FutureProvider.autoDispose
    .family<List<dynamic>, String>((ref, quizId) async {
      final supabase = SupabaseService().client;
      final session = supabase.auth.currentSession;
      if (session == null) throw Exception('Not authenticated');
      return ApiService().getQuizAttempts(quizId, session.accessToken);
    });

class QuizDetailScreen extends ConsumerWidget {
  final String quizId;

  const QuizDetailScreen({required this.quizId, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quizAsync = ref.watch(quizDetailsProvider(quizId));
    final attemptsAsync = ref.watch(quizAttemptsProvider(quizId));

    return Scaffold(
      appBar: AppBar(title: const Text('Quiz Details')),
      body: quizAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (quiz) {
          return attemptsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) =>
                Center(child: Text('Error loading attempts: $err')),
            data: (attempts) {
              final completedAttempts = attempts
                  .where((a) => a['score'] != null)
                  .toList();
              final bestScore = completedAttempts.isNotEmpty
                  ? completedAttempts
                        .map((a) => a['score'] as int)
                        .reduce((a, b) => a > b ? a : b)
                  : 0;
              final bestPercentage = completedAttempts.isNotEmpty
                  ? ((bestScore / 30) * 100).round()
                  : 0;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Quiz Info Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              quiz['topic'] ?? 'Unknown Topic',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Chip(
                                  label: Text(quiz['difficulty'] ?? 'Beginner'),
                                  backgroundColor: _getDifficultyColor(
                                    quiz['difficulty'],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Text('30 questions • 30 min limit'),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Created ${_formatDate(quiz['created_at'])}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Stats Card
                    if (completedAttempts.isNotEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Your Performance',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  _StatItem(
                                    label: 'Best Score',
                                    value: '$bestScore',
                                    color: Colors.blue,
                                  ),
                                  _StatItem(
                                    label: 'Attempts',
                                    value: '${completedAttempts.length}',
                                    color: Colors.black87,
                                  ),
                                  _StatItem(
                                    label: 'Best %',
                                    value: '$bestPercentage%',
                                    color: Colors.green,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),

                    // History Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Attempt History',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            if (completedAttempts.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Center(child: Text('No attempts yet')),
                              )
                            else
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: completedAttempts.length > 5
                                    ? 5
                                    : completedAttempts.length,
                                separatorBuilder: (ctx, i) => const Divider(),
                                itemBuilder: (context, index) {
                                  // Reverse order (newest first)
                                  final attempt =
                                      completedAttempts[completedAttempts
                                              .length -
                                          1 -
                                          index];
                                  final num = completedAttempts.length - index;
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text('Attempt #$num'),
                                    subtitle: Text(
                                      _formatDate(attempt['started_at']),
                                    ),
                                    trailing: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${attempt['score']}/30',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        if (attempt['duration_seconds'] != null)
                                          Text(
                                            _formatDuration(
                                              attempt['duration_seconds'],
                                            ),
                                            style: Theme.of(
                                              context,
                                            ).textTheme.bodySmall,
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Action Button
                    SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          // Navigate to play screen
                          // In RN 'retake' calls a different endpoint but ultimately starts a session
                          // Here we can treat it as starting a new attempt via the Play Screen which handles initialization
                          // But if we want to use the 'retake' endpoint specifically we should update Play Screen
                          // For now, aligning with logical flow: Play Screen initiates 'startAttempt'.
                          // If we need 'retakeQuiz' endpoint, we should use it.
                          // Let's pass a query param or extra to PlayScreen if needed, or just let PlayScreen handle it.
                          // Actually the user WANTS 'retakeQuiz' logic.
                          // In RN: retakeQuiz endpoint returns new attempt_id.
                          // Let's pass 'retake=true' to PlayScreen?
                          context.push(
                            '/quiz/play/${quiz['id']}?retake=${completedAttempts.isNotEmpty}',
                          );
                        },
                        icon: Icon(
                          completedAttempts.isNotEmpty
                              ? Icons.refresh
                              : Icons.play_arrow,
                        ),
                        label: Text(
                          completedAttempts.isNotEmpty
                              ? 'Retake Quiz'
                              : 'Start Quiz',
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Color _getDifficultyColor(String? difficulty) {
    switch (difficulty) {
      case 'Intermediate':
        return Colors.orange[100]!;
      case 'Expert':
        return Colors.red[100]!;
      default:
        return Colors.green[100]!;
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('MM/dd/yyyy').format(date);
    } catch (_) {
      return dateStr;
    }
  }

  String _formatDuration(int seconds) {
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
            fontSize: 24,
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
