import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/supabase_service.dart';

// Provider to fetch single capture
final captureProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, id) async {
      final supabase = SupabaseService().client;
      final user = supabase.auth.currentUser;

      if (user == null) {
        throw Exception('Not authenticated');
      }

      // Get token for API calls if needed, but here we query Supabase directly for status
      // React Native version used apiClient.getCapture which likely calls Supabase or backend
      // Let's us Supabase directly for simplicity and consistency with Library

      final data = await supabase
          .from('captures')
          .select('*, subjects(name), chapters(name)')
          .eq('id', id)
          .single();

      return data;
    });

class CaptureDetailScreen extends ConsumerStatefulWidget {
  final String id;
  const CaptureDetailScreen({required this.id, super.key});

  @override
  ConsumerState<CaptureDetailScreen> createState() =>
      _CaptureDetailScreenState();
}

class _CaptureDetailScreenState extends ConsumerState<CaptureDetailScreen> {
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    // Poll status every 2 seconds if active
    _startPolling();
  }

  void _startPolling() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      // Refresh the provider
      // Only necessary if status is PROCESSING
      final value = ref.read(captureProvider(widget.id));
      if (value.hasValue && value.value != null) {
        final status = (value.value!['status'] as String?)?.toUpperCase();
        if (status == 'COMPLETED' || status == 'FAILED') {
          timer.cancel(); // Stop polling if done
        } else {
          // Refresh to check for updates
          ref.refresh(captureProvider(widget.id));
        }
      } else {
        ref.refresh(captureProvider(widget.id));
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleRetry() async {
    try {
      final supabase = SupabaseService().client;
      final session = supabase.auth.currentSession;
      if (session == null) return;

      // Call API to retry processing
      // Assuming apiClient.processOCR is implemented or we implement it here
      // For now, let's just show a snackbar as placeholder for API call
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Retrying processing...')));
      // await ApiService().processOCR(widget.id, session.accessToken);

      // Restart polling
      _pollingTimer?.cancel();
      _startPolling();
      ref.refresh(captureProvider(widget.id));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Retry failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final captureAsync = ref.watch(captureProvider(widget.id));

    return Scaffold(
      appBar: AppBar(title: const Text('Capture Details')),
      body: captureAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (capture) {
          final subject =
              (capture['subjects']?['name'] as String?) ??
              (capture['subject'] as String?) ??
              'Unknown Subject';
          final chapter =
              (capture['chapters']?['name'] as String?) ??
              (capture['chapter'] as String?) ??
              '';
          final imageUrl = capture['image_url'] as String?;
          final status =
              (capture['status'] as String?)?.toUpperCase() ?? 'PENDING';
          final ocrText =
              capture['ocr_text']
                  as String?; // Note: Supabase field is usually snake_case

          Color statusColor;
          String statusText;
          IconData statusIcon;

          switch (status) {
            case 'COMPLETED':
              statusColor = Colors.green;
              statusText = 'Processing Complete';
              statusIcon = Icons.check_circle;
              break;
            case 'PROCESSING':
              statusColor = Colors.blue;
              statusText = 'Processing...';
              statusIcon = Icons.sync;
              break;
            case 'FAILED':
              statusColor = Colors.red;
              statusText = 'Processing Failed';
              statusIcon = Icons.error;
              break;
            default:
              statusColor = Colors.grey;
              statusText = 'Pending';
              statusIcon = Icons.pause_circle;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Image
                if (imageUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      imageUrl,
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        height: 200,
                        color: Colors.grey[300],
                        child: const Icon(
                          Icons.broken_image,
                          size: 48,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ),

                const SizedBox(height: 24),

                // Metadata
                Text(
                  subject,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (chapter.isNotEmpty)
                  Text(
                    chapter,
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),

                const SizedBox(height: 16),

                // Status Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (status == 'PROCESSING')
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: statusColor,
                          ),
                        )
                      else
                        Icon(statusIcon, color: statusColor, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        statusText,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Actions
                if (status == 'COMPLETED') ...[
                  if (ocrText != null && ocrText.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Extracted Text:',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            ocrText.length > 200
                                ? '${ocrText.substring(0, 200)}...'
                                : ocrText,
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        context.push('/study-tools/${widget.id}');
                      },
                      icon: const Icon(Icons.school, color: Colors.blue),
                      label: const Text(
                        'View Study Tools',
                        style: TextStyle(color: Colors.blue),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.blue),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        context.push('/chat/${widget.id}');
                      },
                      icon: const Icon(Icons.chat_bubble),
                      label: const Text('Start Chat'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ] else if (status == 'FAILED') ...[
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _handleRetry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry Processing'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
