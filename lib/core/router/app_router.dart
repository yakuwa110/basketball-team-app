import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/database/app_database.dart';
import '../../features/admin/admin_console_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/videos/videos_screen.dart';
import '../../features/official/official_history_screen.dart';
import '../../features/official/official_live_screen.dart';
import '../../features/official/official_models.dart';
import '../../features/official/official_setup_screen.dart';
import '../../features/practice/practice_screen.dart';
import '../../features/tactics/tactic_editor_screen.dart';
import '../../features/tactics/tactics_list_screen.dart';
import '../../features/team/team_settings_screen.dart';
import '../../features/team/team_setup_screen.dart';

class OrientationRouteObserver extends NavigatorObserver {
  static const _landscapePaths = {'/tactics/editor', '/official/live'};

  void _updateOrientation(Route<dynamic>? route) {
    final name = route?.settings.name ?? '';
    if (_landscapePaths.contains(name)) {
      SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    } else {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _updateOrientation(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _updateOrientation(previousRoute);
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/login',
    observers: [OrientationRouteObserver()],
    redirect: (context, state) {
      final session = Supabase.instance.client.auth.currentSession;
      final isLoggingIn = state.matchedLocation == '/login';

      if (session == null && !isLoggingIn) return '/login';
      if (session != null && isLoggingIn) {
        final isAdmin = session.user.appMetadata['is_admin'] == true;
        return isAdmin ? '/admin' : '/home';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', name: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/team-setup', name: '/team-setup', builder: (context, state) => const TeamSetupScreen()),
      GoRoute(path: '/home', name: '/home', builder: (context, state) => const HomeScreen()),
      GoRoute(path: '/tactics', name: '/tactics', builder: (context, state) => const TacticsListScreen()),
      GoRoute(
        path: '/tactics/editor',
        name: '/tactics/editor',
        builder: (context, state) => TacticEditorScreen(
          existingTactic: state.extra as LocalTactic?,
          isQuickWhiteboard: state.uri.queryParameters['quick'] == '1',
          readOnly: state.uri.queryParameters['readonly'] == '1',
        ),
      ),
      GoRoute(path: '/practice', name: '/practice', builder: (context, state) => const PracticeScreen()),
      GoRoute(path: '/videos', name: '/videos', builder: (context, state) => const VideosScreen()),
      GoRoute(path: '/official/setup', name: '/official/setup', builder: (context, state) => const OfficialSetupScreen()),
      GoRoute(
        path: '/official/live',
        name: '/official/live',
        builder: (context, state) => OfficialLiveScreen(initArgs: state.extra as LiveGameInitArgs?),
      ),
      GoRoute(path: '/official/history', name: '/official/history', builder: (context, state) => const OfficialHistoryScreen()),
      GoRoute(path: '/team/settings', name: '/team/settings', builder: (context, state) => const TeamSettingsScreen()),
      GoRoute(path: '/admin', name: '/admin', builder: (context, state) => const AdminConsoleScreen()),
    ],
  );
});

class _PlaceholderScreen extends StatelessWidget {
  final String title;
  const _PlaceholderScreen({required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
    );
  }
}
