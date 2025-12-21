import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:lottie/lottie.dart';
import 'services/classification_history_service.dart';

class StockScreen extends StatefulWidget {
  const StockScreen({super.key});

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  final TextEditingController _searchController = TextEditingController();
  final List<String> _popularStocks = [
    'AAPL',
    'GOOGL',
    'MSFT',
    'AMZN',
    'TSLA',
    'META',
    'NVDA',
    'NFLX',
  ];

  bool _isLoading = false;
  String? _errorMessage;
  Map<String, dynamic>? _stockData;
  String? _geminiAnalysis;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _analyzeStock(String symbol) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _stockData = null;
      _geminiAnalysis = null;
    });

    try {
      // Fetch stock data from Yahoo Finance
      final stockData = await _fetchYahooFinanceData(symbol.toUpperCase());

      // Get Gemini analysis
      final analysis = await _getGeminiAnalysis(
        symbol.toUpperCase(),
        stockData,
      );

      setState(() {
        _stockData = stockData;
        _geminiAnalysis = analysis;
        _isLoading = false;
      });

      // Save to history
      await _saveToHistory(symbol.toUpperCase(), stockData, analysis);
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<Map<String, dynamic>> _fetchYahooFinanceData(String symbol) async {
    try {
      // Yahoo Finance API v8 endpoint
      final url = Uri.parse(
        'https://query1.finance.yahoo.com/v8/finance/chart/$symbol?interval=1d&range=5d',
      );

      final response = await http.get(url);

      if (response.statusCode != 200) {
        // include body for easier debugging
        debugPrint(
          'Yahoo Finance HTTP ${response.statusCode}: ${response.body}',
        );
        throw Exception('Failed to fetch stock data: ${response.statusCode}');
      }

      final data = json.decode(response.body);

      // Defensive parsing: some fields may be absent depending on symbol
      final chart = (data['chart'] ?? {}) as Map<String, dynamic>;
      final results = chart['result'] as List<dynamic>?;
      if (results == null || results.isEmpty) {
        debugPrint(
          'Yahoo Finance returned empty result for $symbol: ${response.body}',
        );
        throw Exception('No data available for $symbol');
      }

      final result = results[0] as Map<String, dynamic>;
      final meta = result['meta'] as Map<String, dynamic>? ?? {};
      final indicators = result['indicators'] as Map<String, dynamic>? ?? {};
      final quoteList = indicators['quote'] as List<dynamic>?;
      final quote = (quoteList != null && quoteList.isNotEmpty)
          ? quoteList[0] as Map<String, dynamic>
          : {};

      // Try several fallbacks for current price
      double? currentPrice;
      if (meta.containsKey('regularMarketPrice') &&
          meta['regularMarketPrice'] != null) {
        currentPrice = (meta['regularMarketPrice'] as num).toDouble();
      } else if (quote.containsKey('close')) {
        final closeList = quote['close'] as List<dynamic>?;
        if (closeList != null && closeList.isNotEmpty) {
          final last = closeList.last;
          if (last != null) currentPrice = (last as num).toDouble();
        }
      }

      double? previousClose;
      if (meta.containsKey('previousClose') && meta['previousClose'] != null) {
        previousClose = (meta['previousClose'] as num).toDouble();
      } else if (quote.containsKey('close')) {
        final closeList = quote['close'] as List<dynamic>?;
        if (closeList != null && closeList.length >= 2) {
          final prev = closeList[closeList.length - 2];
          if (prev != null) previousClose = (prev as num).toDouble();
        }
      }

      final volumeList = quote['volume'] as List<dynamic>?;
      final volume =
          (volumeList != null &&
              volumeList.isNotEmpty &&
              volumeList.last != null)
          ? (volumeList.last as num).toInt()
          : (quote['volume'] is num ? (quote['volume'] as num).toInt() : 0);

      // Safe numeric defaults
      final safeCurrent = currentPrice ?? 0.0;
      final safePrevious = previousClose ?? safeCurrent;
      final change = safeCurrent - safePrevious;
      final changePercent = safePrevious != 0
          ? (change / safePrevious) * 100
          : 0.0;

      return {
        'symbol': symbol,
        'currentPrice': safeCurrent,
        'previousClose': safePrevious,
        'change': change,
        'changePercent': changePercent,
        'currency': meta['currency'] ?? 'USD',
        'marketState': meta['marketState'] ?? 'REGULAR',
        'volume': volume,
      };
    } catch (e) {
      debugPrint('Error fetching Yahoo Finance data for $symbol: $e');
      throw Exception('Error fetching Yahoo Finance data: $e');
    }
  }

  Future<String> _getGeminiAnalysis(
    String symbol,
    Map<String, dynamic> stockData,
  ) async {
    try {
      final apiKey = dotenv.env['GEMINI_KEY'];
      if (apiKey == null || apiKey.isEmpty) {
        throw Exception('GEMINI_KEY not found in .env');
      }

      // First, get available models
      final modelsUrl = Uri.parse(
        'https://generativelanguage.googleapis.com/v1/models?key=$apiKey',
      );

      final modelsResponse = await http.get(modelsUrl);
      if (modelsResponse.statusCode != 200) {
        throw Exception('Failed to fetch available models');
      }

      final modelsData = json.decode(modelsResponse.body);
      final models = modelsData['models'] as List;

      // Preferred models in order
      const preferredModels = [
        'gemini-2.5-flash',
        'gemini-2.5-pro',
        'gemini-2.0-flash',
        'gemini-2.0-flash-001',
        'gemini-2.0-flash-lite-001',
        'gemini-2.0-flash-lite',
        'gemini-1.5-flash',
        'gemini-1.5-pro',
      ];

      String? selectedModel;
      for (final preferred in preferredModels) {
        for (final model in models) {
          final modelName = model['name'] as String;
          if (modelName.contains(preferred)) {
            selectedModel = modelName;
            break;
          }
        }
        if (selectedModel != null) break;
      }

      if (selectedModel == null) {
        throw Exception('No compatible Gemini model found');
      }

      // Build the analysis prompt
      final prompt =
          '''
Analyze this stock data for $symbol:

Current Price: ${stockData['currentPrice']} ${stockData['currency']}
Previous Close: ${stockData['previousClose']} ${stockData['currency']}
Change: ${stockData['change'].toStringAsFixed(2)} (${stockData['changePercent'].toStringAsFixed(2)}%)
Volume: ${stockData['volume']}
Market State: ${stockData['marketState']}

Provide a complete analysis covering:
1. Current trend: Is the stock trending UP or DOWN?
2. Key factors influencing this movement
3. Short-term outlook for the next few days

Write 2-3 complete sentences. End with a clear conclusion.
''';

      // Call Gemini API
      final geminiUrl = Uri.parse(
        'https://generativelanguage.googleapis.com/v1/$selectedModel:generateContent?key=$apiKey',
      );

      final geminiResponse = await http.post(
        geminiUrl,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {
            'temperature': 0.7,
            'maxOutputTokens': 500,
            'stopSequences': [],
          },
        }),
      );

      if (geminiResponse.statusCode == 200) {
        final geminiData = json.decode(geminiResponse.body);
        final candidates = geminiData['candidates'] as List;
        if (candidates.isNotEmpty) {
          final content = candidates[0]['content'];
          final parts = content['parts'] as List;
          if (parts.isNotEmpty) {
            return parts[0]['text'] as String;
          }
        }
        throw Exception('No analysis generated');
      } else {
        throw Exception('Gemini API error: ${geminiResponse.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting Gemini analysis: $e');
    }
  }

  Future<void> _saveToHistory(
    String symbol,
    Map<String, dynamic> stockData,
    String analysis,
  ) async {
    try {
      final historyService = ClassificationHistoryService();

      final title =
          '$symbol - ${stockData['changePercent'] >= 0 ? '↑' : '↓'} ${stockData['changePercent'].toStringAsFixed(2)}%';
      final result = '${stockData['currentPrice']} ${stockData['currency']}';

      // Use absolute change percentage as "confidence"
      final confidence = stockData['changePercent'].abs().toDouble();

      await historyService.saveClassification(
        type: 'Stock',
        title: title,
        result: analysis.length > 150
            ? '${analysis.substring(0, 150)}...'
            : analysis,
        confidence: confidence > 100 ? 100 : confidence,
        imageBytes: Uint8List(0), // No image for stocks
      );
    } catch (e) {
      debugPrint('Error saving to history: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Analyse de Stock',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(16),
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Entrez un symbole (ex: AAPL)',
                  hintStyle: TextStyle(color: Colors.grey[400]),
                  prefixIcon: const Icon(Icons.search, color: Colors.black54),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.send_rounded, color: Colors.black87),
                    onPressed: () {
                      if (_searchController.text.isNotEmpty) {
                        _analyzeStock(_searchController.text);
                      }
                    },
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                textCapitalization: TextCapitalization.characters,
                onSubmitted: (value) {
                  if (value.isNotEmpty) {
                    _analyzeStock(value);
                  }
                },
              ),
            ),
          ),

          // Popular stocks
          if (_stockData == null && !_isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Actions populaires',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _popularStocks.map((symbol) {
                      return Material(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: () => _analyzeStock(symbol),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.trending_up_rounded,
                                  size: 18,
                                  color: Colors.grey[700],
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  symbol,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey[800],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 20),

          // Results area
          Expanded(
            child: SingleChildScrollView(
              child: _isLoading
                  ? SizedBox(
                      height: MediaQuery.of(context).size.height * 0.5,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Lottie.asset(
                              'assets/images/lottie/Loading_prediction.json',
                              width: 120,
                              height: 120,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Analyse en cours...',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _errorMessage != null
                  ? SizedBox(
                      height: MediaQuery.of(context).size.height * 0.5,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Lottie.asset(
                                'assets/images/lottie/error.json',
                                width: 120,
                                height: 120,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Erreur',
                                style: TextStyle(
                                  color: Colors.red[700],
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : _stockData != null
                  ? _buildResultCard()
                  : SizedBox(
                      height: MediaQuery.of(context).size.height * 0.5,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Lottie.asset(
                              'assets/images/lottie/empty_prediction.json',
                              width: 180,
                              height: 200,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Recherchez un symbole',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard() {
    if (_stockData == null) return const SizedBox.shrink();

    final isPositive = (_stockData!['change'] as num) >= 0;
    final color = isPositive ? Colors.green : Colors.red;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Stock info card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                // Symbol
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.inventory_rounded,
                        size: 20,
                        color: Colors.grey[700],
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _stockData!['symbol'],
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Current price
                Text(
                  '${_stockData!['currentPrice'].toStringAsFixed(2)} ${_stockData!['currency']}',
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),

                // Change
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPositive
                            ? Icons.trending_up_rounded
                            : Icons.trending_down_rounded,
                        color: color,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${isPositive ? '+' : ''}${_stockData!['change'].toStringAsFixed(2)} (${isPositive ? '+' : ''}${_stockData!['changePercent'].toStringAsFixed(2)}%)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Additional info
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildInfoItem(
                      'Clôture préc.',
                      '${_stockData!['previousClose'].toStringAsFixed(2)}',
                    ),
                    Container(width: 1, height: 40, color: Colors.grey[300]),
                    _buildInfoItem(
                      'Volume',
                      _formatVolume(_stockData!['volume']),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Gemini analysis card
          if (_geminiAnalysis != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.purple.shade50, Colors.blue.shade50],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.psychology_rounded,
                          color: Colors.purple,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Analyse Gemini AI',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _geminiAnalysis!,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[800],
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  String _formatVolume(num volume) {
    if (volume >= 1000000000) {
      return '${(volume / 1000000000).toStringAsFixed(2)}B';
    } else if (volume >= 1000000) {
      return '${(volume / 1000000).toStringAsFixed(2)}M';
    } else if (volume >= 1000) {
      return '${(volume / 1000).toStringAsFixed(2)}K';
    }
    return volume.toString();
  }
}
