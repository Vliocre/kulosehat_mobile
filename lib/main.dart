import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'screens/bmi_calculator_screen.dart';
import 'screens/explore_screen.dart';
import 'screens/home_screen.dart';
import 'screens/landing_page.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'widgets/helavio_ui.dart';
import 'screens/account_screen.dart';
import 'screens/notifications_screen.dart';
import 'services/notification_inbox.dart';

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
            seedColor: const Color(0xFF03A79D),
            primary: const Color(0xFF03A79D),
            secondary: const Color(0xFF64F6E2),
            tertiary: const Color(0xFF51EBEB),
            surface: Colors.white,
            error: const Color(0xFFE74C3C),
            brightness: Brightness.light,
          ),
          scaffoldBackgroundColor: Colors.white,
          appBarTheme: const AppBarTheme(
            surfaceTintColor: Colors.transparent,
            foregroundColor: Color(0xFF0D5C9E),
            elevation: 0,
            backgroundColor: Colors.white,
          ),
          cardTheme: const CardThemeData(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(20)),
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00A876),
              foregroundColor: Colors.white,
              elevation: 4,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF00A876),
              side: const BorderSide(color: Color(0xFF00A876), width: 2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFF00A876), width: 2),
            ),
            prefixIconColor: const Color(0xFF40B0D4),
            suffixIconColor: const Color(0xFF40B0D4),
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

    if (_showSplash || !auth.isInitialized) {
      return LandingPage(
        onFinished: () {
          if (mounted && _showSplash) setState(() => _showSplash = false);
        },
      );
    }

    if (auth.token == null || auth.token!.isEmpty) {
      return const LoginScreen();
    }

    return const HomePage();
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

  List<Widget> get _pages => [
    HomeScreen(
      unreadNotifications: _inbox.unreadCount,
      onNotifications: () => setState(() => _notificationsOpen = true),
    ),
    ExploreScreen(onBack: () => setState(() => _currentIndex = 0)),
    const BmiCalculatorScreen(),
    AccountScreen(
      onNotifications: () => setState(() => _notificationsOpen = true),
    ),
    NotificationsScreen(
      inbox: _inbox,
      onBack: () => setState(() => _notificationsOpen = false),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_notificationsOpen,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _notificationsOpen) {
          setState(() => _notificationsOpen = false);
        }
      },
      child: Scaffold(
        extendBody: true,
        body: Padding(
          padding: EdgeInsets.only(
            bottom:
                63 * MediaQuery.sizeOf(context).width / 393 +
                MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: IndexedStack(
            index: _notificationsOpen ? 4 : _currentIndex,
            children: _pages,
          ),
        ),
        bottomNavigationBar: HelavioHomeNavigation(
          currentIndex: _notificationsOpen
              ? -1
              : const [0, 1, 3, 4][_currentIndex],
          onTap: (index) {
            if (index != 2) setState(() => _notificationsOpen = false);
            switch (index) {
              case 0:
                setState(() => _currentIndex = 0);
              case 1:
                setState(() => _currentIndex = 1);
              case 2:
                showHelavioUnavailable(context, 'Alice AI');
              case 3:
                setState(() => _currentIndex = 2);
              case 4:
                setState(() => _currentIndex = 3);
            }
          },
        ),
      ),
    );
  }
}
