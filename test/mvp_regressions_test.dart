import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';

import 'package:flutter_application_1/dialogs/habit_dialog.dart';
import 'package:flutter_application_1/dialogs/journal_dialog.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/achievement.dart';
import 'package:flutter_application_1/models/habit.dart';
import 'package:flutter_application_1/models/journal_entry.dart';
import 'package:flutter_application_1/models/task.dart';
import 'package:flutter_application_1/models/task_list.dart';
import 'package:flutter_application_1/pages/calendar_page.dart';
import 'package:flutter_application_1/pages/habit_detail_page.dart';
import 'package:flutter_application_1/pages/inbox_page.dart';
import 'package:flutter_application_1/pages/journal_detail_page.dart';
import 'package:flutter_application_1/pages/scheduler_page.dart';
import 'package:flutter_application_1/pages/task_list_page.dart';
import 'package:flutter_application_1/services/auth_service.dart';
import 'package:flutter_application_1/state/app_state.dart';

void main() {
  late Directory directory;
  late AppState state;

  Future<void> openBoxes() async {
    await Hive.openBox('settings');
    await Hive.openBox<Map>('day_plans');
    await Hive.openBox<Map>('analytics_events');
    await Hive.openBox<TaskList>('task_lists');
    await Hive.openBox<Habit>('habits');
    await Hive.openBox<JournalEntry>('journal_entries');
    await Hive.openBox<Achievement>('achievements');
    await AuthService.init();
  }

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('myhero_mvp_audit_');
    Hive.init(directory.path);
    Hive.registerAdapter(TaskAdapter());
    Hive.registerAdapter(TaskListAdapter());
    Hive.registerAdapter(HabitAdapter());
    Hive.registerAdapter(JournalEntryAdapter());
    Hive.registerAdapter(AchievementAdapter());
    Hive.registerAdapter(AchievementTypeAdapter());
    await openBoxes();
  });

  setUp(() async {
    await Hive.box('settings').clear();
    await Hive.box<Map>('day_plans').clear();
    await Hive.box<Map>('analytics_events').clear();
    await Hive.box<TaskList>('task_lists').clear();
    await Hive.box<Habit>('habits').clear();
    await Hive.box<JournalEntry>('journal_entries').clear();
    await Hive.box<Achievement>('achievements').clear();
    await Hive.box<String>('authBox').clear();
    state = AppState();
    state.notificationsEnabled = false;
  });
  tearDown(() => state.dispose());
  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  Future<void> reopen() async {
    state.dispose();
    await Hive.close();
    await openBoxes();
    state = AppState(currentUser: AuthService.currentUser());
  }

  Habit habit({List<DateTime>? dates}) => Habit(
    id: 'habit',
    title: 'Read',
    colorValue: Colors.blue.toARGB32(),
    iconCodePoint: Icons.book.codePoint,
    iconFontFamily: Icons.book.fontFamily!,
    completedDates: dates,
  );

  Future<void> showPage(
    WidgetTester tester,
    Widget page, {
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(home: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  test(
    'earned XP survives closing and reopening the browser storage',
    () async {
      state.addXp(50);
      await reopen();
      expect(state.xpEarned, 50);
    },
  );

  test('local sign-in and sign-out keep the same workspace progress', () async {
    state.addXp(80);
    state.exchangeXpForCoins(2);
    await AuthService.signUp('tester', 'test-password');
    await AuthService.signIn('tester', 'test-password');
    state.setUser('tester');
    expect(state.xpEarned, 80);
    expect(state.coins, 2);
    await AuthService.signOut();
    state.setUser(null);
    await reopen();
    expect(state.xpEarned, 80);
    expect(state.coins, 2);
  });

  test(
    'a purchased booster persists and cannot charge a second time',
    () async {
      state.addXp(100);
      expect(state.exchangeXpForCoins(5), isTrue);
      expect(state.purchaseItem('xp_booster', 3), isTrue);
      final xp = state.xpEarned;
      final coins = state.coins;
      await reopen();
      expect(state.isPurchased('xp_booster'), isTrue);
      expect(state.purchaseItem('xp_booster', 3), isFalse);
      expect(state.xpEarned, xp);
      expect(state.coins, coins);
    },
  );

  test('negative exchanges and purchases cannot create free currency', () {
    expect(state.exchangeXpForCoins(-5), isFalse);
    expect(state.purchaseItem('xp_booster', -3), isFalse);
    expect(state.xpBalance, 0);
    expect(state.coins, 0);
  });

  testWidgets('journal details repaint immediately after an edit', (
    tester,
  ) async {
    final entry = JournalEntry(
      id: 'edit',
      title: 'Before',
      content: 'Old content',
    );
    await tester.runAsync(() => state.addJournalEntry(entry));
    await showPage(tester, JournalDetailPage(entry: entry));
    await tester.runAsync(
      () => state.updateJournalEntry(
        entry,
        title: 'After',
        content: 'New content',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('After'), findsOneWidget);
    expect(find.text('New content'), findsOneWidget);
  });

  testWidgets(
    'failed journal storage keeps the form open and does not award XP',
    (tester) async {
      await showPage(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showJournalDialog(context),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'Save failure');
      await tester.enterText(find.byType(TextField).at(1), 'Unsaved text');
      await tester.runAsync(
        () => Hive.box<JournalEntry>('journal_entries').close(),
      );
      await tester.tap(find.text('Создать'));
      await tester.pumpAndSettle();
      expect(
        find.text('Не удалось сохранить. Попробуйте ещё раз.'),
        findsOneWidget,
      );
      expect(find.text('Save failure'), findsOneWidget);
      expect(state.journalEntries, isEmpty);
      expect(state.xpEarned, 0);
      await tester.runAsync(
        () => Hive.openBox<JournalEntry>('journal_entries'),
      );
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'a fresh habit does not lose a life after a reload on its creation day',
    () async {
      await state.addHabit(habit());
      await reopen();
      expect(state.habits.single.lives, 3);
    },
  );

  test(
    'undo and redo of day seven cannot repeatedly farm a bonus coin',
    () async {
      final today = DateUtils.dateOnly(DateTime.now());
      final h = habit(
        dates: List.generate(6, (i) => today.subtract(Duration(days: i + 1))),
      );
      await state.addHabit(h);
      await state.toggleHabitDay(h, today);
      expect(state.coins, 1);
      await state.toggleHabitDay(h, today);
      await state.toggleHabitDay(h, today);
      expect(state.coins, 1);
      expect(
        state.achievements.firstWhere((a) => a.id == 'habit_7_days').isUnlocked,
        isTrue,
      );
    },
  );

  test('a streak ending yesterday remains active before checking today', () {
    final today = DateUtils.dateOnly(DateTime.now());
    expect(
      state.habitCurrentStreak(
        habit(
          dates: [
            today.subtract(const Duration(days: 1)),
            today.subtract(const Duration(days: 2)),
          ],
        ),
      ),
      2,
    );
  });

  test('habit completion cannot be recorded in the future', () async {
    final h = habit();
    await state.addHabit(h);
    await expectLater(
      state.toggleHabitDay(h, DateTime.now().add(const Duration(days: 1))),
      throwsArgumentError,
    );
    expect(h.completedDates, isEmpty);
  });

  test(
    'productivity uses actual completion, including tasks with no planned date',
    () async {
      final task = Task(
        id: 'task',
        title: 'Done now',
        date: DateTime.now().subtract(const Duration(days: 4)),
      );
      await state.addTaskToInbox(task);
      await state.toggleDone(task, true);
      expect(state.completedCountOn(DateTime.now()), 1);
      expect(state.completedCountOn(task.date!), 0);
    },
  );

  test('the mandatory Inbox cannot be deleted', () async {
    await expectLater(
      state.deleteList(state.lists.indexWhere((l) => l.id == AppState.inboxId)),
      throwsStateError,
    );
    expect(state.inboxList.id, AppState.inboxId);
    expect(state.currentList, isNotNull);
  });

  test(
    'reserved session names cannot overwrite a local login session',
    () async {
      await expectLater(
        AuthService.signUp('__current_user', 'password'),
        throwsArgumentError,
      );
      expect(AuthService.currentUser(), isNull);
    },
  );

  test('local account names are trimmed consistently', () async {
    await AuthService.signUp(' tester ', 'password');
    await AuthService.signIn('tester', 'password');
    expect(AuthService.currentUser(), 'tester');
  });

  testWidgets('Inbox renders an added task and supports completion', (
    tester,
  ) async {
    await tester.runAsync(
      () =>
          state.addTaskToInbox(Task(id: 'inbox-task', title: 'Inbox scenario')),
    );
    await showPage(tester, const InboxPage());
    expect(tester.takeException(), isNull);
    expect(find.text('Inbox scenario'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.byType(Checkbox));
      for (var i = 0; i < 100 && !state.inboxList.tasks.single.isDone; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await Hive.box<TaskList>('task_lists').flush();
      await Hive.box<Map>('analytics_events').flush();
    });
    await tester.pumpAndSettle();
    expect(state.inboxList.tasks.single.isDone, isTrue);
  });

  testWidgets('a populated task list renders search and task rows', (
    tester,
  ) async {
    await tester.runAsync(
      () => state.addTask(
        Task(id: 'home-task', title: 'Home scenario'),
        listId: 'home',
      ),
    );
    state.selectListById('home');
    await showPage(tester, TaskListPage(listIndex: state.selectedListIndex));
    expect(tester.takeException(), isNull);
    expect(find.text('Home scenario'), findsOneWidget);
  });

  testWidgets('calendar creation starts on the selected day', (tester) async {
    await showPage(tester, const CalendarPage());
    await tester.tap(find.text('20').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('calendar-add-task')));
    await tester.pumpAndSettle();
    final now = DateTime.now();
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(
          '20.${now.month.toString().padLeft(2, '0')}.${now.year}',
        ),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  for (final dialog in [
    (name: 'habit', open: showHabitDialog),
    (name: 'journal', open: showJournalDialog),
  ]) {
    testWidgets(
      '${dialog.name} form remains usable with the phone keyboard open',
      (tester) async {
        await showPage(
          tester,
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => dialog.open(context),
                child: const Text('Open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 320);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('habit details scroll on a short landscape display', (
    tester,
  ) async {
    final h = habit();
    await tester.runAsync(() => state.addHabit(h));
    await showPage(
      tester,
      HabitDetailPage(habit: h),
      size: const Size(844, 390),
    );
    expect(tester.takeException(), isNull);
  });

  Future<void> submitCredentials(WidgetTester tester, String button) async {
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'pilot-tester');
    await tester.enterText(fields.at(1), 'pilot-test-password');
    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(ElevatedButton, button));
      await Hive.box<String>('authBox').flush();
      await Hive.box('settings').flush();
    });
    await tester.pumpAndSettle();
  }

  testWidgets('onboarding registers and signs in a new participant', (
    tester,
  ) async {
    await showPage(tester, const OnboardingPage(), size: const Size(1200, 900));
    expect(find.byType(MainPage), findsNothing);
    await tester.tap(find.text('Зарегистрироваться'));
    await tester.pumpAndSettle();
    expect(find.text('Введите логин и пароль'), findsOneWidget);
    expect(AuthService.currentUser(), isNull);

    await submitCredentials(tester, 'Зарегистрироваться');
    expect(find.byType(MainPage), findsOneWidget);
    expect(state.currentUser, 'pilot-tester');
    expect(Hive.box('settings').get('seenOnboarding'), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(reopen);
    await showPage(tester, const OnboardingPage(), size: const Size(1200, 900));
    expect(find.byType(MainPage), findsOneWidget);
    expect(state.currentUser, 'pilot-tester');
  });

  testWidgets('onboarding registers an existing guest without losing tasks', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await Hive.box('settings').put('seenOnboarding', true);
      await state.addTaskToInbox(
        Task(id: 'pilot-task', title: 'Пилотная задача'),
      );
    });
    await showPage(tester, const OnboardingPage(), size: const Size(1200, 900));
    expect(find.byType(MainPage), findsNothing);
    await submitCredentials(tester, 'Зарегистрироваться');
    expect(find.byType(MainPage), findsOneWidget);
    expect(state.taskById('pilot-task')?.title, 'Пилотная задача');
  });

  testWidgets('onboarding can sign in to a previously created account', (
    tester,
  ) async {
    await tester.runAsync(
      () => AuthService.signUp('pilot-tester', 'pilot-test-password'),
    );
    await showPage(tester, const OnboardingPage(), size: const Size(1200, 900));
    await submitCredentials(tester, 'Войти');
    expect(find.byType(MainPage), findsOneWidget);
    expect(state.currentUser, 'pilot-tester');
  });

  testWidgets(
    'export provides a manual copy fallback when clipboard is unavailable',
    (tester) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData')
            throw PlatformException(code: 'denied');
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await showPage(
        tester,
        const SchedulerPage(),
        size: const Size(1200, 1600),
      );
      await tester.runAsync(() async {
        await tester.tap(find.text('Экспорт JSON'));
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pumpAndSettle();
      expect(find.byType(SelectableText), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
