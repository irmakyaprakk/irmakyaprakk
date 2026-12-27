import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../store.dart';

class PomodoroScreen extends StatefulWidget {
  const PomodoroScreen({super.key});

  @override
  State<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends State<PomodoroScreen> {
  static const _sessionsBeforeLongBreak = 4;

  late AppStore _store;
  PomodoroPhase _phase = PomodoroPhase.focus;
  Duration? _remaining;
  Timer? _timer;

  /// Bitiş anı; uygulama arka plandayken de süre doğru hesaplansın diye.
  DateTime? _endsAt;
  int _completedInCycle = 0;

  Duration get _total => Duration(minutes: _store.pomodoroDurations[_phase]!);
  bool get _running => _timer != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _store = StoreScope.of(context);
    _remaining ??= _total;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _endsAt = DateTime.now().add(_remaining!);
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
    setState(() {});
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _pause() => setState(_stopTimer);

  void _reset() {
    _stopTimer();
    setState(() => _remaining = _total);
  }

  void _setPhase(PomodoroPhase p) {
    _stopTimer();
    setState(() {
      _phase = p;
      _remaining = _total;
    });
  }

  void _tick() {
    final left = _endsAt!.difference(DateTime.now());
    if (left <= Duration.zero) {
      _finishPhase();
    } else {
      setState(() => _remaining = left);
    }
  }

  void _finishPhase() {
    _stopTimer();
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);

    final finished = _phase;
    PomodoroPhase next;
    if (finished == PomodoroPhase.focus) {
      _store.recordPomodoro();
      _completedInCycle++;
      if (_completedInCycle >= _sessionsBeforeLongBreak) {
        _completedInCycle = 0;
        next = PomodoroPhase.longBreak;
      } else {
        next = PomodoroPhase.shortBreak;
      }
    } else {
      next = PomodoroPhase.focus;
    }

    setState(() {
      _phase = next;
      _remaining = _total;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          finished == PomodoroPhase.focus
              ? 'Harika! Odak seansı bitti, şimdi ${next.label.toLowerCase()} zamanı.'
              : 'Mola bitti, odaklanma zamanı!',
        ),
      ),
    );
  }

  /// "Atla": seansı saymadan sonraki aşamaya geç.
  void _skip() => _setPhase(
    _phase == PomodoroPhase.focus
        ? PomodoroPhase.shortBreak
        : PomodoroPhase.focus,
  );

  String _fmt(Duration d) {
    final totalSec = (d.inMilliseconds / 1000).ceil();
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _openSettings() async {
    final temp = Map<PomodoroPhase, int>.from(_store.pomodoroDurations);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setDialogState) => AlertDialog(
          title: const Text('Süreler (dakika)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final p in PomodoroPhase.values)
                Row(
                  children: [
                    Expanded(child: Text(p.label)),
                    IconButton(
                      tooltip: 'Azalt',
                      icon: const Icon(Icons.remove),
                      onPressed: temp[p]! > 1
                          ? () => setDialogState(() => temp[p] = temp[p]! - 1)
                          : null,
                    ),
                    SizedBox(
                      width: 32,
                      child: Text('${temp[p]}', textAlign: TextAlign.center),
                    ),
                    IconButton(
                      tooltip: 'Artır',
                      icon: const Icon(Icons.add),
                      onPressed: temp[p]! < 120
                          ? () => setDialogState(() => temp[p] = temp[p]! + 1)
                          : null,
                    ),
                  ],
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      _store.setPomodoroDurations(temp);
      _reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final remaining = _remaining!;
    final progress =
        1 - remaining.inMilliseconds / _total.inMilliseconds.clamp(1, 1 << 31);
    final ringColor = _phase == PomodoroPhase.focus ? cs.primary : cs.tertiary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pomodoro'),
        actions: [
          IconButton(
            tooltip: 'Süreleri ayarla',
            icon: const Icon(Icons.tune),
            onPressed: _openSettings,
          ),
        ],
      ),
      // Küçük ekranlarda / yatay modda taşmasın diye kaydırılabilir.
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final ring = (constraints.maxHeight * 0.4).clamp(160.0, 260.0);
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 32,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SegmentedButton<PomodoroPhase>(
                      segments: [
                        for (final p in PomodoroPhase.values)
                          ButtonSegment(value: p, label: Text(p.label)),
                      ],
                      selected: {_phase},
                      showSelectedIcon: false,
                      onSelectionChanged: (s) => _setPhase(s.first),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: ring,
                      height: ring,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 12,
                            color: ringColor,
                            backgroundColor: cs.surfaceContainerHighest,
                            strokeCap: StrokeCap.round,
                          ),
                          Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FittedBox(
                                  child: Text(
                                    _fmt(remaining),
                                    style: theme.textTheme.displayLarge
                                        ?.copyWith(
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                          fontWeight: FontWeight.w300,
                                        ),
                                  ),
                                ),
                                Text(
                                  _phase.label,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: ringColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _sessionsBeforeLongBreak; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(
                              i < _completedInCycle
                                  ? Icons.circle
                                  : Icons.circle_outlined,
                              size: 12,
                              color: cs.primary,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton.filledTonal(
                          tooltip: 'Sıfırla',
                          iconSize: 28,
                          onPressed: _reset,
                          icon: const Icon(Icons.restart_alt),
                        ),
                        const SizedBox(width: 24),
                        SizedBox(
                          width: 88,
                          height: 88,
                          child: FloatingActionButton.large(
                            heroTag: 'pomodoro',
                            tooltip: _running ? 'Duraklat' : 'Başlat',
                            onPressed: _running ? _pause : _start,
                            child: Icon(
                              _running ? Icons.pause : Icons.play_arrow,
                              size: 40,
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                        IconButton.filledTonal(
                          tooltip: 'Atla',
                          iconSize: 28,
                          onPressed: _skip,
                          icon: const Icon(Icons.skip_next),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _Stat(
                              value: '${store.todayPomodoros}',
                              label: 'Bugün',
                            ),
                            _Stat(
                              value: '${store.todayFocusMinutes} dk',
                              label: 'Bugünkü odak',
                            ),
                            _Stat(
                              value: '${store.totalPomodoros}',
                              label: 'Toplam',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
