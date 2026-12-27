import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../store.dart';
import '../widgets/format.dart';

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // Son 7 gün (soldan sağa: 6 gün önce -> bugün)
    final days = [
      for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i)),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Alışkanlıklar')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'habits',
        onPressed: () => _showAddHabit(context),
        icon: const Icon(Icons.add),
        label: const Text('Alışkanlık'),
      ),
      body: store.habits.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'Her gün yapmak istediğin şeyleri ekle:\nsu içmek, kitap okumak, spor…',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
              itemCount: store.habits.length,
              itemBuilder: (context, i) {
                final h = store.habits[i];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(h.emoji, style: const TextStyle(fontSize: 24)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                h.name,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            Chip(
                              avatar: const Text('🔥'),
                              label: Text('${h.streak()} gün'),
                              visualDensity: VisualDensity.compact,
                            ),
                            PopupMenuButton<String>(
                              onSelected: (v) {
                                if (v == 'delete') {
                                  _confirmDelete(context, store, h);
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Sil'),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (final d in days)
                              _DayToggle(
                                label: weekdayShort[d.weekday - 1],
                                day: d.day,
                                done: h.isDoneOn(d),
                                isToday: d == today,
                                onTap: () => store.toggleHabitDay(h, d),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AppStore store,
    Habit h,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('"${h.name}" silinsin mi?'),
        content: const Text('Bu alışkanlığın tüm geçmişi silinecek.'),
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
    if (ok == true) store.removeHabit(h);
  }

  Future<void> _showAddHabit(BuildContext context) {
    final store = StoreScope.of(context);
    final controller = TextEditingController();
    const emojis = ['✅', '💧', '📚', '🏃', '🧘', '🥗', '😴', '✍️', '💻', '🎵'];
    var emoji = emojis.first;

    void submit(BuildContext c) {
      final name = controller.text.trim();
      if (name.isEmpty) return;
      store.addHabit(name, emoji);
      Navigator.pop(c);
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
                'Yeni alışkanlık',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Alışkanlık adı',
                  hintText: 'örn. 2 litre su iç',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) => submit(sheetContext),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final e in emojis)
                    ChoiceChip(
                      label: Text(e, style: const TextStyle(fontSize: 20)),
                      selected: emoji == e,
                      onSelected: (_) => setSheetState(() => emoji = e),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => submit(sheetContext),
                child: const Text('Ekle'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayToggle extends StatelessWidget {
  const _DayToggle({
    required this.label,
    required this.day,
    required this.done,
    required this.isToday,
    required this.onTap,
  });

  final String label;
  final int day;
  final bool done;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
            color: isToday ? cs.primary : cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Semantics(
          button: true,
          checked: done,
          label: '$day. gün',
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? cs.primary : Colors.transparent,
                border: Border.all(
                  color: isToday ? cs.primary : cs.outlineVariant,
                  width: isToday ? 2 : 1,
                ),
              ),
              child: done
                  ? Icon(Icons.check, size: 18, color: cs.onPrimary)
                  : Text('$day', style: const TextStyle(fontSize: 12)),
            ),
          ),
        ),
      ],
    );
  }
}
