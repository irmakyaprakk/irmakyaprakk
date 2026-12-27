import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../store.dart';
import '../widgets/format.dart';

/// Günün özet ekranı: selamlama, ilerleme ve kısa listeler.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  String _greeting(DateTime now) {
    final h = now.hour;
    if (h < 6) return 'İyi geceler';
    if (h < 12) return 'Günaydın';
    if (h < 18) return 'İyi günler';
    return 'İyi akşamlar';
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final theme = Theme.of(context);
    final now = DateTime.now();

    final openTasks = store.sortedTasks.where((t) => !t.done).toList();
    final doneHabits = store.habits.where((h) => h.isDoneOn(now)).length;
    final habitProgress = store.habits.isEmpty
        ? 0.0
        : doneHabits / store.habits.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Odak'),
        actions: [
          PopupMenuButton<ThemeMode>(
            tooltip: 'Tema',
            icon: const Icon(Icons.brightness_6_outlined),
            initialValue: store.themeMode,
            onSelected: store.setThemeMode,
            itemBuilder: (_) => const [
              PopupMenuItem(value: ThemeMode.system, child: Text('Sistem')),
              PopupMenuItem(value: ThemeMode.light, child: Text('Açık')),
              PopupMenuItem(value: ThemeMode.dark, child: Text('Koyu')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('${_greeting(now)} 👋', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            formatLongDate(now),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.checklist,
                  value: '${openTasks.length}',
                  label: 'Açık görev',
                  onTap: () => onNavigate(1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.repeat,
                  value: '$doneHabits/${store.habits.length}',
                  label: 'Alışkanlık',
                  onTap: () => onNavigate(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.timer,
                  value: '${store.todayPomodoros}',
                  label: 'Pomodoro',
                  onTap: () => onNavigate(3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text('Bugünkü alışkanlıklar', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (store.habits.isEmpty)
            _EmptyHint(
              text: 'Henüz alışkanlık yok.',
              action: 'Ekle',
              onTap: () => onNavigate(2),
            )
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: habitProgress,
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (final h in store.habits)
                    CheckboxListTile(
                      value: h.isDoneOn(now),
                      onChanged: (_) => store.toggleHabitDay(h, now),
                      title: Text('${h.emoji}  ${h.name}'),
                      subtitle: Text('🔥 ${h.streak()} gün seri'),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          Text('Öncelikli görevler', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (openTasks.isEmpty)
            _EmptyHint(
              text: 'Açık görevin yok, harika!',
              action: 'Görev ekle',
              onTap: () => onNavigate(1),
            )
          else
            Card(
              child: Column(
                children: [
                  for (final t in openTasks.take(5))
                    CheckboxListTile(
                      value: t.done,
                      onChanged: (_) => store.toggleTask(t),
                      title: Text(t.title),
                      subtitle: t.dueDate == null
                          ? null
                          : Text(
                              formatDue(t.dueDate!),
                              style: TextStyle(
                                color: t.isOverdue
                                    ? theme.colorScheme.error
                                    : null,
                              ),
                            ),
                      secondary: PriorityDot(priority: t.priority),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: theme.colorScheme.onPrimaryContainer),
              const SizedBox(height: 8),
              Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({
    required this.text,
    required this.action,
    required this.onTap,
  });

  final String text;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(text),
        trailing: TextButton(onPressed: onTap, child: Text(action)),
      ),
    );
  }
}

class PriorityDot extends StatelessWidget {
  const PriorityDot({super.key, required this.priority});

  final Priority priority;

  static Color colorFor(Priority p) => switch (p) {
    Priority.high => Colors.red,
    Priority.medium => Colors.orange,
    Priority.low => Colors.green,
  };

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '${priority.label} öncelik',
      child: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: colorFor(priority),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
