import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:odak/main.dart';
import 'package:odak/models.dart';
import 'package:odak/store.dart';
import 'package:odak/widgets/format.dart';

Future<AppStore> freshStore([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return AppStore(await SharedPreferences.getInstance());
}

void main() {
  group('Habit.streak', () {
    test('bugün dahil kesintisiz günleri sayar', () {
      final now = DateTime(2026, 11, 13);
      final h = Habit(
        id: '1',
        name: 'Su',
        emoji: '💧',
        completedDays: {'2026-11-13', '2026-11-12', '2026-11-11', '2026-11-09'},
      );
      expect(h.streak(now), 3);
    });

    test('bugün yapılmadıysa dünden saymaya devam eder', () {
      final now = DateTime(2026, 11, 13);
      final h = Habit(
        id: '1',
        name: 'Su',
        emoji: '💧',
        completedDays: {'2026-11-12', '2026-11-11'},
      );
      expect(h.streak(now), 2);
    });
  });

  test('formatDue göreli metin üretir', () {
    final now = DateTime(2026, 11, 13, 15);
    expect(formatDue(DateTime(2026, 11, 13), now), 'Bugün');
    expect(formatDue(DateTime(2026, 11, 14), now), 'Yarın');
    expect(formatDue(DateTime(2026, 11, 10), now), '3 gün gecikti');
  });

  test('store verileri kaydeder ve yeniden yükler', () async {
    final store = await freshStore();
    store.addTask('Rapor yaz', Priority.high, null);
    store.addHabit('Kitap oku', '📚');
    store.toggleHabitDay(store.habits.first, DateTime.now());
    store.recordPomodoro();
    await Future<void>.delayed(Duration.zero);

    final reloaded = AppStore(await SharedPreferences.getInstance());
    expect(reloaded.tasks.single.title, 'Rapor yaz');
    expect(reloaded.tasks.single.priority, Priority.high);
    expect(reloaded.habits.single.isDoneOn(DateTime.now()), isTrue);
    expect(reloaded.todayPomodoros, 1);
    expect(reloaded.todayFocusMinutes, 25);
  });

  test('pomodoro süreleri kalıcıdır ve odak dakikası doğru sayılır', () async {
    final store = await freshStore();
    store.setPomodoroDurations({PomodoroPhase.focus: 50});
    store.recordPomodoro();
    store.setPomodoroDurations({PomodoroPhase.focus: 30});
    store.recordPomodoro();
    await Future<void>.delayed(Duration.zero);

    final reloaded = AppStore(await SharedPreferences.getInstance());
    expect(reloaded.pomodoroDurations[PomodoroPhase.focus], 30);
    expect(reloaded.pomodoroDurations[PomodoroPhase.shortBreak], 5);
    expect(reloaded.todayFocusMinutes, 80);
  });

  test('görevler önce açık, sonra önceliğe göre sıralanır', () async {
    final store = await freshStore();
    store.addTask('düşük', Priority.low, null);
    store.addTask('yüksek', Priority.high, null);
    store.addTask('bitti', Priority.high, null);
    store.toggleTask(store.tasks.last);
    expect(store.sortedTasks.map((t) => t.title), ['yüksek', 'düşük', 'bitti']);
  });

  testWidgets('görev ekleme akışı', (tester) async {
    final store = await freshStore();
    await tester.pumpWidget(OdakApp(store: store));

    await tester.tap(find.text('Görevler'));
    await tester.pumpAndSettle();
    expect(find.text('Görev yok. + ile yeni görev ekle.'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton).hitTestable());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Sunum hazırla');
    await tester.tap(find.text('Ekle'));
    await tester.pumpAndSettle();

    expect(find.text('Sunum hazırla'), findsOneWidget);
    expect(store.tasks.single.title, 'Sunum hazırla');
  });

  testWidgets('pomodoro kayıtlı süreyle açılır, başlar ve duraklar', (
    tester,
  ) async {
    final store = await freshStore({'pomodoro_durations': '{"focus":40}'});
    await tester.pumpWidget(OdakApp(store: store));
    await tester.tap(find.text('Pomodoro').last);
    await tester.pumpAndSettle();

    expect(find.text('40:00'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    expect(find.byIcon(Icons.pause), findsOneWidget);
    await tester.tap(find.byIcon(Icons.pause));
    await tester.pump();
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
  });
}
