import 'package:flutter/material.dart';
import 'package:flutter_application_1/drawer.dart';

class HomeScreen extends StatefulWidget {
  HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();

  final List<_QuickLink> _quickLinks = [
    _QuickLink(icon: Icons.camera_alt_rounded, title: 'Classification', subtitle: 'Scanner une image', color: Colors.blue, route: '/cnn', recommended: true),
    _QuickLink(icon: Icons.show_chart_rounded, title: 'Prédiction', subtitle: 'Tendances du stock', color: Colors.green, route: '/stock', recommended: false),
    _QuickLink(icon: Icons.mic_rounded, title: 'Assistant vocal', subtitle: 'Commandes vocales', color: Colors.purple, route: '/vocalrecognition', recommended: false),
    _QuickLink(icon: Icons.settings_suggest_rounded, title: 'Paramètres', subtitle: 'Configurer l\'app', color: Colors.grey, route: '/settings', recommended: false),
  ];

  final List<_ActivityItem> _activities = [
    _ActivityItem(icon: Icons.camera_alt, title: 'Image analysée', subtitle: 'Pomme identifiée avec 92% de confiance', time: '2 min'),
    _ActivityItem(icon: Icons.cloud_upload, title: 'Modèle déployé', subtitle: 'Nouvelle version 1.2 disponible', time: '1 h'),
    _ActivityItem(icon: Icons.person_add, title: 'Nouvel utilisateur', subtitle: 'Compte créé: pierre@example.com', time: '3 h'),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _onQuickLinkTap(_QuickLink link) {
    // If route exists, navigate; otherwise show placeholder
    if (link.route != null) {
      Navigator.pushNamed(context, link.route!);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${link.title} tapped')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 900;
    final padding = EdgeInsets.symmetric(horizontal: isWide ? 48 : 20, vertical: 20);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      drawer: const AppDrawer(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Drawer button
                  Material(
                    color: Colors.white,
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: IconButton(
                      icon: const Icon(Icons.menu_rounded, color: Colors.black87),
                      onPressed: _openDrawer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // spacer
                  const Expanded(child: SizedBox()),
                  // Logo on the right
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Image.asset('assets/images/logo.png', width: 44, height: 44, errorBuilder: (c, e, s) => const Icon(Icons.camera_alt)),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Greeting + subtitle
              const Text('Bonjour, Jean Dupont', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              const Text('Que voulez-vous faire aujourd\'hui ?', style: TextStyle(color: Colors.black54)),
              const SizedBox(height: 18),

              // Search bar
              _buildSearchBar(),
              const SizedBox(height: 20),

              // Smart quick links (grid)
              _buildQuickLinksGrid(),
              const SizedBox(height: 18),

              // Latest actions
              _buildLatestActions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: Colors.black54),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Rechercher outils, images, activités...',
                border: InputBorder.none,
                isDense: true,
              ),
              onSubmitted: (v) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Recherche: $v'))),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.tune_rounded, color: Colors.black54),
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Filtre'))),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickLinksGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.9,
      ),
      itemCount: _quickLinks.length,
      itemBuilder: (context, index) {
        final link = _quickLinks[index];
        return GestureDetector(
          onTap: () => _onQuickLinkTap(link),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade100),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 6))],
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: link.color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(link.icon, color: link.color, size: 36),
                      ),
                      const SizedBox(height: 12),
                      Text(link.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text(link.subtitle, style: const TextStyle(color: Colors.black54, fontSize: 12)),
                    ],
                  ),
                ),
                if (link.recommended)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.orange.shade100, borderRadius: BorderRadius.circular(16)),
                      child: const Text('Recommandé', style: TextStyle(fontSize: 11, color: Colors.orange)),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLatestActions() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 12, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Dernières activités', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              TextButton(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Voir tout'))), child: const Text('Voir tout')),
            ],
          ),
          const SizedBox(height: 8),
          ..._activities.map((a) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(width: 44, height: 44, decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(10)), child: Icon(a.icon, color: Colors.black54)),
                title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(a.subtitle, style: const TextStyle(color: Colors.black54)),
                trailing: Text(a.time, style: const TextStyle(color: Colors.black45, fontSize: 12)),
              ))
        ],
      ),
    );
  }
}

class _QuickLink {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final String? route;
  final bool recommended;

  _QuickLink({required this.icon, required this.title, required this.subtitle, required this.color, this.route, this.recommended = false});
}

class _ActivityItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final String time;

  _ActivityItem({required this.icon, required this.title, required this.subtitle, required this.time});
}
