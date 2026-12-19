import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/room_service.dart';
import 'study_room_screen.dart';

class StudyGroupsScreen extends StatelessWidget {
  const StudyGroupsScreen({super.key});

  void _open(BuildContext context, String roomId) {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => StudyRoomScreen(roomId: roomId)));
  }

  Future<void> _create(BuildContext context) async {
    final nameCtrl = TextEditingController();
    int minutes = 25;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Create a study room'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: const InputDecoration(hintText: 'Room name'),
              ),
              const SizedBox(height: 16),
              const Text('Session length'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [15, 25, 45, 60]
                    .map((m) => ChoiceChip(
                          label: Text('$m min'),
                          selected: minutes == m,
                          onSelected: (_) => setD(() => minutes = m),
                        ))
                    .toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Create')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final name =
        nameCtrl.text.trim().isEmpty ? 'Study room' : nameCtrl.text.trim();
    try {
      final id = await RoomService().createRoom(name, minutes);
      if (context.mounted) _open(context, id);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _join(BuildContext context) async {
    final ctrl = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Join with a code'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(hintText: '6-letter room code'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text),
              child: const Text('Join')),
        ],
      ),
    );
    if (code == null || code.trim().isEmpty) return;
    try {
      final id = await RoomService().joinByCode(code);
      if (!context.mounted) return;
      if (id == null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('No room with that code')));
      } else {
        _open(context, id);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Study Groups')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.group_add),
                    label: const Text('Create room'),
                    onPressed: () => _create(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.login),
                    label: const Text('Join with code'),
                    onPressed: () => _join(context),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: RoomService().myRooms(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(child: Text('Error: ${snap.error}'));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snap.data!.docs;
                if (docs.isEmpty) {
                  return const Center(
                      child: Text('No rooms yet. Create one or join a friend 👥'));
                }
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final d = docs[i].data();
                    final members = (d['members'] as List? ?? []).length;
                    final running = d['status'] == 'running';
                    return Card(
                      margin:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: ListTile(
                        leading: Icon(running ? Icons.timer : Icons.groups),
                        title: Text('${d['name'] ?? 'Study room'}'),
                        subtitle: Text(
                            'Code ${d['code']} • $members member${members == 1 ? '' : 's'}'
                            '${running ? ' • focusing now' : ''}'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _open(context, docs[i].id),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
