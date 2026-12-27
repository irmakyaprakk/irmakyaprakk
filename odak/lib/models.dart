/// Veri modelleri: görevler ve alışkanlıklar.
library;

enum Priority { low, medium, high }

extension PriorityLabel on Priority {
  String get label => switch (this) {
    Priority.low => 'Düşük',
    Priority.medium => 'Orta',
    Priority.high => 'Yüksek',
  };
}

enum PomodoroPhase { focus, shortBreak, longBreak }

extension PomodoroPhaseLabel on PomodoroPhase {
  String get label => switch (this) {
    PomodoroPhase.focus => 'Odaklan',
    PomodoroPhase.shortBreak => 'Kısa mola',
    PomodoroPhase.longBreak => 'Uzun mola',
  };

  int get defaultMinutes => switch (this) {
    PomodoroPhase.focus => 25,
    PomodoroPhase.shortBreak => 5,
    PomodoroPhase.longBreak => 15,
  };
}

/// Tarihi gün bazında anahtar olarak saklamak için 'yyyy-mm-dd' formatı.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class Task {
  Task({
    required this.id,
    required this.title,
    this.priority = Priority.medium,
    this.dueDate,
    this.done = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  String title;
  Priority priority;
  DateTime? dueDate;
  bool done;
  final DateTime createdAt;

  bool get isOverdue {
    if (done || dueDate == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return dueDate!.isBefore(today);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'priority': priority.index,
    'dueDate': dueDate?.toIso8601String(),
    'done': done,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Task.fromJson(Map<String, dynamic> j) => Task(
    id: j['id'] as String,
    title: j['title'] as String,
    priority: Priority.values[(j['priority'] as int?) ?? 1],
    dueDate: j['dueDate'] == null
        ? null
        : DateTime.parse(j['dueDate'] as String),
    done: (j['done'] as bool?) ?? false,
    createdAt: DateTime.parse(j['createdAt'] as String),
  );
}

class Habit {
  Habit({
    required this.id,
    required this.name,
    required this.emoji,
    Set<String>? completedDays,
  }) : completedDays = completedDays ?? <String>{};

  final String id;
  String name;
  String emoji;

  /// Tamamlanan günlerin 'yyyy-mm-dd' anahtarları.
  final Set<String> completedDays;

  bool isDoneOn(DateTime day) => completedDays.contains(dayKey(day));

  /// Bugünden (bugün henüz yapılmadıysa dünden) geriye doğru kesintisiz seri.
  int streak([DateTime? now]) {
    final n = now ?? DateTime.now();
    var day = DateTime(n.year, n.month, n.day);
    if (!isDoneOn(day)) day = day.subtract(const Duration(days: 1));
    var count = 0;
    while (isDoneOn(day)) {
      count++;
      day = day.subtract(const Duration(days: 1));
    }
    return count;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'emoji': emoji,
    'completedDays': completedDays.toList()..sort(),
  };

  factory Habit.fromJson(Map<String, dynamic> j) => Habit(
    id: j['id'] as String,
    name: j['name'] as String,
    emoji: (j['emoji'] as String?) ?? '✅',
    completedDays: ((j['completedDays'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
  );
}
