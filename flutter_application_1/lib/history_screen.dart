import 'package:flutter/material.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedTabIndex = 0;

  final List<String> _tabs = ['Tout', 'CNN', 'ANN', 'Stock', 'Vocal'];

  // Sample history data
  final List<_HistoryItem> _allHistoryItems = [
    _HistoryItem(
      type: 'CNN',
      title: 'Classification d\'image',
      result: 'Pomme',
      confidence: 95.2,
      date: 'Aujourd\'hui, 14:32',
      icon: Icons.image_rounded,
      imagePath: 'assets/images/1.jpg',
    ),
    _HistoryItem(
      type: 'ANN',
      title: 'Analyse de données',
      result: 'Catégorie A',
      confidence: 87.5,
      date: 'Aujourd\'hui, 11:15',
      icon: Icons.memory_rounded,
    ),
    _HistoryItem(
      type: 'Stock',
      title: 'Prédiction AAPL',
      result: '+2.3%',
      confidence: 78.3,
      date: 'Hier, 16:45',
      icon: Icons.show_chart_rounded,
      isPositive: true,
    ),
    _HistoryItem(
      type: 'CNN',
      title: 'Classification d\'image',
      result: 'Orange',
      confidence: 89.7,
      date: 'Hier, 09:20',
      icon: Icons.image_rounded,
      imagePath: 'assets/images/2.jpg',
    ),
    _HistoryItem(
      type: 'Vocal',
      title: 'Commande vocale',
      result: 'Classifier image',
      confidence: 92.1,
      date: '2 Dec, 18:30',
      icon: Icons.mic_rounded,
    ),
    _HistoryItem(
      type: 'Stock',
      title: 'Prédiction GOOGL',
      result: '-1.2%',
      confidence: 65.8,
      date: '2 Dec, 14:00',
      icon: Icons.show_chart_rounded,
      isPositive: false,
    ),
    _HistoryItem(
      type: 'ANN',
      title: 'Classification données',
      result: 'Catégorie B',
      confidence: 91.4,
      date: '1 Dec, 10:30',
      icon: Icons.memory_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _selectedTabIndex = _tabController.index;
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<_HistoryItem> get _filteredItems {
    if (_selectedTabIndex == 0) return _allHistoryItems;
    final filterType = _tabs[_selectedTabIndex];
    return _allHistoryItems.where((item) => item.type == filterType).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.black87,
              size: 18,
            ),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Historique',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.delete_outline_rounded,
                color: Colors.grey[600],
                size: 20,
              ),
            ),
            onPressed: () => _showClearDialog(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Tab filter bar
          _buildTabBar(),
          const SizedBox(height: 8),
          // Stats summary
          _buildStatsSummary(),
          const SizedBox(height: 8),
          // History list
          Expanded(child: _buildHistoryList()),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      height: 44,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _tabs.length,
        itemBuilder: (context, index) {
          final isSelected = _selectedTabIndex == index;
          final count = index == 0
              ? _allHistoryItems.length
              : _allHistoryItems.where((i) => i.type == _tabs[index]).length;

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedTabIndex = index;
                _tabController.animateTo(index);
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: isSelected ? Colors.black : Colors.grey[100],
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _tabs[index],
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  if (count > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withOpacity(0.2)
                            : Colors.grey[300],
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        count.toString(),
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.black54,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatsSummary() {
    final items = _filteredItems;
    final avgConfidence = items.isEmpty
        ? 0.0
        : items.map((e) => e.confidence).reduce((a, b) => a + b) / items.length;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.grey[100]!, Colors.grey[50]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _buildStatItem(
            icon: Icons.analytics_rounded,
            label: 'Total',
            value: items.length.toString(),
          ),
          Container(width: 1, height: 40, color: Colors.grey[300]),
          _buildStatItem(
            icon: Icons.speed_rounded,
            label: 'Précision moy.',
            value: '${avgConfidence.toStringAsFixed(1)}%',
          ),
          Container(width: 1, height: 40, color: Colors.grey[300]),
          _buildStatItem(
            icon: Icons.today_rounded,
            label: 'Aujourd\'hui',
            value: items
                .where((i) => i.date.contains('Aujourd'))
                .length
                .toString(),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: Colors.black54, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[600])),
        ],
      ),
    );
  }

  Widget _buildHistoryList() {
    final items = _filteredItems;

    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.history_rounded,
                size: 40,
                color: Colors.grey[400],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Aucun historique',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Aucune activité pour ce filtre',
              style: TextStyle(fontSize: 13, color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return _buildSmartCard(item);
      },
    );
  }

  Widget _buildSmartCard(_HistoryItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            // TODO: Open detail
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Top row: icon, title, badge
                Row(
                  children: [
                    // Icon or image
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: _getTypeColor(item.type).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: item.imagePath != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.asset(
                                item.imagePath!,
                                fit: BoxFit.cover,
                                errorBuilder: (c, e, s) => Icon(
                                  item.icon,
                                  color: _getTypeColor(item.type),
                                  size: 26,
                                ),
                              ),
                            )
                          : Icon(
                              item.icon,
                              color: _getTypeColor(item.type),
                              size: 26,
                            ),
                    ),
                    const SizedBox(width: 14),
                    // Title and type
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: _getTypeColor(item.type),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  item.type,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                item.date,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Result row with confidence bar
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      // Result
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Résultat',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[500],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                if (item.type == 'Stock')
                                  Icon(
                                    item.isPositive == true
                                        ? Icons.trending_up_rounded
                                        : Icons.trending_down_rounded,
                                    color: item.isPositive == true
                                        ? Colors.green
                                        : Colors.red,
                                    size: 18,
                                  ),
                                if (item.type == 'Stock')
                                  const SizedBox(width: 4),
                                Text(
                                  item.result,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: item.type == 'Stock'
                                        ? (item.isPositive == true
                                              ? Colors.green
                                              : Colors.red)
                                        : Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Confidence
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Confiance',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[500],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              SizedBox(
                                width: 60,
                                height: 6,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(3),
                                  child: LinearProgressIndicator(
                                    value: item.confidence / 100,
                                    backgroundColor: Colors.grey[300],
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      _getConfidenceColor(item.confidence),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${item.confidence.toStringAsFixed(1)}%',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: _getConfidenceColor(item.confidence),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'CNN':
        return Colors.blue;
      case 'ANN':
        return Colors.purple;
      case 'Stock':
        return Colors.teal;
      case 'Vocal':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  Color _getConfidenceColor(double confidence) {
    if (confidence >= 90) return Colors.green;
    if (confidence >= 75) return Colors.orange;
    return Colors.red;
  }

  void _showClearDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Effacer l\'historique'),
        content: const Text(
          'Voulez-vous vraiment supprimer tout l\'historique ? Cette action est irréversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuler', style: TextStyle(color: Colors.grey[600])),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // TODO: Clear history
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Effacer'),
          ),
        ],
      ),
    );
  }
}

class _HistoryItem {
  final String type;
  final String title;
  final String result;
  final double confidence;
  final String date;
  final IconData icon;
  final String? imagePath;
  final bool? isPositive;

  _HistoryItem({
    required this.type,
    required this.title,
    required this.result,
    required this.confidence,
    required this.date,
    required this.icon,
    this.imagePath,
    this.isPositive,
  });
}
