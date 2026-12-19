import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';
import '../widgets/product_card.dart';
import 'product_details_screen.dart';
import 'cart_screen.dart';
import 'orders_screen.dart';
import 'favorites_screen.dart';
import 'profile_screen.dart';
import 'focus_timer_screen.dart';
import 'truth_or_dare_screen.dart';
import 'study_camera_screen.dart';
import '../widgets/app_logo.dart';
import '../widgets/daily_goal_card.dart';
import 'study_groups_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _search = '';
  String _category = 'All';
  String _tag = '';

  static const _tags = ['exam week', 'quick start', 'deep focus'];

  static const _quotes = [
    'A small step today beats a perfect plan tomorrow.',
    'You do not have to be great to start, but you have to start to be great.',
    'Study now, relax later.',
    'Focus on progress, not perfection.',
    'Five minutes is enough to begin.',
    'Discipline is choosing what you want most over what you want now.',
    'Your future self will thank you.',
  ];

  static const _pushes = [
    'Just 5 minutes. That is all. You can do it!',
    'Starting is the hardest part. Let us make it tiny.',
    'Open the book, read one page. Done? Then keep going.',
    'You showed up. That is already a win. 💪',
  ];

  Future<void> _lazy() async {
    final snap =
        await FirebaseFirestore.instance.collection('products').get();
    final products =
        snap.docs.map((d) => Product.fromMap(d.id, d.data())).toList();
    if (products.isEmpty || !mounted) return;

    final easy = products
        .where((p) => p.price <= 120 || p.tags.contains('quick start'))
        .toList();
    final pool = easy.isNotEmpty ? easy : products;
    final rnd = Random();
    final pick = pool[rnd.nextInt(pool.length)];
    final msg = _pushes[rnd.nextInt(_pushes.length)];

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Just 5 minutes! 😩➡️💪'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(msg),
            const SizedBox(height: 12),
            Text('Easy win for you: ${pick.name} '
                '(${pick.price.toStringAsFixed(0)} EGP)'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => ProductDetailsScreen(product: pick)),
              );
            },
            child: const Text('View item'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const FocusTimerScreen(minutes: 5)),
              );
            },
            child: const Text('Start 5 min'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quote = _quotes[DateTime.now().day % _quotes.length];

    return Scaffold(
      appBar: AppBar(
        title: const AppLogo(size: 30),
        actions: [
          IconButton(
            icon: const Icon(Icons.timer),
            tooltip: 'Focus Timer',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FocusTimerScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.favorite),
            tooltip: 'Favorites',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FavoritesScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.receipt_long),
            tooltip: 'My Orders',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OrdersScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.shopping_cart),
            tooltip: 'Cart',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CartScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.person),
            tooltip: 'Profile',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _lazy,
        icon: const Icon(Icons.bolt),
        label: const Text("I don't feel like studying"),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('products').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final products = snapshot.data!.docs
              .map((d) => Product.fromMap(d.id, d.data()))
              .toList();

          final categories = <String>[
            'All',
            ...{...products.map((p) => p.category)}.where((c) => c.isNotEmpty),
          ];

          final filtered = products.where((p) {
            final matchCat = _category == 'All' || p.category == _category;
            final matchSearch =
                p.name.toLowerCase().contains(_search.toLowerCase());
            final matchTag = _tag.isEmpty || p.tags.contains(_tag);
            return matchCat && matchSearch && matchTag;
          }).toList();

          // One scroll view for the whole page: banner, buttons, filters and
          // products all scroll together.
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Column(
            children: [
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('💡 $quote',
                    style: const TextStyle(fontStyle: FontStyle.italic)),
              ),
              const DailyGoalCard(),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    icon: const Icon(Icons.groups),
                    label: const Text('Study Groups'),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const StudyGroupsScreen()),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        icon: const Text('🎲', style: TextStyle(fontSize: 18)),
                        label: const Text('Truth or Dare'),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const TruthOrDareScreen()),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        icon: const Icon(Icons.photo_camera),
                        label: const Text('Study Camera'),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const StudyCameraScreen()),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search products',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  itemCount: categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => ChoiceChip(
                    label: Text(categories[i]),
                    selected: _category == categories[i],
                    onSelected: (_) =>
                        setState(() => _category = categories[i]),
                  ),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  itemCount: _tags.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => FilterChip(
                    avatar: const Icon(Icons.local_offer, size: 16),
                    label: Text(_tags[i]),
                    selected: _tag == _tags[i],
                    onSelected: (sel) =>
                        setState(() => _tag = sel ? _tags[i] : ''),
                  ),
                ),
              ),
            ],
                ),
              ),
              if (filtered.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: Text('No products found')),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 220,
                      childAspectRatio: 0.8,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => ProductCard(
                        product: filtered[i],
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ProductDetailsScreen(product: filtered[i]),
                          ),
                        ),
                      ),
                      childCount: filtered.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}