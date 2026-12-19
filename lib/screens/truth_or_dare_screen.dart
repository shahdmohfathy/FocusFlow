import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/study_service.dart';

enum _Mode { none, truth, dare }

class TruthOrDareScreen extends StatefulWidget {
  const TruthOrDareScreen({super.key});

  @override
  State<TruthOrDareScreen> createState() => _TruthOrDareScreenState();
}

class _TruthOrDareScreenState extends State<TruthOrDareScreen> {
  final _service = StudyService();
  final _rnd = Random();
  final _answer = TextEditingController();

  _Mode _mode = _Mode.none;
  String _prompt = '';
  bool _accepted = false;
  bool _busy = false;
  bool _spinning = false;

  static const _truths = [
    'What have you studied today?',
    'What is the one subject you keep avoiding, and why?',
    'What distracted you the most the last time you tried to study?',
    'What is one thing you understood this week that you did not before?',
    'If you had only 30 minutes to study right now, what would you pick?',
    'What is your biggest study excuse, be honest!',
    'Which lecture are you behind on?',
    'What is the study habit you are most proud of?',
    'When do you focus best: morning, afternoon, or night?',
    'What is one exam topic that still scares you?',
  ];

  static const _dares = [
    'I challenge you to study extra work or finish an extra lecture today!',
    'Put your phone in another room and study for 25 minutes.',
    'Explain one topic out loud as if you were teaching a friend.',
    'Write 5 flashcards for your hardest subject.',
    'Solve 3 extra exercises you were planning to skip.',
    'Clean your desk, then study for 15 minutes on it.',
    'Summarise today\'s lecture in 5 bullet points.',
    'Review your notes from last week for 10 minutes.',
    'Start the task you have been postponing the longest, just 5 minutes.',
    'Teach one formula or concept to someone today.',
  ];

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  void _pick(_Mode mode) {
    final bank = mode == _Mode.truth ? _truths : _dares;
    String next;
    do {
      next = bank[_rnd.nextInt(bank.length)];
    } while (next == _prompt && bank.length > 1);
    setState(() {
      _mode = mode;
      _prompt = next;
      _accepted = false;
      _answer.clear();
    });
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _submitTruth() async {
    final text = _answer.text.trim();
    if (text.length < 5) {
      _snack('Write a real answer first (at least a few words).');
      return;
    }
    setState(() => _busy = true);
    try {
      await _service.saveTruth(_prompt, text);
      _snack('Honest answer! +${StudyService.truthPoints} points 🔥');
      setState(() {
        _mode = _Mode.none;
        _prompt = '';
        _answer.clear();
      });
    } catch (e) {
      _snack('$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finishDare({required bool withPhoto}) async {
    setState(() => _busy = true);
    try {
      var total = StudyService.darePoints;
      if (withPhoto) {
        final bytes = await _service.takePhoto(ImageSource.camera);
        if (bytes != null) {
          total += await _service.savePhoto(bytes,
              subject: 'Dare proof', note: _prompt);
        }
      }
      await _service.saveDare(_prompt);
      _snack('Dare completed! +$total points 🏆');
      setState(() {
        _mode = _Mode.none;
        _prompt = '';
        _accepted = false;
      });
    } catch (e) {
      _snack('$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Truth or Dare')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Pick one. No excuses. 😏',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Row(
            children: [
              _ChoiceCard(
                emoji: '🤔',
                label: 'Truth',
                subtitle: '+${StudyService.truthPoints} pts',
                selected: _mode == _Mode.truth,
                onTap: (_busy || _spinning) ? null : () => _pick(_Mode.truth),
              ),
              const SizedBox(width: 12),
              _ChoiceCard(
                emoji: '🔥',
                label: 'Dare',
                subtitle: '+${StudyService.darePoints} pts',
                selected: _mode == _Mode.dare,
                onTap: (_busy || _spinning) ? null : () => _pick(_Mode.dare),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _TodWheel(
            enabled: !_busy,
            onSpinningChanged: (v) => setState(() => _spinning = v),
            onResult: (isTruth) => _pick(isTruth ? _Mode.truth : _Mode.dare),
          ),
          const SizedBox(height: 16),
          if (_mode != _Mode.none)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_mode == _Mode.truth ? 'TRUTH' : 'DARE',
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2,
                            color: scheme.tertiary)),
                    const SizedBox(height: 8),
                    Text(_prompt,
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 16),
                    if (_mode == _Mode.truth) ...[
                      TextField(
                        controller: _answer,
                        minLines: 3,
                        maxLines: 6,
                        decoration: const InputDecoration(
                            hintText: 'Type your honest answer...'),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          FilledButton.icon(
                            icon: const Icon(Icons.check),
                            label: const Text('Submit'),
                            onPressed: _busy ? null : _submitTruth,
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed:
                                _busy ? null : () => _pick(_Mode.truth),
                            child: const Text('Another question'),
                          ),
                        ],
                      ),
                    ] else if (!_accepted) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            icon: const Icon(Icons.local_fire_department),
                            label: const Text('Accept the dare'),
                            onPressed: () => setState(() => _accepted = true),
                          ),
                          TextButton(
                            onPressed: () => _pick(_Mode.dare),
                            child: const Text('Skip (new dare)'),
                          ),
                        ],
                      ),
                    ] else ...[
                      const Text('Dare accepted! Come back when it is done 💪'),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            icon: const Icon(Icons.check_circle),
                            label: const Text('I did it'),
                            onPressed:
                                _busy ? null : () => _finishDare(withPhoto: false),
                          ),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.photo_camera),
                            label: const Text('I did it + photo proof'),
                            onPressed:
                                _busy ? null : () => _finishDare(withPhoto: true),
                          ),
                        ],
                      ),
                    ],
                    if (_busy) ...[
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          Text('Your history', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('studyLogs')
                .where('userId', isEqualTo: uid)
                .snapshots(),
            builder: (context, snap) {
              if (snap.hasError) return Text('Error: ${snap.error}');
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snap.data!.docs.toList()
                ..sort((a, b) {
                  final ta = a.data()['date'] as Timestamp?;
                  final tb = b.data()['date'] as Timestamp?;
                  if (ta == null) return -1;
                  if (tb == null) return 1;
                  return tb.compareTo(ta);
                });
              if (docs.isEmpty) {
                return const Text('Nothing yet. Pick Truth or Dare above!');
              }
              return Column(
                children: docs.take(10).map((d) {
                  final m = d.data();
                  final isTruth = m['type'] == 'truth';
                  return Card(
                    child: ListTile(
                      leading: Text(isTruth ? '🤔' : '🔥',
                          style: const TextStyle(fontSize: 24)),
                      title: Text('${m['prompt']}'),
                      subtitle: Text('${m['answer']}'),
                      trailing: Text('+${m['points']}'),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  final String emoji;
  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;
  const _ChoiceCard({
    required this.emoji,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 24),
          decoration: BoxDecoration(
            color: selected ? scheme.primaryContainer : scheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: selected ? scheme.primary : scheme.outlineVariant,
                width: selected ? 2 : 1),
          ),
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 40)),
              const SizedBox(height: 8),
              Text(label,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800)),
              Text(subtitle),
            ],
          ),
        ),
      ),
    );
  }
}

