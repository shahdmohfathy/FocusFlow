import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../services/goal_service.dart';

class FocusTimerScreen extends StatefulWidget {
  final int minutes;
  const FocusTimerScreen({super.key, this.minutes = 25});

  @override
  State<FocusTimerScreen> createState() => _FocusTimerScreenState();
}

class _FocusTimerScreenState extends State<FocusTimerScreen> {
  static const _presets = [5, 15, 25, 45, 60];
  static const _sounds = <String, String>{
    'none': 'Off',
    'rain': 'Rain',
    'lofi': 'Lo-fi',
  };
  static const _checklist = [
    'Phone on silent or Do Not Disturb',
    'Social media apps and tabs closed',
    'Water and snacks ready',
    'Desk cleared',
  ];

  late int _minutes;
  late int _remaining;
  bool _demo = false;
  bool _isBreak = false;
  bool _running = false;
  bool _ready = false; // distraction checklist done for this session
  String _sound = 'none';
  Timer? _timer;
  final _player = AudioPlayer();

  int get _total => _isBreak
      ? (_demo ? 5 : 5 * 60)
      : (_demo ? 10 : _minutes * 60);

  @override
  void initState() {
    super.initState();
    _minutes = widget.minutes;
    _remaining = _minutes * 60;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _player.dispose();
    super.dispose();
  }

  String _fmt(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  Future<void> _updateSound() async {
    try {
      if (_running && !_isBreak && _sound != 'none') {
        await _player.setReleaseMode(ReleaseMode.loop);
        await _player.play(AssetSource('sounds/$_sound.wav'));
      } else {
        await _player.stop();
      }
    } catch (_) {}
  }

  Future<bool?> _showChecklist() {
    final checked = List<bool>.filled(_checklist.length, false);
    return showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final all = checked.every((c) => c);
          return AlertDialog(
            title: const Text('Block distractions first'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < _checklist.length; i++)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: checked[i],
                    title: Text(_checklist[i]),
                    onChanged: (v) => setD(() => checked[i] = v ?? false),
                  ),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Skip')),
              FilledButton(
                  onPressed: all ? () => Navigator.pop(ctx, true) : null,
                  child: const Text('Start focus')),
            ],
          );
        },
      ),
    );
  }

  Future<void> _start() async {
    if (_running) return;
    final fresh = !_isBreak && !_ready && _remaining == _total;
    if (fresh) {
      final ok = await _showChecklist();
      if (ok != true || !mounted) return;
      _ready = true;
    }
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _remaining--);
      if (_remaining <= 0) _finish();
    });
    _updateSound();
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _running = false);
    _updateSound();
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _ready = false;
      _remaining = _total;
    });
    _updateSound();
  }

  Future<void> _finish() async {
    _timer?.cancel();
    final wasFocus = !_isBreak;
    setState(() {
      _running = false;
      _isBreak = !_isBreak;
      _ready = false;
      _remaining = _total;
    });
    _updateSound();
    if (!wasFocus) return;
    try {
      final bonus = await GoalService().recordFocusSession(_minutes);
      if (mounted) {
        var msg = 'Session complete! +$_minutes points 🔥 Take a break.';
        if (bonus > 0) msg += ' Daily goal reached: +$bonus bonus!';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  void _setMinutes(int m) {
    setState(() {
      _minutes = m;
      _remaining = _total;
    });
  }

  Future<void> _customLength() async {
    final c = TextEditingController(text: '$_minutes');
    final v = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Custom length (minutes)'),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: '1 - 180'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final n = int.tryParse(c.text.trim());
              if (n != null && n >= 1 && n <= 180) Navigator.pop(ctx, n);
            },
            child: const Text('Set'),
          ),
        ],
      ),
    );
    if (v != null) _setMinutes(v);
  }

  @override
  Widget build(BuildContext context) {
    final progress = _total == 0 ? 0.0 : 1 - (_remaining / _total);
    final custom = !_presets.contains(_minutes);

    return Scaffold(
      appBar: AppBar(title: const Text('Focus Timer')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_isBreak ? 'Break time ☕' : 'Focus time 📚',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 24),
              SizedBox(
                width: 220,
                height: 220,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 220,
                      height: 220,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 10,
                      ),
                    ),
                    Text(_fmt(_remaining),
                        style: const TextStyle(
                            fontSize: 48, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FilledButton.icon(
                    icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                    label: Text(_running ? 'Pause' : 'Start'),
                    onPressed: _running ? _pause : _start,
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reset'),
                    onPressed: _reset,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text('Session length',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  for (final p in _presets)
                    ChoiceChip(
                      label: Text('$p min'),
                      selected: _minutes == p,
                      onSelected:
                          (_running || _isBreak) ? null : (_) => _setMinutes(p),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.edit, size: 16),
                    label: Text(custom ? '$_minutes min (custom)' : 'Custom'),
                    onPressed: (_running || _isBreak) ? null : _customLength,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text('Ambient sound',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  for (final e in _sounds.entries)
                    ChoiceChip(
                      label: Text(e.value),
                      selected: _sound == e.key,
                      onSelected: (_) {
                        setState(() => _sound = e.key);
                        _updateSound();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: 300,
                child: SwitchListTile(
                  title: const Text('Demo mode (10 sec)'),
                  value: _demo,
                  onChanged: _running
                      ? null
                      : (v) => setState(() {
                            _demo = v;
                            _remaining = _total;
                          }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
