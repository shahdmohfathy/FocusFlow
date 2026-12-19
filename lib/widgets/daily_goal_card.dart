import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/goal_service.dart';
import '../services/study_service.dart';

/// Home-screen card with a progress ring for today's focus minutes.
class DailyGoalCard extends StatelessWidget {
  const DailyGoalCard({super.key});

  Future<void> _edit(BuildContext context, int goal) async {
    double v = goal.clamp(15, 240).toDouble();
    final res = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Daily goal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${v.round()} minutes per day',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              Slider(
                value: v,
                min: 15,
                max: 240,
                divisions: 15,
                label: '${v.round()}',
                onChanged: (x) => setD(() => v = x),
              ),
              Text('Reach it to earn +${GoalService.bonusPoints} bonus points.'),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, v.round()),
                child: const Text('Save')),
          ],
        ),
      ),
    );
    if (res != null) await GoalService().setGoal(res);
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream:
          FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, snap) {
        final d = snap.data?.data() ?? {};
        final today = StudyService.dateKey(DateTime.now());
        final done = d['minutesDate'] == today
            ? ((d['minutesToday'] ?? 0) as num).toInt()
            : 0;
        final goal =
            ((d['dailyGoal'] ?? GoalService.defaultGoal) as num).toInt();
        final progress =
            goal <= 0 ? 0.0 : (done / goal).clamp(0.0, 1.0).toDouble();
        final reached = done >= goal;

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 54,
                height: 54,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 54,
                      height: 54,
                      child: CircularProgressIndicator(
                          value: progress, strokeWidth: 6),
                    ),
                    Text('${(progress * 100).round()}%',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Daily goal',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                    Text('$done / $goal min today'),
                    Text(
                      reached
                          ? 'Goal reached! 🎉'
                          : 'Finish it for +${GoalService.bonusPoints} bonus points',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'Change goal',
                onPressed: () => _edit(context, goal),
              ),
            ],
          ),
        );
      },
    );
  }
}
