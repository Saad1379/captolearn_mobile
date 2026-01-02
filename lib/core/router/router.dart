import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/signup_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/library/library_screen.dart';
import '../../features/capture/capture_screen.dart';
import '../../features/quiz/quiz_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/capture/capture_detail_screen.dart';
import '../../features/chat/chat_screen.dart';
import '../../features/study_tools/study_tools_screen.dart';
import '../../features/quiz/quiz_play_screen.dart';
import '../../features/quiz/quiz_result_screen.dart';
import '../../features/quiz/quiz_detail_screen.dart';

// Provides the GoRouter instance
final routerProvider = Provider<GoRouter>((ref) {
  // TODO: integrate detailed auth state listening for redirection
  return GoRouter(
    initialLocation: '/library',
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),

      // Dashboard Shell
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return DashboardScreen(navigationShell: navigationShell);
        },
        branches: [
          // Tab 0: Library
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/library',
                builder: (context, state) => const LibraryScreen(),
              ),
            ],
          ),

          // Tab 1: Capture
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/capture',
                builder: (context, state) => const CaptureScreen(),
              ),
            ],
          ),

          // Tab 2: Quiz
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/quiz',
                builder: (context, state) => const QuizScreen(),
              ),
            ],
          ),

          // Tab 3: Settings
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),

      // Detail Routes (Pushed on top of tabs)
      GoRoute(
        path: '/capture/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return CaptureDetailScreen(id: id);
        },
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ChatScreen(captureId: id);
        },
      ),
      GoRoute(
        path: '/study-tools/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return StudyToolsScreen(captureId: id);
        },
      ),
      GoRoute(
        path: '/quiz/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return QuizDetailScreen(quizId: id);
        },
      ),
      GoRoute(
        path: '/quiz/play/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return QuizPlayScreen(quizId: id);
        },
      ),
      GoRoute(
        path: '/quiz/result/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final result = state.extra as Map<String, dynamic>?;
          if (result == null) {
            // Fallback or error if no result passed (Deep link case not handled for MVP)
            return Scaffold(
              appBar: AppBar(title: const Text('Error')),
              body: const Center(child: Text('Result not found')),
            );
          }
          return QuizResultScreen(quizId: id, result: result);
        },
      ),
    ],
  );
});
