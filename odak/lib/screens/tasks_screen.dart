import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../store.dart';
import '../widgets/format.dart';
import 'today_screen.dart' show PriorityDot;

enum _Filter { all, open, done }

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  _Filter _filter = _Filter.open;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final theme = Theme.of(context);
    final tasks = store.sortedTasks
        .where(
          (t) => switch (_filter) {
            _Filter.all => true,
            _Filter.open => !t.done,
            _Filter.done => t.done,
          },
        )
        .toList();
    final hasDone = store.tasks.any((t) => t.done);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Görevler'),
        actions: [
          if (hasDone)
            IconButton(
              tooltip: 'Tamamlananları temizle',
              icon: const Icon(Icons.cleaning_services_outlined),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Tamamlananları sil?'),
                    content: const Text(
                      'Tamamlanan tüm görevler kalıcı olarak silinecek.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(c, false),
                        child: const Text('Vazgeç'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(c, true),
                        child: const Text('Sil'),
                      ),
                    ],
                  ),
                );
                if (ok == true) store.clearCompletedTasks();
              },
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'tasks',
        onPressed: () => showTaskEditor(context),
        icon: const Icon(Icons.add),
        label: const Text('Görev'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SegmentedButton<_Filter>(
              segments: const [
                ButtonSegment(value: _Filter.open, label: Text('Açık')),
                ButtonSegment(value: _Filter.done, label: Text('Biten')),
                ButtonSegment(value: _Filter.all, label: Text('Tümü')),
              ],
              selected: {_filter},
              onSelectionChanged: (s) => setState(() => _filter = s.first),
            ),
          ),
          Expanded(
            child: tasks.isEmpty
                ? Center(
                    child: Text(
                      _filter == _Filter.done
                          ? 'Henüz tamamlanan görev yok.'
                          : 'Görev yok. + ile yeni görev ekle.',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 88),
                    itemCount: tasks.length,
                    itemBuilder: (context, i) {
                      final t = tasks[i];
                      return Dismissible(
                        key: ValueKey(t.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: theme.colorScheme.errorContainer,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child: Icon(
                            Icons.delete,
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                        onDismissed: (_) {
                          store.removeTask(t);
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text('"${t.title}" silindi'),
                                action: SnackBarAction(
                                  label: 'Geri al',
                                  onPressed: () => store.insertTask(t),
                                ),
                              ),
                            );
                        },
                        child: ListTile(
                          leading: Checkbox(
                            value: t.done,
                            onChanged: (_) => store.toggleTask(t),
                          ),
                          title: Text(
                            t.title,
                            style: t.done
                                ? TextStyle(
                                    decoration: TextDecoration.lineThrough,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  )
                                : null,
                          ),
                          subtitle: t.dueDate == null
                              ? null
                              : Row(
                                  children: [
                                    Icon(
                                      Icons.event,
                                      size: 14,
                                      color: t.isOverdue
                                          ? theme.colorScheme.error
                                          : null,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      formatDue(t.dueDate!),
                                      style: TextStyle(
                                        color: t.isOverdue
                                            ? theme.colorScheme.error
                                            : null,
                                      ),
                                    ),
                                  ],
                                ),
                          trailing: PriorityDot(priority: t.priority),
                          onTap: () => showTaskEditor(context, task: t),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Görev ekleme / düzenleme alt sayfası.
Future<void> showTaskEditor(BuildContext context, {Task? task}) {
  final store = StoreScope.of(context);
  final controller = TextEditingController(text: task?.title ?? '');
  var priority = task?.priority ?? Priority.medium;
  DateTime? due = task?.dueDate;

  void submit(BuildContext sheetContext) {
    final title = controller.text.trim();
    if (title.isEmpty) return;
    if (task == null) {
      store.addTask(title, priority, due);
    } else {
      store.updateTask(task, title: title, priority: priority, dueDate: due);
    }
    Navigator.pop(sheetContext);
  }

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setSheetState) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              task == null ? 'Yeni görev' : 'Görevi düzenle',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Ne yapılacak?',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => submit(sheetContext),
            ),
            const SizedBox(height: 16),
            Text('Öncelik', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<Priority>(
              segments: [
                for (final p in Priority.values)
                  ButtonSegment(value: p, label: Text(p.label)),
              ],
              selected: {priority},
              onSelectionChanged: (s) =>
                  setSheetState(() => priority = s.first),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.event),
                    label: Text(
                      due == null ? 'Son tarih ekle' : formatShortDate(due!),
                    ),
                    onPressed: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: due ?? now,
                        firstDate: DateTime(now.year - 1),
                        lastDate: DateTime(now.year + 5),
                      );
                      if (picked != null) setSheetState(() => due = picked);
                    },
                  ),
                ),
                if (due != null)
                  IconButton(
                    tooltip: 'Tarihi kaldır',
                    icon: const Icon(Icons.close),
                    onPressed: () => setSheetState(() => due = null),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => submit(sheetContext),
              child: Text(task == null ? 'Ekle' : 'Kaydet'),
            ),
          ],
        ),
      ),
    ),
  );
}
