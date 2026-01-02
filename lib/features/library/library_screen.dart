import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/services/supabase_service.dart';

// Provider to fetch captures
final capturesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) async {
    final supabase = SupabaseService().client;
    final user = supabase.auth.currentUser;

    if (user == null) {
      throw Exception('Not authenticated');
    }

    final response = await supabase
        .from('captures')
        .select('*, subjects(name), chapters(name)')
        .eq('user_id', user.id)
        .order('created_at', ascending: false);

    // Transform data if needed, but for now raw list of maps is fine to start
    return List<Map<String, dynamic>>.from(response);
  },
);

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final capturesAsync = ref.watch(capturesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Library'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SearchBar(
              hintText: 'Search captures...',
              leading: const Icon(Icons.search),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              trailing: _searchQuery.isNotEmpty
                  ? [
                      IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      ),
                    ]
                  : null,
              elevation: MaterialStateProperty.all(0),
              backgroundColor: MaterialStateProperty.all(
                isDark ? Colors.grey[800] : Colors.grey[100],
              ),
            ),
          ),
        ),
      ),
      body: capturesAsync.when(
        data: (captures) {
          final filteredCaptures = captures.where((capture) {
            final subject =
                (capture['subjects']?['name'] as String?) ??
                (capture['subject'] as String?) ??
                '';
            final chapter =
                (capture['chapters']?['name'] as String?) ??
                (capture['chapter'] as String?) ??
                '';
            final searchLower = _searchQuery.toLowerCase();
            return subject.toLowerCase().contains(searchLower) ||
                chapter.toLowerCase().contains(searchLower);
          }).toList();

          if (filteredCaptures.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.library_books_outlined,
                    size: 64,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _searchQuery.isEmpty
                        ? 'No captures yet'
                        : 'No results found',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => ref.refresh(capturesProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: filteredCaptures.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = filteredCaptures[index];
                return _CaptureCard(item: item);
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('Error loading captures: $err'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.refresh(capturesProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CaptureCard extends StatelessWidget {
  final Map<String, dynamic> item;

  const _CaptureCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final subject =
        (item['subjects']?['name'] as String?) ??
        (item['subject'] as String?) ??
        'Unknown Subject';
    final chapter =
        (item['chapters']?['name'] as String?) ??
        (item['chapter'] as String?) ??
        '';
    final createdAt = DateTime.parse(item['created_at']);
    final status = (item['status'] as String?)?.toUpperCase() ?? 'PENDING';

    Color statusColor;
    IconData statusIcon;

    switch (status) {
      case 'COMPLETED':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      case 'PROCESSING':
        statusColor = Colors.blue;
        statusIcon = Icons.sync;
        break;
      case 'FAILED':
        statusColor = Colors.red;
        statusIcon = Icons.error;
        break;
      default:
        statusColor = Colors.grey;
        statusIcon = Icons.pause_circle;
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.withOpacity(0.2)),
      ),
      child: InkWell(
        onTap: () {
          context.push('/capture/${item['id']}');
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (chapter.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        chapter,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      DateFormat.yMMMd().format(createdAt),
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: Colors.grey),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 14, color: statusColor),
                    const SizedBox(width: 4),
                    Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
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