/// Spin-the-wheel: lands on Truth or Dare at random (8 alternating slices).
class _TodWheel extends StatefulWidget {
  final bool enabled;
  final ValueChanged<bool> onSpinningChanged;
  final ValueChanged<bool> onResult; // true = Truth, false = Dare
  const _TodWheel({
    required this.enabled,
    required this.onSpinningChanged,
    required this.onResult,
  });

  @override
  State<_TodWheel> createState() => _TodWheelState();
}

class _TodWheelState extends State<_TodWheel>
    with SingleTickerProviderStateMixin {
  static const _slices = 8;
  final _rnd = Random();
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(seconds: 4));
  late final Animation<double> _anim =
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
  double _from = 0; // rotation where the previous spin ended
  double _to = 0;
  bool _spinning = false;

  double get _angle => _from + (_to - _from) * _anim.value;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _spin() async {
    const seg = 2 * pi / _slices;
    // choose the result first, then rotate so that slice ends under the pointer
    final index = _rnd.nextInt(_slices);
    final center = index * seg + seg / 2;
    final jitter = (_rnd.nextDouble() - 0.5) * seg * 0.7;
    final current = _from % (2 * pi);
    final delta = ((2 * pi - center) + jitter - current) % (2 * pi);
    _to = _from + 2 * pi * 5 + delta;

    setState(() => _spinning = true);
    widget.onSpinningChanged(true);
    await _ctrl.forward(from: 0);
    if (!mounted) return;
    _from = _to;
    setState(() => _spinning = false);
    widget.onSpinningChanged(false);
    widget.onResult(index.isEven);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text("Can't decide? Spin the wheel!",
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SizedBox(
              width: 240,
              height: 270,
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 30),
                    child: AnimatedBuilder(
                      animation: _anim,
                      builder: (_, child) =>
                          Transform.rotate(angle: _angle, child: child),
                      child: CustomPaint(
                        size: const Size(240, 240),
                        painter: _TodWheelPainter(_slices),
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down, size: 56, color: Colors.red),
                ],
              ),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.casino),
              label: Text(_spinning ? 'Spinning...' : 'Spin the wheel'),
              onPressed: (_spinning || !widget.enabled) ? null : _spin,
            ),
          ],
        ),
      ),
    );
  }
}

class _TodWheelPainter extends CustomPainter {
  final int slices;
  _TodWheelPainter(this.slices);

  static const _truth = Color(0xFF3E6FB0);
  static const _dare = Color(0xFFE0572F);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final seg = 2 * pi / slices;
    final rect = Rect.fromCircle(center: c, radius: r);

    for (var i = 0; i < slices; i++) {
      final isTruth = i.isEven;
      final start = -pi / 2 + i * seg;
      canvas.drawArc(rect, start, seg, true,
          Paint()..color = isTruth ? _truth : _dare);
      canvas.drawArc(
          rect,
          start,
          seg,
          true,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = Colors.white);

      final tp = TextPainter(
        text: TextSpan(
          text: isTruth ? '\u{1F914}\nTruth' : '\u{1F525}\nDare',
          style: const TextStyle(
              color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(start + seg / 2);
      canvas.translate(r * 0.6, 0);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
    canvas.drawCircle(c, 16, Paint()..color = Colors.white);
    canvas.drawCircle(c, 7, Paint()..color = _dare);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
