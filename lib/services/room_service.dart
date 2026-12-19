import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Study groups: rooms where friends focus together on a shared timer.
/// Room document (collection `studyRooms`):
/// name, code, hostId, minutes, status ('idle' | 'running'), startedAt,
/// members (list of uids), memberNames (uid -> display name).
class RoomService {
  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _rooms =>
      _db.collection('studyRooms');

  User get _user => FirebaseAuth.instance.currentUser!;
  String get uid => _user.uid;
  String get _name {
    final n = _user.displayName;
    return (n == null || n.isEmpty) ? 'Student' : n;
  }

  String _newCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random();
    return List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
  }

  Future<String> createRoom(String name, int minutes) async {
    final ref = _rooms.doc();
    await ref.set({
      'name': name,
      'code': _newCode(),
      'hostId': uid,
      'minutes': minutes,
      'status': 'idle',
      'startedAt': null,
      'members': [uid],
      'memberNames': {uid: _name},
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  /// Returns the room id, or null if no room has that code.
  Future<String?> joinByCode(String code) async {
    final q = await _rooms
        .where('code', isEqualTo: code.trim().toUpperCase())
        .limit(1)
        .get();
    if (q.docs.isEmpty) return null;
    final d = q.docs.first;
    await d.reference.update({
      'members': FieldValue.arrayUnion([uid]),
      'memberNames.$uid': _name,
    });
    return d.id;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> myRooms() =>
      _rooms.where('members', arrayContains: uid).snapshots();

  Stream<DocumentSnapshot<Map<String, dynamic>>> room(String id) =>
      _rooms.doc(id).snapshots();

  Future<void> setMinutes(String id, int minutes) =>
      _rooms.doc(id).update({'minutes': minutes});

  Future<void> startSession(String id, int minutes) => _rooms.doc(id).update({
        'status': 'running',
        'minutes': minutes,
        'startedAt': FieldValue.serverTimestamp(),
      });

  Future<void> stopSession(String id) =>
      _rooms.doc(id).update({'status': 'idle', 'startedAt': null});

  Future<void> leave(String id) async {
    final ref = _rooms.doc(id);
    final snap = await ref.get();
    final data = snap.data();
    if (data == null) return;
    final members = List<String>.from(data['members'] ?? []);
    if (members.length <= 1) {
      await ref.delete();
      return;
    }
    final update = <String, Object?>{
      'members': FieldValue.arrayRemove([uid]),
      'memberNames.$uid': FieldValue.delete(),
    };
    if (data['hostId'] == uid) {
      update['hostId'] = members.firstWhere((m) => m != uid);
    }
    await ref.update(update);
  }
}
