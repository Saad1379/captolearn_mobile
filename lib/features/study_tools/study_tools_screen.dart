import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/api_service.dart';
import '../../core/services/supabase_service.dart';

class StudyToolsScreen extends ConsumerStatefulWidget {
  final String captureId;
  const StudyToolsScreen({required this.captureId, super.key});

  @override
  ConsumerState<StudyToolsScreen> createState() => _StudyToolsScreenState();
}

class _StudyToolsScreenState extends ConsumerState<StudyToolsScreen> {
  bool _isLoading = false;
  Map<String, dynamic>? _studyTools;
  int? _selectedMCQIndex;
  int? _selectedOptionIndex;

  @override
  void initState() {
    super.initState();
    _generateStudyTools();
  }

  Future<void> _generateStudyTools() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final supabase = SupabaseService().client;
      final session = supabase.auth.currentSession;
      // Note: If session is null, ApiService handles it (sends no token), but likely fails
      // if backend requires auth. We pass token if available.

      final result = await ApiService().generateStudyTools(
        widget.captureId,
        session?.accessToken,
      );

      if (mounted) {
        setState(() {
          _studyTools = result;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to generate study tools: $e')),
        );
      }
    }
  }

  void _handleOptionSelect(int questionIndex, int optionIndex) {
    setState(() {
      _selectedMCQIndex = questionIndex;
      _selectedOptionIndex = optionIndex;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Study Tools')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _studyTools == null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 48,
                    color: Colors.orange,
                  ),
                  const SizedBox(height: 16),
                  const Text('No study tools generated'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _generateStudyTools,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Summary Section
                  if (_studyTools!.containsKey('summary')) ...[
                    _SectionHeader(title: 'Summary', icon: Icons.summarize),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[200]!),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        _studyTools!['summary'],
                        style: const TextStyle(fontSize: 16, height: 1.5),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // MCQs Section
                  if (_studyTools!.containsKey('mcqs') &&
                      (_studyTools!['mcqs'] as List).isNotEmpty) ...[
                    _SectionHeader(title: 'Quiz', icon: Icons.quiz),
                    const SizedBox(height: 8),
                    ...(_studyTools!['mcqs'] as List).asMap().entries.map((
                      entry,
                    ) {
                      final index = entry.key;
                      final mcq = entry.value;
                      final question = mcq['question'];
                      final options = (mcq['options'] as List).cast<String>();
                      final correctAnswer = mcq['correct_answer'] as int;
                      final explanation = mcq['explanation'] as String?;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${index + 1}. $question',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ...options.asMap().entries.map((optEntry) {
                                final optIndex = optEntry.key;
                                final optText = optEntry.value;

                                // Determine detailed state
                                final isSelected =
                                    _selectedMCQIndex == index &&
                                    _selectedOptionIndex == optIndex;
                                final isAnswered = _selectedMCQIndex == index;
                                final isCorrect = optIndex == correctAnswer;

                                Color? bgColor;
                                Color? borderColor;

                                if (isAnswered) {
                                  if (isCorrect) {
                                    bgColor = Colors.green[50];
                                    borderColor = Colors.green;
                                  } else if (isSelected && !isCorrect) {
                                    bgColor = Colors.red[50];
                                    borderColor = Colors.red;
                                  }
                                } else if (isSelected) {
                                  bgColor = Colors.blue[50];
                                  borderColor = Colors.blue;
                                }

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: InkWell(
                                    onTap: () =>
                                        _handleOptionSelect(index, optIndex),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: bgColor ?? Colors.grey[50],
                                        border: Border.all(
                                          color:
                                              borderColor ?? Colors.grey[300]!,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 24,
                                            height: 24,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color:
                                                    borderColor ??
                                                    Colors.grey[500]!,
                                              ),
                                              color: isSelected
                                                  ? borderColor
                                                  : null,
                                            ),
                                            child: isSelected
                                                ? const Icon(
                                                    Icons.check,
                                                    size: 16,
                                                    color: Colors.white,
                                                  )
                                                : null,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(child: Text(optText)),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                              if (isAnsweredForQuestion(index) &&
                                  explanation != null) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.blue[50],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Explanation:',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.blue,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        explanation,
                                        style: const TextStyle(
                                          color: Colors.blue,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                    const SizedBox(height: 24),
                  ],

                  // Flashcards Section
                  if (_studyTools!.containsKey('flashcards') &&
                      (_studyTools!['flashcards'] as List).isNotEmpty) ...[
                    _SectionHeader(
                      title: 'Flashcards',
                      icon: Icons.view_carousel,
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 200,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: (_studyTools!['flashcards'] as List).length,
                        separatorBuilder: (_, __) => const SizedBox(width: 16),
                        itemBuilder: (context, index) {
                          final card = _studyTools!['flashcards'][index];
                          return Container(
                            width: 300,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey[300]!),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Front',
                                  style: TextStyle(
                                    color: Colors.grey[500],
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  card['front'],
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const Divider(height: 24),
                                Text(
                                  'Back',
                                  style: TextStyle(
                                    color: Colors.grey[500],
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  card['back'],
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 16),
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  bool isAnsweredForQuestion(int index) {
    // Only supports one selection at a time for simplicity in this version,
    // ideally should map index -> selectedOption
    return _selectedMCQIndex == index;
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;

  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).primaryColor),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
