import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'study_service.dart';

/// Records focus sessions (solo timer and study rooms) and handles the
/// daily goal: minutes studied today, goal size and the bonus reward.
class GoalService {
  static const defaultGoal = 60;
  static const bonusPoints = 20;

  final _db = FirebaseFirestore.instance;

  String get _uid => FirebaseAuth.instance.currentUser!.uid;
  DocumentReference<Map<String, dynamic>> get _userRef =>
      _db.collection('users').doc(_uid);

  Future<void> setGoal(int minutes) =>
      _userRef.set({'dailyGoal': minutes}, SetOptions(merge: true));

  /// Adds the session's minutes as points, updates the streak and today's
  /// minutes. Returns the bonus points awarded for reaching the daily goal
  /// (0 if the goal was not reached or the bonus was already given today).
  Future<int> recordFocusSession(int minutes) async {
    final today = StudyService.dateKey(DateTime.now());
    final yesterday =
        StudyService.dateKey(DateTime.now().subtract(const Duration(days: 1)));
    int bonus = 0;

    await _db.runTransaction((tx) async {
      final snap = await tx.get(_userRef);
      final data = snap.data() ?? {};

      final last = data['lastStudyDate'] as String?;
      int streak = ((data['streak'] ?? 0) as num).toInt();
      if (last != today) {
        streak = last == yesterday ? streak + 1 : 1;
      }
      if (streak < 1) streak = 1;

      int doneToday = data['minutesDate'] == today
          ? ((data['minutesToday'] ?? 0) as num).toInt()
          : 0;
      doneToday += minutes;

      final goal = ((data['dailyGoal'] ?? defaultGoal) as num).toInt();
      final alreadyGiven = data['goalBonusDate'] == today;
      bonus = (!alreadyGiven && doneToday >= goal) ? bonusPoints : 0;

      tx.set(
        _userRef,
        {
          'points': FieldValue.increment(minutes + bonus),
          'streak': streak,
          'lastStudyDate': today,
          'minutesToday': doneToday,
          'minutesDate': today,
          if (bonus > 0) 'goalBonusDate': today,
        },
        SetOptions(merge: true),
      );
    });

    await _db.collection('focusSessions').add({
      'userId': _uid,
      'minutes': minutes,
      'date': FieldValue.serverTimestamp(),
    });
    return bonus;
  }
}
