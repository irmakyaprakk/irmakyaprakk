import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Uygulama durumunu tutan ve cihazda (offline) saklayan merkezi depo.
class AppStore extends ChangeNotifier {
  AppStore(this._prefs) {
    _load();
  }

  static const _tasksKey = 'tasks';
  static const _habitsKey = 'habits';
  static const _pomodoroKey = 'pomodoro_sessions';
  static const _focusMinutesKey = 'pomodoro_focus_minutes';
  static const _durationsKey = 'pomodoro_durations';
  static const _themeKey = 'theme_mode';

  final SharedPreferences _prefs;

  final List<Task> tasks = [];
  final List<Habit> habits = [];

  /// Gün anahtarı -> o gün tamamlanan pomodoro sayısı.
  final Map<String, int> pomodoroSessions = {};

  /// Gün anahtarı -> o gün tamamlanan odak dakikası.
  final Map<String, int> focusMinutes = {};

  /// Pomodoro aşama süreleri (dakika); kullanıcı ayarı, kalıcı.
  final Map<PomodoroPhase, int> pomodoroDurations = {
    for (final p in PomodoroPhase.values) p: p.defaultMinutes,
  };

  ThemeMode themeMode = ThemeMode.system;

  int _idCounter = 0;
  String _newId() => '${DateTime.now().microsecondsSinceEpoch}-${_idCounter++}';

  Map<String, int> _readIntMap(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return {};
    return (jsonDecode(raw) as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, v as int),
    );
  }

  void _load() {
    final t = _prefs.getString(_tasksKey);
    if (t != null) {
      tasks.addAll(
        (jsonDecode(t) as List).map(
          (e) => Task.fromJson(e as Map<String, dynamic>),
        ),
      );
    }
    final h = _prefs.getString(_habitsKey);
    if (h != null) {
      habits.addAll(
        (jsonDecode(h) as List).map(
          (e) => Habit.fromJson(e as Map<String, dynamic>),
        ),
      );
    }
    pomodoroSessions.addAll(_readIntMap(_pomodoroKey));
    focusMinutes.addAll(_readIntMap(_focusMinutesKey));
    for (final e in _readIntMap(_durationsKey).entries) {
      final phase = PomodoroPhase.values
          .where((p) => p.name == e.key)
          .firstOrNull;
      if (phase != null && e.value >= 1 && e.value <= 120) {
        pomodoroDurations[phase] = e.value;
      }
    }
    themeMode = ThemeMode.values[_prefs.getInt(_themeKey) ?? 0];
  }

  Future<void> _save() async {
    await _prefs.setString(
      _tasksKey,
      jsonEncode(tasks.map((e) => e.toJson()).toList()),
    );
    await _prefs.setString(
      _habitsKey,
      jsonEncode(habits.map((e) => e.toJson()).toList()),
    );
    await _prefs.setString(_pomodoroKey, jsonEncode(pomodoroSessions));
    await _prefs.setString(_focusMinutesKey, jsonEncode(focusMinutes));
    await _prefs.setString(
      _durationsKey,
      jsonEncode(pomodoroDurations.map((k, v) => MapEntry(k.name, v))),
    );
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  // ---------- Tema ----------
  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    _prefs.setInt(_themeKey, mode.index);
    notifyListeners();
  }

  // ---------- Görevler ----------

  /// Önce tamamlanmamışlar; sonra önceliğe, son tarihe göre sıralı.
  List<Task> get sortedTasks {
    final list = [...tasks];
    list.sort((a, b) {
      if (a.done != b.done) return a.done ? 1 : -1;
      final p = b.priority.index.compareTo(a.priority.index);
      if (p != 0) return p;
      if (a.dueDate != null && b.dueDate != null) {
        return a.dueDate!.compareTo(b.dueDate!);
      }
      if (a.dueDate != null) return -1;
      if (b.dueDate != null) return 1;
      return a.createdAt.compareTo(b.createdAt);
    });
    return list;
  }

  void addTask(String title, Priority priority, DateTime? dueDate) {
    tasks.add(
      Task(id: _newId(), title: title, priority: priority, dueDate: dueDate),
    );
    _changed();
  }

  void updateTask(
    Task task, {
    required String title,
    required Priority priority,
    required DateTime? dueDate,
  }) {
    task
      ..title = title
      ..priority = priority
      ..dueDate = dueDate;
    _changed();
  }

  void toggleTask(Task task) {
    task.done = !task.done;
    _changed();
  }

  void removeTask(Task task) {
    tasks.remove(task);
    _changed();
  }

  void insertTask(Task task) {
    tasks.add(task);
    _changed();
  }

  void clearCompletedTasks() {
    tasks.removeWhere((t) => t.done);
    _changed();
  }

  // ---------- Alışkanlıklar ----------
  void addHabit(String name, String emoji) {
    habits.add(Habit(id: _newId(), name: name, emoji: emoji));
    _changed();
  }

  void toggleHabitDay(Habit habit, DateTime day) {
    final key = dayKey(day);
    if (!habit.completedDays.remove(key)) habit.completedDays.add(key);
    _changed();
  }

  void removeHabit(Habit habit) {
    habits.remove(habit);
    _changed();
  }

  // ---------- Pomodoro ----------
  int get todayPomodoros => pomodoroSessions[dayKey(DateTime.now())] ?? 0;

  int get todayFocusMinutes => focusMinutes[dayKey(DateTime.now())] ?? 0;

  int get totalPomodoros => pomodoroSessions.values.fold(0, (a, b) => a + b);

  /// Tamamlanan bir odak seansını, o anki süresiyle birlikte kaydeder.
  void recordPomodoro() {
    final key = dayKey(DateTime.now());
    pomodoroSessions[key] = (pomodoroSessions[key] ?? 0) + 1;
    focusMinutes[key] =
        (focusMinutes[key] ?? 0) + pomodoroDurations[PomodoroPhase.focus]!;
    _changed();
  }

  void setPomodoroDurations(Map<PomodoroPhase, int> durations) {
    pomodoroDurations.addAll(durations);
    _changed();
  }
}

/// Depoyu widget ağacına sağlayan basit InheritedNotifier.
class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child})
    : super(notifier: store);

  static AppStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}
