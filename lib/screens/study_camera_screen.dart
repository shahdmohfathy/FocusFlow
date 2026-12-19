import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/study_service.dart';

class StudyCameraScreen extends StatefulWidget {
  const StudyCameraScreen({super.key});

  @override
  State<StudyCameraScreen> createState() => _StudyCameraScreenState();
}

class _StudyCameraScreenState extends State<StudyCameraScreen> {
  final _service = StudyService();
  bool _busy = false;

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _capture() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.document_scanner),
              title: const Text('Scan exercise / notes with camera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    try {
      final bytes = await _service.takePhoto(source);
      if (bytes == null || !mounted) return;

      final result = await showDialog<_PhotoInfo>(
        context: context,
        builder: (_) => _PhotoInfoDialog(bytes: bytes),
      );
      if (result == null) return;

      setState(() => _busy = true);
      final pts = await _service.savePhoto(bytes,
          subject: result.subject, note: result.note);
      _snack(pts > 0
          ? 'Saved! +$pts points 📸'
          : 'Saved! (daily photo points limit reached)');
    } catch (e) {
      _snack('$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _open(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${m['subject'] ?? 'Study'}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: studyImage(m, fit: BoxFit.contain),
                ),
              ),
              if ((m['note'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('${m['note']}'),
              ],
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.delete),
            label: const Text('Delete'),
            onPressed: () async {
              Navigator.pop(ctx);
              await _service.deletePhoto(d);
            },
          ),
          FilledButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Study Camera')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : _capture,
        icon: const Icon(Icons.photo_camera),
        label: const Text('Scan / Snap'),
      ),
      body: Column(
        children: [
          if (_busy) const LinearProgressIndicator(),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('studyPhotos')
                  .where('userId', isEqualTo: uid)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(child: Text('Error: ${snap.error}'));
                }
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
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No study photos yet 📚\nScan an exercise or snap your notes to prove you studied!',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final m = docs[i].data();
                    return InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => _open(docs[i]),
                      child: Card(
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: studyImage(m)),
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text('${m['subject'] ?? 'Study'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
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

class _PhotoInfo {
  final String subject;
  final String note;
  const _PhotoInfo(this.subject, this.note);
}

class _PhotoInfoDialog extends StatefulWidget {
  final Uint8List bytes;
  const _PhotoInfoDialog({required this.bytes});

  @override
  State<_PhotoInfoDialog> createState() => _PhotoInfoDialogState();
}

class _PhotoInfoDialogState extends State<_PhotoInfoDialog> {
  static const _subjects = [
    'Math',
    'Physics',
    'Chemistry',
    'Biology',
    'Programming',
    'Languages',
    'Other',
  ];
  String _subject = 'Other';
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('What did you study?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: Image.memory(widget.bytes, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              children: _subjects
                  .map((s) => ChoiceChip(
                        label: Text(s),
                        selected: _subject == s,
                        onSelected: (_) => setState(() => _subject = s),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              decoration: const InputDecoration(hintText: 'Note (optional)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, _PhotoInfo(_subject, _note.text.trim())),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
