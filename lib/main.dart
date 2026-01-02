import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/router.dart';
import 'core/theme/theme.dart';
import 'core/services/supabase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Services
  try {
    await SupabaseService().initialize();
    runApp(const ProviderScope(child: CapToLearnApp()));
  } catch (e) {
    debugPrint("Failed to initialize Supabase: $e");
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(child: Text("Failed to initialize app: $e")),
        ),
      ),
    );
  }
}

class CapToLearnApp extends ConsumerWidget {
  const CapToLearnApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'CapToLearn',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
