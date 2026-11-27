import 'package:go_router/go_router.dart';
import 'package:societybox/features/library/presentation/library_screen.dart';

List<GoRoute> libraryRoutes() => [
      GoRoute(
        path: '/modules/library',
        builder: (context, state) => const LibraryScreen(),
      ),
    ];
