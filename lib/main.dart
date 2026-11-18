import 'dart:convert';
import 'dart:math';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'services/firebase_service.dart';
import 'services/notification_service.dart';
import 'services/auth_service.dart';
import 'state/app_state.dart';

import 'pages/lists_overview_page.dart' show ToolsOverviewPage;
import 'pages/calendar_page.dart';
import 'pages/profile_page.dart';
import 'pages/achievements_page.dart';
import 'pages/store_page.dart';
import 'pages/habit_tracker_page.dart';
import 'pages/settings_page.dart';
import 'pages/journal_page.dart';
import 'pages/scheduler_page.dart';
import 'pages/login_page.dart';
import 'pages/signup_page.dart';
import 'pages/today_page.dart';

// ✅ ДОБАВЬ
import 'pages/ai_companion_page.dart';

import 'models/task.dart';
import 'models/habit.dart';
import 'models/task_list.dart';
import 'models/journal_entry.dart';
import 'models/achievement.dart';
import 'theme/app_theme.dart';
import 'widgets/adaptive_app_shell.dart';
import 'pages/inbox_page.dart';

final FlutterSecureStorage _secureStorage = FlutterSecureStorage();

Future<Uint8List> _loadOrCreateHiveKey() async {
  const keyName = 'hive_encryption_key';
  String? encodedKey = await _secureStorage.read(
    key: keyName,
    aOptions: const AndroidOptions(encryptedSharedPreferences: true),
  );
  if (encodedKey != null) {
    return base64Url.decode(encodedKey);
  }
  final rnd = Random.secure();
  final keyBytes = List<int>.generate(32, (_) => rnd.nextInt(256));
  final newKey = Uint8List.fromList(keyBytes);
  await _secureStorage.write(
    key: keyName,
    value: base64Url.encode(newKey),
    aOptions: const AndroidOptions(encryptedSharedPreferences: true),
  );
  return newKey;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();

  await AuthService.init();
  final current = AuthService.currentUser();

  Hive.registerAdapter(TaskAdapter());
  Hive.registerAdapter(HabitAdapter());
  Hive.registerAdapter(TaskListAdapter());
  Hive.registerAdapter(JournalEntryAdapter());
  Hive.registerAdapter(AchievementAdapter());
  Hive.registerAdapter(AchievementTypeAdapter());

  final hiveKey = await _loadOrCreateHiveKey();
  final hiveCipher = HiveAesCipher(hiveKey);

  await Hive.openBox<String>('auth', encryptionCipher: hiveCipher);
  await Hive.openBox<Task>('tasks', encryptionCipher: hiveCipher);
  await Hive.openBox<Habit>('habits', encryptionCipher: hiveCipher);
  await Hive.openBox<TaskList>('task_lists', encryptionCipher: hiveCipher);
  await Hive.openBox<JournalEntry>(
    'journal_entries',
    encryptionCipher: hiveCipher,
  );
  await Hive.openBox<Achievement>('achievements', encryptionCipher: hiveCipher);
  await Hive.openBox('settings', encryptionCipher: hiveCipher);
  await Hive.openBox<Map>('day_plans', encryptionCipher: hiveCipher);
  await Hive.openBox<Map>('analytics_events', encryptionCipher: hiveCipher);

  await NotificationService().init();

  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(currentUser: current),
      child: const PlannerApp(),
    ),
  );
  unawaited(
    FirebaseService.ensureInitialized().catchError((Object error) {
      if (kDebugMode) debugPrint('AI initialization unavailable: $error');
    }),
  );
}

final Map<String, WidgetBuilder> appRoutes = {
  LoginPage.routeName: (_) =>
      const Center(child: SizedBox(width: 480, child: LoginPage())),
  SignupPage.routeName: (_) =>
      const Center(child: SizedBox(width: 480, child: SignupPage())),
  AchievementsPage.routeName: (_) => const AchievementsPage(),
  StorePage.routeName: (_) => const StorePage(),
  HabitTrackerPage.routeName: (_) => const HabitTrackerPage(),
  SettingsPage.routeName: (_) => const SettingsPage(),
  JournalPage.routeName: (_) => const JournalPage(),
  SchedulerPage.routeName: (_) => const SchedulerPage(),
  CalendarPage.routeName: (_) => const CalendarPage(),
  ProfilePage.routeName: (_) => const ProfilePage(),
  InboxPage.routeName: (_) => const InboxPage(),
  TodayPage.routeName: (_) => const TodayPage(),

  // ✅ ДОБАВЬ (можно оставить, пригодится для переходов по имени)
  AiCompanionPage.routeName: (_) => const AiCompanionPage(),
};

class PlannerApp extends StatelessWidget {
  const PlannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final box = Hive.box('settings');
    final hasSeenOnboarding =
        box.get('seenOnboarding', defaultValue: false) as bool;

    return MaterialApp(
      title: 'MyHero',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      home: hasSeenOnboarding ? const MainPage() : const OnboardingPage(),
      routes: appRoutes,
    );
  }
}

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.accent,
                      AppColors.accent.withAlpha((0.72 * 255).round()),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: AppShadows.card,
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  size: 52,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Добро пожаловать в MyHero',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              const Text(
                'Задачи, привычки и планирование дня. Данные сохраняются в этом браузере.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: AppColors.textMuted),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: 360,
                child: ElevatedButton(
                  onPressed: () async {
                    await Hive.box('settings').put('seenOnboarding', true);
                    if (!context.mounted) return;
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const MainPage()),
                    );
                  },
                  child: const Text('Начать'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  final _selectedIndex = ValueNotifier<int>(0);
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _heroController = HeroController();
  late final _observer = _WorkspaceObserver(_updateBackState);
  bool _hasNestedRoute = false;

  static const _pages = [
    TodayPage(),
    CalendarPage(),
    ToolsOverviewPage(),
    AiCompanionPage(),
    ProfilePage(),
  ];

  void _updateBackState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final canPop = _navigatorKey.currentState?.canPop() ?? false;
      if (canPop != _hasNestedRoute) setState(() => _hasNestedRoute = canPop);
    });
  }

  void _onNavTap(int index) {
    _selectedIndex.value = index;
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
  }

  @override
  void dispose() {
    _selectedIndex.dispose();
    super.dispose();
  }

  Route<dynamic>? _route(RouteSettings settings) {
    final builder = settings.name == '/'
        ? (BuildContext context) => ValueListenableBuilder<int>(
            valueListenable: _selectedIndex,
            builder: (context, index, _) => IndexedStack(
              index: index,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  HeroMode(enabled: i == index, child: _pages[i]),
              ],
            ),
          )
        : appRoutes[settings.name];
    if (builder == null) return null;
    return MaterialPageRoute<dynamic>(settings: settings, builder: builder);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: _selectedIndex,
    builder: (context, index, _) => AdaptiveAppShell(
      selectedIndex: index,
      onSelected: _onNavTap,
      showBottomNavigation: !_hasNestedRoute,
      child: NavigatorPopHandler<Object?>(
        onPopWithResult: (result) => _navigatorKey.currentState!.pop(result),
        child: HeroControllerScope(
          controller: _heroController,
          child: Navigator(
            key: _navigatorKey,
            observers: [_observer],
            onGenerateRoute: _route,
          ),
        ),
      ),
    ),
  );
}

class _WorkspaceObserver extends NavigatorObserver {
  _WorkspaceObserver(this.onChanged);
  final VoidCallback onChanged;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      onChanged();
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      onChanged();
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      onChanged();
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      onChanged();
}
