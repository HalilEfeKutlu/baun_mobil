import 'package:flutter/material.dart';

import 'meal_menu.dart';
import 'university_meal_menu_repository.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.repository, super.key});

  final MealMenuRepository repository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<MealMenu> _menuFuture;

  @override
  void initState() {
    super.initState();
    _menuFuture = widget.repository.fetchMenu();
  }

  Future<void> _reloadMenu() async {
    setState(() {
      _menuFuture = widget.repository.fetchMenu();
    });
    try {
      await _menuFuture;
    } catch (_) {
      // FutureBuilder displays the request error in the menu card.
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _reloadMenu,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            '👋 Hoş geldin!',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Text(
            '🍽️ Yemek Menüsü',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          _buildMenuCard(context),
          const SizedBox(height: 20),
          Text(
            '📢 Son Duyurular',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          const Card(
            child: ListTile(
              title: Text(
                'Üniversite duyuruları bağlandığında burada gösterilecek.',
              ),
              trailing: Icon(Icons.arrow_forward_ios),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '📅 Akademik Takvim',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          const Card(
            child: ListTile(
              title: Text('Akademik takvim sonraki adımda bağlanacak.'),
              trailing: Icon(Icons.arrow_forward_ios),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard(BuildContext context) {
    return FutureBuilder<MealMenu>(
      future: _menuFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(snapshot.error.toString()),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _reloadMenu,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Tekrar dene'),
                  ),
                ],
              ),
            ),
          );
        }

        final menu = snapshot.data;
        if (menu == null) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Üniversite sayfasında menü bulunamadı.'),
            ),
          );
        }

        final today = DateTime.now();
        if (!menu.includes(today)) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bugünün menüsü üniversite sayfasında bulunamadı.',
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Sayfadaki liste ${_formatDate(menu.weekStart)} - '
                    '${_formatDate(menu.weekEnd)} tarihlerini kapsıyor.',
                  ),
                  const SizedBox(height: 8),
                  const Text('Kaynak: Balıkesir Üniversitesi'),
                ],
              ),
            ),
          );
        }

        final todayMenu = menu.dayFor(today);
        if (todayMenu == null) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Bugün için yayımlanmış bir yemekhane menüsü yok.'),
            ),
          );
        }

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${todayMenu.name} • ${_formatDate(today)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                for (final meal in todayMenu.meals) Text(meal),
                const SizedBox(height: 8),
                const Text('Kaynak: Balıkesir Üniversitesi'),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }
}
