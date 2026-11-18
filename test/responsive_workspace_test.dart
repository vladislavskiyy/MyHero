import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';

import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/achievement.dart';
import 'package:flutter_application_1/models/habit.dart';
import 'package:flutter_application_1/models/journal_entry.dart';
import 'package:flutter_application_1/models/task.dart';
import 'package:flutter_application_1/models/task_list.dart';
import 'package:flutter_application_1/pages/journal_page.dart';
import 'package:flutter_application_1/state/app_state.dart';
import 'package:flutter_application_1/widgets/day_plan_editor.dart';

void main() {
  late Directory directory;
  late AppState state;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('myhero_responsive_');
    Hive.init(directory.path);
    Hive.registerAdapter(TaskAdapter());
    Hive.registerAdapter(TaskListAdapter());
    Hive.registerAdapter(HabitAdapter());
    Hive.registerAdapter(JournalEntryAdapter());
    Hive.registerAdapter(AchievementAdapter());
    Hive.registerAdapter(AchievementTypeAdapter());
    await Hive.openBox('settings');
    await Hive.openBox<Map>('day_plans');
    await Hive.openBox<Map>('analytics_events');
    await Hive.openBox<TaskList>('task_lists');
    await Hive.openBox<Habit>('habits');
    await Hive.openBox<JournalEntry>('journal_entries');
    await Hive.openBox<Achievement>('achievements');
  });

  setUp(() {
    state = AppState();
    state.notificationsEnabled = false;
  });

  tearDown(() => state.dispose());
  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  Future<void> launch(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(home: const MainPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('resizing keeps an unsaved budget while switching navigation', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await launch(tester, const Size(1600, 1000));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.semantics.byLabel(RegExp('Календарь')), findsOneWidget);
    final plan = find.byType(DayPlanEditor);
    final budget = find.descendant(of: plan, matching: find.byType(TextField));
    expect(
      tester.getTopLeft(plan).dx,
      greaterThan(tester.getTopLeft(find.text('Рабочий список дня')).dx + 400),
    );
    await tester.enterText(budget, '75');

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.widget<TextField>(budget).controller!.text, '75');
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('calendar keeps its selected day when columns collapse', (
    tester,
  ) async {
    await launch(tester, const Size(1600, 1000));
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Календарь'),
      ),
    );
    await tester.pumpAndSettle();
    final month = find.byKey(const ValueKey('calendar-month'));
    final agenda = find.byKey(const ValueKey('calendar-agenda'));
    expect(
      tester.getRect(agenda).left,
      greaterThan(tester.getRect(month).right),
    );
    await tester.tap(
      find.descendant(of: month, matching: find.text('15')).first,
    );
    await tester.pumpAndSettle();
    final selectedDate = '15.${DateTime.now().month}.${DateTime.now().year}';
    expect(find.text(selectedDate), findsOneWidget);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.text(selectedDate), findsOneWidget);
    expect(
      tester.getRect(agenda).top,
      greaterThan(tester.getRect(month).bottom),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact sidebar and a short landscape calendar remain usable', (
    tester,
  ) async {
    await launch(tester, const Size(1024, 768));
    expect(
      tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
      isFalse,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Календарь'),
      ),
    );
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('calendar-month')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('signed-in profile fits both columns and a phone', (
    tester,
  ) async {
    state.setUser('desktop-tester');
    await launch(tester, const Size(1600, 1000));
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Профиль'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Статистика'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Действия')).dx,
      greaterThan(tester.getTopLeft(find.text('Статистика')).dx),
    );
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.text('desktop-tester'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tool routes stay inside the sidebar across resizing and back', (
    tester,
  ) async {
    await launch(tester, const Size(1600, 1000));
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Инструменты'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Личный дневник'));
    await tester.pumpAndSettle();
    expect(find.byType(JournalPage), findsOneWidget);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.byType(JournalPage), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Выберите инструмент'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
