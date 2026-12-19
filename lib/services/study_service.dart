import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Shared logic for Truth or Dare + Study Camera.
/// Points and streak use the same fields as the Focus Timer
/// (users/{uid}.points, .streak, .lastStudyDate).
class StudyService {
  final _db = FirebaseFirestore.instance;
  final _picker = ImagePicker();

  static const truthPoints = 5;
  static const darePoints = 15;
  static const photoPoints = 10;
  static const maxPhotoRewardsPerDay = 3;

  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  static String dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Adds points and keeps the daily streak up to date.
  Future<void> awardPoints(int points) async {
    final userRef = _db.collection('users').doc(_uid);
    final today = dateKey(DateTime.now());
    final yesterday = dateKey(DateTime.now().subtract(const Duration(days: 1)));

    await _db.runTransaction((tx) async {
      final snap = await tx.get(userRef);
      final data = snap.data() ?? {};
      final last = data['lastStudyDate'] as String?;
      int streak = ((data['streak'] ?? 0) as num).toInt();
      if (last != today) {
        streak = last == yesterday ? streak + 1 : 1;
      }
      if (streak < 1) streak = 1;
      tx.set(
        userRef,
        {
          'points': FieldValue.increment(points),
          'streak': streak,
          'lastStudyDate': today,
        },
        SetOptions(merge: true),
      );
    });
  }

  // ---------- Truth or Dare ----------

  Future<void> saveTruth(String prompt, String answer) async {
    await _db.collection('studyLogs').add({
      'userId': _uid,
      'type': 'truth',
      'prompt': prompt,
      'answer': answer,
      'points': truthPoints,
      'date': FieldValue.serverTimestamp(),
    });
    await awardPoints(truthPoints);
  }

  Future<void> saveDare(String prompt) async {
    await _db.collection('studyLogs').add({
      'userId': _uid,
      'type': 'dare',
      'prompt': prompt,
      'answer': 'Completed',
      'points': darePoints,
      'date': FieldValue.serverTimestamp(),
    });
    await awardPoints(darePoints);
  }

  // ---------- Camera ----------

  /// Opens the camera (or gallery). Returns null if the user cancels.
  Future<Uint8List?> takePhoto(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 70,
    );
    if (file == null) return null;
    return file.readAsBytes();
  }

  /// Saves the photo and returns how many points were awarded
  /// (0 once the daily limit is reached).
  Future<int> savePhoto(
    Uint8List bytes, {
    required String subject,
    String note = '',
  }) async {
    final today = dateKey(DateTime.now());
    final doc = <String, dynamic>{
      'userId': _uid,
      'subject': subject,
      'note': note,
      'dateKey': today,
      'date': FieldValue.serverTimestamp(),
      ...await _store(bytes),
    };

    final todays = await _db
        .collection('studyPhotos')
        .where('userId', isEqualTo: _uid)
        .where('dateKey', isEqualTo: today)
        .get();
    final reward = todays.docs.length < maxPhotoRewardsPerDay ? photoPoints : 0;
    doc['points'] = reward;

    await _db.collection('studyPhotos').add(doc);
    if (reward > 0) await awardPoints(reward);
    return reward;
  }

  /// Tries Firebase Storage first. If Storage is not enabled for the project,
  /// falls back to a small compressed copy inside the Firestore document.
  Future<Map<String, String>> _store(Uint8List bytes) async {
    try {
      final ref = FirebaseStorage.instance.ref(
          'studyPhotos/$_uid/${DateTime.now().millisecondsSinceEpoch}.jpg');
      await ref
          .putData(bytes, SettableMetadata(contentType: 'image/jpeg'))
          .timeout(const Duration(seconds: 20));
      return {'imageUrl': await ref.getDownloadURL()};
    } catch (_) {
      if (bytes.length > 700000) {
        throw Exception('Photo is too large. Try a smaller one.');
      }
      return {'imageB64': base64Encode(bytes)};
    }
  }

  Future<void> deletePhoto(DocumentSnapshot<Map<String, dynamic>> d) async {
    final url = d.data()?['imageUrl'] as String?;
    if (url != null && url.isNotEmpty) {
      try {
        await FirebaseStorage.instance.refFromURL(url).delete();
      } catch (_) {}
    }
    await d.reference.delete();
  }
}

/// Shows a stored study photo, whether it lives in Storage or Firestore.
Widget studyImage(Map<String, dynamic> d, {BoxFit fit = BoxFit.cover}) {
  final url = d['imageUrl'] as String?;
  final b64 = d['imageB64'] as String?;
  if (url != null && url.isNotEmpty) {
    return Image.network(url,
        fit: fit,
        errorBuilder: (_, _, _) => const Center(child: Icon(Icons.broken_image)));
  }
  if (b64 != null && b64.isNotEmpty) {
    return Image.memory(base64Decode(b64), fit: fit, gaplessPlayback: true);
  }
  return const Center(child: Icon(Icons.image_not_supported));
}
