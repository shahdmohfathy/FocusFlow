import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> seedProducts() async {
  final db = FirebaseFirestore.instance;
  final batch = db.batch();

  void add(String id, String name, double price, String category,
      String description, List<String> tags,
      {int stock = 50, int? pointsPrice}) {
    batch.set(db.collection('products').doc(id), {
      'name': name,
      'price': price,
      'category': category,
      'description': description,
      'imageUrl': '',
      'stock': stock,
      'tags': tags,
      'pointsPrice': pointsPrice,
    });
  }

  const nb = 'Notebooks & Paper';
  add('nb1', 'A4 Lined Notebook', 45, nb, '80 sheets of smooth lined paper.', ['quick start']);
  add('nb2', 'A4 Grid Notebook', 50, nb, 'Grid paper for math and diagrams.', ['exam week']);
  add('nb3', 'A4 Dotted Notebook', 55, nb, 'Dotted pages for notes and sketches.', ['deep focus']);
  add('nb4', 'Sticky Notes Pack', 25, nb, 'Colorful sticky notes for quick reminders.', ['quick start']);
  add('nb5', 'Flashcards (100 pcs)', 30, nb, 'Index cards for active recall.', ['exam week']);

  const pn = 'Pens & Stationery';
  add('pn1', 'Gel Pens Set (10)', 60, pn, 'Smooth gel pens in 10 colors.', ['quick start']);
  add('pn2', 'Pastel Highlighters (6)', 70, pn, 'Soft pastel highlighters that do not bleed.', ['exam week']);
  add('pn3', 'Mechanical Pencil + Erasers', 40, pn, '0.5mm pencil with 3 erasers.', ['quick start']);
  add('pn4', 'Geometry Set', 65, pn, 'Ruler, protractor, compass and set squares.', ['exam week']);

  const pl = 'Planners';
  add('pl1', 'Weekly Planner', 90, pl, 'Plan every week with clear goals.', ['deep focus']);
  add('pl2', 'Exam Countdown Planner', 100, pl, 'Count down to your exams day by day.', ['exam week']);
  add('pl3', 'Habit Tracker Notebook', 85, pl, 'Build a study streak with daily check-ins.', ['quick start']);
  add('pl4', 'Wall Calendar', 75, pl, 'Big wall calendar to see the whole month.', ['exam week']);

  const dg = 'Desk & Focus Gear';
  add('dg1', 'LED Desk Lamp', 350, dg, 'Adjustable lamp with warm and cool light.', ['deep focus']);
  add('dg2', 'Pomodoro Timer', 120, dg, 'Mini 25-minute timer to keep you focused.', ['deep focus', 'quick start']);
  add('dg3', 'Noise Cancelling Headphones', 900, dg, 'Block out noise and study in peace.', ['deep focus']);
  add('dg4', 'Laptop Stand', 280, dg, 'Adjustable stand for better posture.', ['deep focus']);
  add('dg5', 'Water Bottle with Time Marks', 150, dg, 'Stay hydrated with hourly time marks.', ['quick start']);

  const fs = 'Focus Snacks';
  add('fs1', 'Dark Chocolate Bar', 35, fs, '70% dark chocolate for a mood boost.', ['quick start']);
  add('fs2', 'Mixed Nuts', 60, fs, 'Healthy nuts mix for long study nights.', ['deep focus']);
  add('fs3', 'Energy Bars (6)', 45, fs, 'Quick energy for exam week.', ['exam week']);
  add('fs4', 'Tea & Coffee Sachets', 55, fs, 'Assorted sachets for a focus break.', ['deep focus']);

  const bk = 'Books';
  add('bk1', 'Study Skills Handbook', 180, bk, 'Habits and time management for students.', ['deep focus']);
  add('bk2', 'Past Exam Practice Book', 150, bk, 'Practice with real past exam questions.', ['exam week']);
  add('bk3', 'Motivation for Students', 160, bk, 'Get unstuck and start studying.', ['quick start']);

  const bd = 'Easy Win Bundles';
  add('bd1', 'Quick Start Pack', 99, bd, 'Pen + sticky notes + chocolate. Just start!', ['quick start'], pointsPrice: 100);
  add('bd2', 'Exam Week Pack', 249, bd, 'Planner + highlighters + energy bars.', ['exam week'], pointsPrice: 250);
  add('bd3', 'Deep Focus Pack', 499, bd, 'Lamp + timer + notebook for long sessions.', ['deep focus'], pointsPrice: 500);

  await batch.commit();
}