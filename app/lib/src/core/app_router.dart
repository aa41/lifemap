import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_state.dart';
import '../pages/note_editor_page.dart';
import '../pages/root_shell_page.dart';

GoRouter createRouter(Ref ref) {
  final initialLocation = '/home';
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: '/', redirect: (context, state) => initialLocation),
      GoRoute(
        path: '/home',
        builder: (context, state) => const RootShellPage(),
      ),
      GoRoute(
        path: '/notes/editor',
        builder: (context, state) =>
            NoteEditorPage(noteId: state.uri.queryParameters['id']),
      ),
      for (final module in const [
        HomeModule.habits,
        HomeModule.checkins,
        HomeModule.running,
        HomeModule.sleep,
        HomeModule.notes,
        HomeModule.photos,
        HomeModule.recap,
        HomeModule.settings,
      ])
        GoRoute(
          path: module.routePath,
          builder: (context, state) => RootShellPage(
            initialModule: HomeModule.dashboard,
            secondaryModule: module,
          ),
        ),
    ],
  );
}

final goRouterProvider = Provider((ref) => createRouter(ref));
