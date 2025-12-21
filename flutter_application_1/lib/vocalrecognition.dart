import 'package:flutter/material.dart';
import 'home/drawer.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:lottie/lottie.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';
import 'services/classification_history_service.dart';

enum AssistantState { ready, listening, processing, speaking, error }

class VocalRecognitionScreen extends StatefulWidget {
  const VocalRecognitionScreen({super.key});

  @override
  State<VocalRecognitionScreen> createState() => _VocalRecognitionScreenState();
}

class _VocalRecognitionScreenState extends State<VocalRecognitionScreen>
    with SingleTickerProviderStateMixin {
  late stt.SpeechToText _speech;
  bool _isListening = false;
  String _text = 'Dites quelque chose...';
  String _geminiResponse = '';
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  final FlutterTts _flutterTts = FlutterTts();
  bool _isTtsEnabled = true;
  AssistantState _currentState = AssistantState.ready;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _requestPermissions();
    _initTts();
  }

  @override
  void dispose() {
    _speech.stop();
    _pulseController.dispose();
    _flutterTts.stop();
    super.dispose();
  }

  void _updateState(AssistantState newState) {
    setState(() {
      _currentState = newState;
      _isLoading = newState == AssistantState.processing;
    });
  }

  Future<void> _requestPermissions() async {
    try {
      var micStatus = await Permission.microphone.status;
      if (!micStatus.isGranted) {
        micStatus = await Permission.microphone.request();
      }

      if (micStatus.isGranted) {
        await _initSpeech();
      } else if (micStatus.isPermanentlyDenied) {
        if (mounted) {
          _showPermissionDeniedDialog();
        }
      }
    } on MissingPluginException catch (e) {
      // Permission plugin not available (likely hot-reloaded after adding plugin).
      // Fall back to initializing speech_to_text which may handle permissions itself.
      print('Permission plugin missing in _requestPermissions: $e');
      await _initSpeech();
    } catch (e) {
      print('Error requesting permission: $e');
    }
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Permission requise'),
        content: const Text(
          'L\'accès au microphone est nécessaire pour utiliser l\'assistant vocal. '
          'Veuillez activer la permission dans les paramètres de l\'application.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('Ouvrir les paramètres'),
          ),
        ],
      ),
    );
  }

  Future<void> _initTts() async {
    try {
      await _flutterTts.setLanguage('fr-FR');
      await _flutterTts.setSpeechRate(0.6);
      await _flutterTts.setVolume(1.0);
    } catch (e) {
      // ignore errors
    }
    _flutterTts.setCompletionHandler(() {
      if (mounted) {
        _updateState(AssistantState.ready);
      }
    });
  }

  Future<bool> _initSpeech() async {
    try {
      bool available = await _speech.initialize(
        onStatus: (status) {
          print('Speech status: $status');
        },
        onError: (error) {
          print('Speech error: $error');
        },
      );
      return available;
    } catch (e) {
      print('Init speech error: $e');
      return false;
    }
  }

  Future<void> _toggleListening() async {
    if (!_isListening) {
      // Check microphone permission. Wrap plugin call to avoid MissingPluginException
      bool permissionGranted = false;
      try {
        var micStatus = await Permission.microphone.status;
        if (micStatus.isGranted) {
          permissionGranted = true;
        } else {
          micStatus = await Permission.microphone.request();
          permissionGranted = micStatus.isGranted;
        }
      } on MissingPluginException catch (e) {
        // Permission plugin missing at runtime (likely hot-reload after adding plugin).
        // Fall back to allowing speech_to_text to initialize and manage permissions.
        print('Permission plugin missing: $e');
        permissionGranted = true;
      } catch (e) {
        print('Permission check error: $e');
        permissionGranted = false;
      }

      if (!permissionGranted) {
        if (mounted) {
          _showPermissionDeniedDialog();
        }
        return;
      }

      // Initialize speech if needed
      if (!_speech.isAvailable) {
        bool available = await _initSpeech();
        if (!available) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'La reconnaissance vocale n\'est pas disponible sur cet appareil.',
                ),
                duration: Duration(seconds: 3),
              ),
            );
          }
          return;
        }
      }

      // Start listening
      setState(() {
        _isListening = true;
        _text = '';
        _geminiResponse = '';
      });
      _updateState(AssistantState.listening);
      _pulseController.repeat(reverse: true);

      await _speech.listen(
        onResult: (val) {
          setState(() {
            _text = val.recognizedWords;
          });
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        cancelOnError: true,
        partialResults: true,
      );
    } else {
      _speech.stop();
      _pulseController.stop();
      _pulseController.reset();
      setState(() => _isListening = false);

      if (_text.isNotEmpty && _text != 'Dites quelque chose...') {
        _updateState(AssistantState.processing);
        _sendToGemini();
      } else {
        _updateState(AssistantState.ready);
      }
    }
  }

  Future<void> _sendToGemini() async {
    _updateState(AssistantState.processing);
    try {
      final geminiKey = dotenv.env['GEMINI_KEY'] ?? '';
      if (geminiKey.isEmpty) {
        _updateState(AssistantState.error);
        setState(() {
          _geminiResponse = 'Erreur: clé API non fournie dans .env';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('GEMINI_KEY non défini dans .env')),
        );
        return;
      }

      final response = await _callGemini(_text, geminiKey);

      setState(() {
        _geminiResponse = response;
      });

      // Save to Firestore history with type='Vocal'
      try {
        await ClassificationHistoryService().saveClassification(
          type: 'Vocal',
          title: _text.length > 50 ? '${_text.substring(0, 50)}...' : _text,
          result: response.length > 100
              ? '${response.substring(0, 100)}...'
              : response,
          confidence: 100.0,
          imageBytes: Uint8List(0), // Vocal has no image - pass empty bytes
        );
      } catch (e) {
        // Log but don't block the flow if saving fails
        print('Failed to save vocal result to history: $e');
      }

      if (_isTtsEnabled) {
        _updateState(AssistantState.speaking);
        try {
          await _flutterTts.speak(_geminiResponse);
        } catch (e) {
          _updateState(AssistantState.ready);
        }
      } else {
        _updateState(AssistantState.ready);
      }
    } catch (e) {
      _updateState(AssistantState.error);
      final errStr = e.toString();
      if (errStr.contains('HTTP 429') ||
          errStr.contains('quota') ||
          errStr.contains('RESOURCE_EXHAUSTED')) {
        setState(() {
          _geminiResponse =
              'Quota Gemini dépassé. Vérifiez votre plan ou votre clé API.';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Quota Gemini dépassé.'),
            duration: Duration(seconds: 4),
          ),
        );
      } else {
        setState(() {
          _geminiResponse = 'Erreur: $e';
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erreur API: $e')));
      }
    }
  }

  Future<String> _callGemini(String prompt, String apiKey) async {
    // Try to list available models first so we can pick a supported generation model.
    List<String> availableModels = [];
    try {
      final listUri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1/models?key=$apiKey',
      );
      final listRes = await http.get(listUri);
      if (listRes.statusCode == 200) {
        final Map<String, dynamic> listBody = jsonDecode(listRes.body);
        availableModels =
            (listBody['models'] as List?)
                ?.map((m) => m['name']?.toString() ?? '')
                .where((s) => s.isNotEmpty)
                .toList() ??
            [];
      }
    } catch (e) {
      // ignore — we'll try a sensible default model below
    }

    // Preferred order for text generation
    final preferredOrder = [
      'gemini-2.5-flash',
      'gemini-2.5-pro',
      'gemini-2.0-flash',
      'gemini-2.0-flash-001',
      'gemini-2.0-flash-lite-001',
      'gemini-2.0-flash-lite',
    ];

    String selectedModelName = '';
    for (final pref in preferredOrder) {
      final found = availableModels.firstWhere(
        (m) => m.contains(pref),
        orElse: () => '',
      );
      if (found.isNotEmpty) {
        selectedModelName =
            found; // full resource name e.g. 'models/gemini-2.5-flash'
        break;
      }
    }

    if (selectedModelName.isEmpty) {
      // fallback to any gemini model
      final anyGemini = availableModels.firstWhere(
        (m) => m.contains('gemini'),
        orElse: () => '',
      );
      if (anyGemini.isNotEmpty) selectedModelName = anyGemini;
    }

    if (selectedModelName.isEmpty) {
      // last resort default
      selectedModelName = 'models/gemini-2.5-flash';
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1/$selectedModelName:generateContent?key=$apiKey',
    );

    final Map<String, dynamic> payload = {
      'contents': [
        {
          'parts': [
            {'text': prompt},
          ],
        },
      ],
      'generationConfig': {'temperature': 0.2, 'maxOutputTokens': 512},
    };

    http.Response res;
    try {
      res = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );
    } catch (e) {
      throw Exception('Request failed: $e');
    }

    if (res.statusCode == 200) {
      final Map<String, dynamic> body = jsonDecode(res.body);
      if (body.containsKey('candidates') &&
          body['candidates'] is List &&
          body['candidates'].isNotEmpty) {
        final first = body['candidates'][0];
        if (first.containsKey('content') &&
            first['content'] is Map &&
            first['content'].containsKey('parts')) {
          final parts = first['content']['parts'];
          if (parts is List &&
              parts.isNotEmpty &&
              parts[0].containsKey('text')) {
            return parts[0]['text'].toString();
          }
        }
        return body['candidates'].map((c) => c.toString()).join('\n');
      }
      return body.toString();
    }

    if (res.statusCode == 404) {
      if (availableModels.isNotEmpty) {
        throw Exception(
          'HTTP 404: ${res.body}\nAvailable models: ${availableModels.join(', ')}',
        );
      }
    }

    throw Exception('HTTP ${res.statusCode}: ${res.body}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: Builder(
          builder: (context) => IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.menu_rounded,
                color: Colors.black87,
                size: 20,
              ),
            ),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: const Text(
          'Assistant Vocal',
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
                Icons.info_outline_rounded,
                color: Colors.grey[600],
                size: 20,
              ),
            ),
            onPressed: () => _showInfoDialog(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: const AppDrawer(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 20),
              // Header text
              Text(
                _isListening ? 'Écoute en cours...' : 'Appuyez pour parler',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: _isListening ? Colors.black : Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Donnez une commande vocale',
                style: TextStyle(fontSize: 14, color: Colors.grey[500]),
              ),
              const SizedBox(height: 40),

              // Mic button with pulse animation using Lottie
              GestureDetector(
                onTap: _isLoading ? null : _toggleListening,
                child: AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _isListening ? _pulseAnimation.value : 1.0,
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isListening
                              ? Colors.black
                              : (_isLoading ? Colors.grey[300] : Colors.white),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  (_isListening ? Colors.black : Colors.black)
                                      .withOpacity(_isListening ? 0.3 : 0.05),
                              blurRadius: 30,
                              spreadRadius: _isListening ? 10 : 0,
                            ),
                          ],
                        ),
                        child: Center(
                          child: _isLoading
                              ? const CircularProgressIndicator(
                                  color: Colors.blue,
                                )
                              : Lottie.asset(
                                  'assets/images/lottie/vocal_translate.json',
                                  width: 110,
                                  height: 130,
                                  fit: BoxFit.contain,
                                ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              // Status indicator
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _isListening
                      ? Colors.black.withOpacity(0.1)
                      : (_isLoading
                            ? Colors.blue.withOpacity(0.1)
                            : Colors.grey[100]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isListening
                            ? Colors.black
                            : (_isLoading ? Colors.blue : Colors.grey[400]),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isListening
                          ? 'Enregistrement...'
                          : (_isLoading ? 'Traitement...' : 'En attente'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _isListening
                            ? Colors.black
                            : (_isLoading ? Colors.blue : Colors.grey[600]),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              // Transcription box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _isListening
                        ? Colors.blue.withOpacity(0.3)
                        : Colors.grey[200]!,
                    width: 2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.text_fields_rounded,
                          size: 18,
                          color: Colors.grey[500],
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Transcription',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _text,
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.5,
                        color: _text == 'Dites quelque chose...'
                            ? Colors.grey[400]
                            : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Gemini Response box
              if (_geminiResponse.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.blue[50]!, Colors.blue[100]!],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.blue[200]!, width: 2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.auto_awesome,
                            size: 18,
                            color: Colors.blue[700],
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Réponse Gemini',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.blue[700],
                            ),
                          ),
                          const Spacer(),
                          // TTS Toggle
                          Row(
                            children: [
                              Icon(
                                _isTtsEnabled
                                    ? Icons.volume_up
                                    : Icons.volume_off,
                                size: 16,
                                color: Colors.blue[700],
                              ),
                              const SizedBox(width: 4),
                              Switch(
                                value: _isTtsEnabled,
                                onChanged: (val) {
                                  setState(() {
                                    _isTtsEnabled = val;
                                    if (!val) _flutterTts.stop();
                                  });
                                },
                                activeColor: Colors.blue[700],
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _geminiResponse,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.5,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),

              if (_geminiResponse.isNotEmpty) const SizedBox(height: 24),

              // Quick commands section
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.lightbulb_outline_rounded,
                          size: 18,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Commandes suggérées',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildQuickCommand('Bonjour'),
                        _buildQuickCommand("Comment ça va ?"),
                        _buildQuickCommand("Quel temps fait-il aujourd'hui ?"),
                        _buildQuickCommand(
                          'Donne-moi un résumé de mon dernier scan',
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
    );
  }

  Widget _buildQuickCommand(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, color: Colors.grey[700]),
      ),
    );
  }

  void _showInfoDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 80),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        actionsPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.mic_rounded, color: Colors.black),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Assistant Vocal',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: const Text(
          "Fonctionnement :\n\n"
          "• Activation du micro (commande vocale)\n"
          "• Conversion voix → texte (Speech-to-Text)\n"
          "• Envoi du texte à une API (GPT / Gemini)\n"
          "• Réception de la réponse : affichage et synthèse vocale (Text-to-Speech)\n\n"
          "Cet assistant répond au texte reçu en affichant la réponse et en la lisant à voix haute si le TTS est activé.",
          style: TextStyle(fontSize: 14, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: Colors.grey[700]),
            child: const Text('Compris'),
          ),
        ],
      ),
    );
  }
}
