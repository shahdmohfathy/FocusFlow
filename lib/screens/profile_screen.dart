import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../widgets/theme_picker.dart';
import 'orders_screen.dart';
import 'favorites_screen.dart';
import 'truth_or_dare_screen.dart';
import 'study_camera_screen.dart';
import 'study_groups_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;
    final userRef =
        FirebaseFirestore.instance.collection('users').doc(user.uid);

    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: userRef.snapshots(),
        builder: (context, snap) {
          final data = snap.data?.data() ?? {};
          final name = (data['name'] ?? user.displayName ?? 'Student') as String;
          final email = (data['email'] ?? user.email ?? '') as String;
          final points = ((data['points'] ?? 0) as num).toInt();
          final streak = ((data['streak'] ?? 0) as num).toInt();
          final level = points ~/ 100 + 1;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SizedBox(height: 8),
              Center(
                child: CircleAvatar(
                  radius: 44,
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: const TextStyle(fontSize: 36),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(name,
                    style: Theme.of(context).textTheme.headlineSmall),
              ),
              Center(child: Text(email)),
              const SizedBox(height: 20),
              Row(
                children: [
                  _StatCard(icon: Icons.stars, label: 'Points', value: '$points'),
                  _StatCard(icon: Icons.emoji_events, label: 'Level', value: '$level'),
                  _StatCard(
                      icon: Icons.local_fire_department,
                      label: 'Streak',
                      value: '$streak'),
                ],
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: const Text('Theme'),
                subtitle: Text(themeSummary(context.watch<ThemeProvider>())),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showThemePicker(context),
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long),
                title: const Text('My Orders'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const OrdersScreen())),
              ),
              ListTile(
                leading: const Icon(Icons.favorite),
                title: const Text('My Favorites'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const FavoritesScreen())),
              ),
              ListTile(
                leading: const Icon(Icons.casino),
                title: const Text('Truth or Dare'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const TruthOrDareScreen())),
              ),
              ListTile(
                leading: const Icon(Icons.groups),
                title: const Text('Study Groups'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const StudyGroupsScreen())),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Study Gallery'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const StudyCameraScreen())),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
                onPressed: () {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                  context.read<AuthProvider>().logout();
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _StatCard(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Icon(icon),
              const SizedBox(height: 6),
              Text(value,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold)),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}