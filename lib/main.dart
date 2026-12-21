import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'screens/account_screen.dart';
import 'screens/alice_ai_screen.dart';
import 'screens/bmi_calculator_screen.dart';
import 'screens/explore_screen.dart';
import 'screens/home_screen.dart';
import 'screens/landing_page.dart';
import 'screens/login_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/register_screen.dart';
import 'services/notification_inbox.dart';
import 'theme/helavio_theme.dart';
import 'widgets/helavio_shared_transition.dart';
import 'widgets/helavio_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: MaterialApp(
        title: 'Helavio',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'Inter',
          colorScheme: ColorScheme.fromSeed(
            seedColor: HelavioColors.tealDark,
            primary: HelavioColors.tealDark,
            secondary: HelavioColors.teal,
            surface: HelavioColors.surface,
            error: HelavioColors.danger,
            brightness: Brightness.light,
          ),
          scaffoldBackgroundColor: HelavioColors.canvas,
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: HelavioSharedElementPageTransitionsBuilder(),
              TargetPlatform.iOS: HelavioSharedElementPageTransitionsBuilder(),
              TargetPlatform.windows: HelavioSharedElementPageTransitionsBuilder(),
              TargetPlatform.macOS: HelavioSharedElementPageTransitionsBuilder(),
              TargetPlatform.linux: HelavioSharedElementPageTransitionsBuilder(),
            },
          ),
          appBarTheme: const AppBarTheme(
            surfaceTintColor: Colors.transparent,
            foregroundColor: Colors.white,
            elevation: 0,
            backgroundColor: HelavioColors.tealDark,
          ),
          cardTheme: const CardThemeData(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(20)),
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: HelavioColors.tealDark,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: HelavioColors.tealDark,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: HelavioColors.tealDark,
              side: const BorderSide(color: HelavioColors.tealDark, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: HelavioColors.softTint,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: HelavioColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: HelavioColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: HelavioColors.tealDark,
                width: 1.6,
              ),
            ),
          ),
        ),
        home: const RootPage(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
        },
      ),
    );
  }
}

class RootPage extends StatefulWidget {
  const RootPage({super.key});

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final Widget activeChild;
    if (_showSplash || !auth.isInitialized) {
      activeChild = LandingPage(
        key: const ValueKey('root-splash'),
        onFinished: () {
          if (mounted && _showSplash) setState(() => _showSplash = false);
        },
      );
    } else if (auth.token == null || auth.token!.isEmpty) {
      activeChild = const LoginScreen(key: ValueKey('root-login'));
    } else {
      activeChild = const HomePage(key: ValueKey('root-home'));
    }

    return AnimatedSwitcher(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 440),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final scale = Tween<double>(begin: 0.96, end: 1.0).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: scale, child: child),
        );
      },
      child: activeChild,
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _HomePageScaffold();
  }
}

class _HomePageScaffold extends StatefulWidget {
  const _HomePageScaffold();

  @override
  State<_HomePageScaffold> createState() => _HomePageScaffoldState();
}

class _HomePageScaffoldState extends State<_HomePageScaffold> {
  int _currentIndex = 0;
  bool _notificationsOpen = false;
  bool _navCollapsed = true;
  late final NotificationInbox _inbox;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _inbox = NotificationInbox(
      accountKey: '${user?['id'] ?? user?['email'] ?? 'local'}',
    );
    _inbox.addListener(_inboxChanged);
    _inbox.load();
  }

  void _inboxChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _inbox.removeListener(_inboxChanged);
    _inbox.dispose();
    super.dispose();
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null &&
        !_navCollapsed) {
      final delta = (notification.scrollDelta ?? 0).abs();
      if (delta > 8) {
        setState(() => _navCollapsed = true);
      }
    }
    return false;
  }

  List<Widget> get _pages => [
    HomeScreen(
      unreadNotifications: _inbox.unreadCount,
      onNotifications: () => setState(() {
        _notificationsOpen = true;
        _navCollapsed = true;
      }),
    ),
    ExploreScreen(
      onBack: () => setState(() {
        _currentIndex = 0;
        _navCollapsed = true;
      }),
    ),
    BmiCalculatorScreen(
      onOpenArticles: () => setState(() {
        _currentIndex = 1;
        _navCollapsed = true;
      }),
    ),
    AccountScreen(
      onNotifications: () => setState(() {
        _notificationsOpen = true;
        _navCollapsed = true;
      }),
    ),
    NotificationsScreen(
      inbox: _inbox,
      onBack: () => setState(() {
        _notificationsOpen = false;
        _navCollapsed = true;
      }),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_notificationsOpen && _navCollapsed,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          if (!_navCollapsed) {
            setState(() => _navCollapsed = true);
          } else if (_notificationsOpen) {
            setState(() => _notificationsOpen = false);
          }
        }
      },
      child: Scaffold(
        backgroundColor: HelavioColors.canvas,
        extendBody: true,
        body: Stack(
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: _onScrollNotification,
              child: HelavioSharedTabSwitcher(
                currentIndex: _notificationsOpen ? 4 : _currentIndex,
                children: _pages,
              ),
            ),
            Positioned.fill(
              key: const ValueKey('helavio-nav-backdrop'),
              child: IgnorePointer(
                ignoring: _navCollapsed,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => setState(() => _navCollapsed = true),
                ),
              ),
            ),
            Positioned(
              key: const ValueKey('helavio-floating-nav'),
              left: 0,
              right: 0,
              bottom: 0,
              child: HelavioHomeNavigation(
                currentIndex: _notificationsOpen
                    ? -1
                    : const [0, 1, 3, 4][_currentIndex],
                collapsed: _navCollapsed,
                unreadCount: _inbox.unreadCount,
                onExpand: () => setState(() => _navCollapsed = false),
                onCollapse: () => setState(() => _navCollapsed = true),
                onTap: (index) {
                  if (index == 2) {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AliceAiScreen(),
                      ),
                    );
                    return;
                  }
                  setState(() {
                    _notificationsOpen = false;
                    switch (index) {
                      case 0:
                        _currentIndex = 0;
                      case 1:
                        _currentIndex = 1;
                      case 3:
                        _currentIndex = 2;
                      case 4:
                        _currentIndex = 3;
                    }
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
