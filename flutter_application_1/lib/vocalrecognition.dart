import 'package:flutter/material.dart';
import 'drawer.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class VocalRecognitionScreen extends StatefulWidget {
  const VocalRecognitionScreen({super.key});

  @override
  State<VocalRecognitionScreen> createState() => _VocalRecognitionScreenState();
}

class _VocalRecognitionScreenState extends State<VocalRecognitionScreen> {
  late stt.SpeechToText _speech;
  bool _isListening = false;
  String _text = 'dite quelque chose...';

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: (val) => setState(() {}),
        onError: (val) => setState(() {}),
      );
      if (available) {
        setState(() => _isListening = true);
        _speech.listen(
          onResult: (val) {
            setState(() {
              _text = val.recognizedWords;
            });
          },
        );
      }
    } else {
      _speech.stop();
      setState(() => _isListening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vocal Recognition')),
      drawer: const AppDrawer(),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Text(
                'Enregistrer votre voix',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              CircleAvatar(
                radius: 70,
                backgroundColor: Colors.white,
                backgroundImage: AssetImage('images/1.jpg'),
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _text,
                  style: TextStyle(
                    color: _text == 'PARLEZ...' ? Colors.grey : Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: Icon(_isListening ? Icons.mic : Icons.mic_none),
                  label: Text(
                    _isListening ? 'Stop Listening' : 'Start Listening',
                  ),
                  onPressed: _toggleListening,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
