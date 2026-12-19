import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/goal_service.dart';
import '../services/room_service.dart';

/// A study room with a timer shared by every member. The host starts the
/// session; each device counts down from the same server start time.
class StudyRoomScreen extends StatefulWidget {
  final String roomId;
  const StudyRoomScreen({super.key, required this.roomId});

  @override
  State<StudyRoomScreen> createState() => _StudyRoomScreenState();
}

class _StudyRoomScreenState extends State<StudyRoomScreen> {
  final _service = RoomService();
  Timer? _tick;
  Map<String, dynamic>? _data;
  int? _seenKey; // session this device watched running
  int? _awardedKey; // session already rewarded on this device

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  int _minutes(Map<String, dynamic> d) => ((d['minutes'] ?? 25) as num).toInt();

  int _remaining(Map<String, dynamic> d) {
    final total = _minutes(d) * 60;
    final ts = d['startedAt'];
    if (d['status'] != 'running' || ts is! Timestamp) return total;
    final left = total - DateTime.now().difference(ts.toDate()).inSeconds;
    return left < 0 ? 0 : left;
  }

  void _onTick() {
    final d = _data;
    if (d != null && d['status'] == 'running' && d['startedAt'] is Timestamp) {
      final key = (d['startedAt'] as Timestamp).millisecondsSinceEpoch;
      final left = _remaining(d);
      if (left > 0) {
        _seenKey = key;
      } else if (_seenKey == key && _awardedKey != key) {
        _awardedKey = key;
        _finished(d);
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _finished(Map<String, dynamic> d) async {
    final minutes = _minutes(d);
    try {
      final bonus = await GoalService().recordFocusSession(minutes);
      if (mounted) {
        var msg = 'Session complete! +$minutes points 🔥';
        if (bonus > 0) msg += ' Daily goal reached: +$bonus bonus!';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
    if (d['hostId'] == _service.uid) {
      try {
        await _service.stopSession(widget.roomId);
      } catch (_) {}
    }
  }

  String _fmt(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  Future<void> _leave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave this room?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Stay')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Leave')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    Navigator.pop(context);
    try {
      await _service.leave(widget.roomId);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _service.room(widget.roomId),
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(
              appBar: AppBar(),
              body: Center(child: Text('Error: ${snap.error}')));
        }
        if (!snap.hasData) {
          return Scaffold(
              appBar: AppBar(),
              body: const Center(child: CircularProgressIndicator()));
        }
        if (!snap.data!.exists) {
          return Scaffold(
              appBar: AppBar(title: const Text('Study Room')),
              body: const Center(child: Text('This room was closed')));
        }

        final d = snap.data!.data()!;
        _data = d;
        final isHost = d['hostId'] == _service.uid;
        final running = d['status'] == 'running';
        final minutes = _minutes(d);
        final remaining = _remaining(d);
        final total = minutes * 60;
        final progress =
            running && total > 0 ? 1 - (remaining / total) : 0.0;
        final names = Map<String, dynamic>.from(d['memberNames'] ?? {});
        final code = '${d['code']}';

        return Scaffold(
          appBar: AppBar(
            title: Text('${d['name'] ?? 'Study Room'}'),
            actions: [
              IconButton(
                icon: const Icon(Icons.exit_to_app),
                tooltip: 'Leave room',
                onPressed: _leave,
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.key),
                  title: Text('Room code: $code',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: const Text('Share it with friends so they can join'),
                  trailing: IconButton(
                    icon: const Icon(Icons.copy),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: code));
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Code copied')));
                    },
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(running ? 'Focus together 📚' : 'Waiting to start',
                    style: Theme.of(context).textTheme.headlineSmall),
              ),
              const SizedBox(height: 16),
              Center(
                child: SizedBox(
                  width: 220,
                  height: 220,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 220,
                        height: 220,
                        child: CircularProgressIndicator(
                            value: progress, strokeWidth: 10),
                      ),
                      Text(_fmt(remaining),
                          style: const TextStyle(
                              fontSize: 48, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (isHost && !running)
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [15, 25, 45, 60]
                      .map((m) => ChoiceChip(
                            label: Text('$m min'),
                            selected: minutes == m,
                            onSelected: (_) =>
                                _service.setMinutes(widget.roomId, m),
                          ))
                      .toList(),
                ),
              const SizedBox(height: 16),
              Center(
                child: isHost
                    ? (running
                        ? OutlinedButton.icon(
                            icon: const Icon(Icons.stop),
                            label: const Text('Stop for everyone'),
                            onPressed: () => _service.stopSession(widget.roomId),
                          )
                        : FilledButton.icon(
                            icon: const Icon(Icons.play_arrow),
                            label: const Text('Start for everyone'),
                            onPressed: () =>
                                _service.startSession(widget.roomId, minutes),
                          ))
                    : Text(running
                        ? 'Stay focused. The host controls the timer.'
                        : 'The host will start the session.'),
              ),
              const SizedBox(height: 8),
              Center(
                  child: Text('Finish a session to earn $minutes points',
                      style: const TextStyle(fontSize: 12))),
              const SizedBox(height: 24),
              Text('Members (${names.length})',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: names.entries
                    .map((e) => Chip(
                          avatar: Icon(
                              e.key == d['hostId'] ? Icons.star : Icons.person,
                              size: 18),
                          label: Text('${e.value}'),
                        ))
                    .toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}
