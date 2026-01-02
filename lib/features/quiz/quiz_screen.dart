import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/api_service.dart';
import '../../core/services/supabase_service.dart';

// Providers
final quizzesProvider = FutureProvider.autoDispose<List<dynamic>>((ref) async {
  final supabase = SupabaseService().client;
  final session = supabase.auth.currentSession;
  if (session == null) throw Exception('Not authenticated');

  return ApiService().getQuizzes(session.accessToken);
});

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key});

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  Future<void> _createQuiz() async {
    // Show dialog to get topic and difficulty
    String topic = '';
    String difficulty = 'Beginner';

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create New Quiz'),
        content: StatefulBuilder(
          builder: (context, setState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  decoration: const InputDecoration(labelText: 'Topic'),
                  onChanged: (val) => topic = val,
                ),
                const SizedBox(height: 16),
                DropdownButton<String>(
                  value: difficulty,
                  isExpanded: true,
                  onChanged: (String? newValue) {
                    setState(() {
                      difficulty = newValue!;
                    });
                  },
                  items: <String>['Beginner', 'Intermediate', 'Expert']
                      .map<DropdownMenuItem<String>>((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      })
                      .toList(),
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (result == true && topic.isNotEmpty) {
      try {
        final supabase = SupabaseService().client;
        final session = supabase.auth.currentSession;
        if (session == null) return;

        // Show loading
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Creating quiz...')));
        }

        final newQuiz = await ApiService().createQuiz(
          topic,
          difficulty,
          session.accessToken,
        );

        // Refresh list
        ref.invalidate(quizzesProvider);

        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          // Navigate to play immediately
          context.push('/quiz/play/${newQuiz['id']}');
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Failed to create quiz: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final quizzesAsync = ref.watch(quizzesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Quizzes')),
      body: quizzesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (quizzes) {
          if (quizzes.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.quiz_outlined, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text('No quizzes yet'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _createQuiz,
                    child: const Text('Create Your First Quiz'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: quizzes.length,
            itemBuilder: (context, index) {
              final quiz = quizzes[index];
              final date =
                  DateTime.tryParse(quiz['created_at'] ?? '') ?? DateTime.now();
              // Assuming best_score is returned by backend logic as seen in RN View
              final bestScore = quiz['best_score'];

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(
                    quiz['topic'] ?? 'Unknown Topic',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${quiz['difficulty']} • created ${date.month}/${date.day}/${date.year}',
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (bestScore != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Best: $bestScore',
                            style: const TextStyle(
                              color: Colors.blue,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      const SizedBox(height: 4),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  onTap: () {
                    // Navigate to details first
                    context.push('/quiz/${quiz['id']}');
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createQuiz,
        child: const Icon(Icons.add),
      ),
    );
  }
}
