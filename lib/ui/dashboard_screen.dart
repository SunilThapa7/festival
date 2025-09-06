import 'package:flutter/material.dart';
import 'package:admin/services/auth_service.dart';
import 'package:admin/ui/festivals/festivals_page.dart';
import 'package:admin/ui/wishes/wishes_page.dart';
import 'package:admin/ui/cards/cards_page.dart';
import 'package:admin/ui/profile/profile_page.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            tooltip: 'My Profile',
            icon: const Icon(Icons.account_circle),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage()));
            },
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService().signOut();
              if (context.mounted) {
                Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
              }
            },
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          children: [
            const DrawerHeader(
              child: Center(child: Text('Admin Menu', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
            ),
            ListTile(
              leading: const Icon(Icons.account_circle),
              title: const Text('My Profile'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.event),
              title: const Text('Festivals'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const FestivalsPage()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.message),
              title: const Text('Wishes'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const WishesPage()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.image),
              title: const Text('Cards'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CardsPage()));
              },
            ),
          ],
        ),
      ),
      body: GridView.count(
        crossAxisCount: MediaQuery.of(context).size.width > 900 ? 4 : 2,
        padding: const EdgeInsets.all(16),
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        children: [
          _DashboardCard(
            icon: Icons.event,
            title: 'Festivals',
            subtitle: 'Create, update, schedule',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FestivalsPage())),
          ),
          _DashboardCard(
            icon: Icons.message,
            title: 'Wishes',
            subtitle: 'Manage festival wishes',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WishesPage())),
          ),
          _DashboardCard(
            icon: Icons.image,
            title: 'Cards',
            subtitle: 'Backgrounds & templates',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CardsPage())),
          ),
          const _DashboardCard(icon: Icons.settings, title: 'Settings', subtitle: 'Env & storage'),
        ],
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  const _DashboardCard({required this.icon, required this.title, required this.subtitle, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 36, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(subtitle, style: TextStyle(color: Colors.grey[600])),
            ],
          ),
        ),
      ),
    );
  }
}

 
