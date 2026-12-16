import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/library_provider.dart';
import '../providers/reader_provider.dart';
import '../screens/library_screen.dart';
import '../screens/score_reader_screen.dart';

class AppRouter {
  static final router = GoRouter(
    initialLocation: '/library',
    routes: [
      GoRoute(
        path: '/library',
        builder: (context, state) => const LibraryScreen(),
      ),
      GoRoute(
        path: '/score/:id',
        builder: (context, state) {
          final scoreId = state.pathParameters['id']!;
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : null;
          final setlistIds = (extra?['setlistScoreIds'] as List?)?.cast<String>();
          final setlistIdx = extra?['setlistIndex'] as int?;

          return ChangeNotifierProvider(
            create: (ctx) => ReaderProvider(
              library: ctx.read<LibraryProvider>(),
              scoreId: scoreId,
              setlistScoreIds: setlistIds,
              initialSetlistIndex: setlistIdx,
            ),
            child: const ScoreReaderScreen(),
          );
        },
      ),
    ],
  );
}
