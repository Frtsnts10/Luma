import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/controller/controller_screen.dart';
import 'features/hub/hub_screen.dart';

CustomTransitionPage<void> _fadeSlide(GoRouterState state, Widget child) => CustomTransitionPage(
  key: state.pageKey,
  child: child,
  transitionDuration: const Duration(milliseconds: 280),
  reverseTransitionDuration: const Duration(milliseconds: 220),
  transitionsBuilder: (context, anim, _, child) {
    final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  },
);

GoRouter buildRouter() => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HubScreen(),
      routes: [
        GoRoute(
          path: 'device/:id',
          pageBuilder: (context, state) => _fadeSlide(state, ControllerScreen(deviceId: state.pathParameters['id']!)),
        ),
      ],
    ),
  ],
);

class LedDmxApp extends StatefulWidget {
  const LedDmxApp({super.key});

  @override
  State<LedDmxApp> createState() => _LedDmxAppState();
}

class _LedDmxAppState extends State<LedDmxApp> {
  // One router per app instance (no global navigation state).
  late final GoRouter _router = buildRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'LED DMX',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      routerConfig: _router,
    );
  }
}
