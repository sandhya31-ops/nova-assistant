
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart';

// ==========================================
// MAIN
// ==========================================

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NovaApp());
}

// ==========================================
// NOVA APP
// ==========================================

class NovaApp extends StatelessWidget {
  const NovaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NOVA AI',
      theme: ThemeData.dark(),
      home: const NovaHome(),
    );
  }
}

// ==========================================
// NOVA HOME
// ==========================================

class NovaHome extends StatefulWidget {
  const NovaHome({super.key});

  @override
  State<NovaHome> createState() => _NovaHomeState();
}

class _NovaHomeState extends State<NovaHome> {
  // ========================================
  // VARIABLES
  // ========================================

  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _isListening = false;
  bool _isSpeaking = false;
  bool _isProcessing = false;

  String _recognizedText = '';
  String _novaResponse = '';
  String _status = 'INITIALIZING NOVA...';

  static const String backendUrl =
      'http://192.168.1.75:3000/chat';
String? previousInteractionId;
  // ========================================
  // CLEAN TEXT FOR VOICE
  // ========================================

  String cleanForSpeech(String input) {
    String text = input;

    text = text.replaceAll(
      RegExp(r'```[\s\S]*?```'),
      '',
    );

    text = text.replaceAll(
      RegExp(r'^#{1,6}\s*', multiLine: true),
      '',
    );

    text = text.replaceAll('**', '');
    text = text.replaceAll('__', '');
    text = text.replaceAll('*', '');
    text = text.replaceAll('_', '');

    text = text.replaceAll(
      RegExp(r'^\s*[-]{3,}\s*$', multiLine: true),
      '',
    );

    text = text.replaceAll('`', '');

    text = text.replaceAll(
      RegExp(r'\s+'),
      ' ',
    );

    return text.trim();
  }

  // ========================================
  // BUILT-IN RESPONSES
  // ========================================

  String? getBuiltInResponse(String message) {
    final text = message.toLowerCase().trim();

    if (RegExp(r'\b(hello|hi|hey)\b').hasMatch(text)) {
      return 'Hello! I am NOVA. '
          'It is lovely to hear from you. '
          'What can I help you with?';
    }

    if (text.contains('your name') ||
        text.contains('who are you')) {
      return 'I am NOVA, your personal AI assistant.';
    }

    if (text.contains('how are you')) {
      return 'I am doing great! Thank you for asking. '
          'How are you?';
    }

    if (text.contains('time')) {
      final now = DateTime.now();

      final hour = now.hour % 12 == 0
          ? 12
          : now.hour % 12;

      final minute = now.minute.toString().padLeft(2, '0');

      final period = now.hour >= 12 ? 'PM' : 'AM';

      return 'It is $hour:$minute $period.';
    }

    if (text.contains('date') ||
        text == 'today' ||
        text.contains("today's date") ||
        text.contains('what day is it')) {
      final now = DateTime.now();

      return 'Today is '
          '${now.day}/${now.month}/${now.year}.';
    }

    if (text.contains('thank')) {
      return 'You are most welcome! '
          'I am always happy to help.';
    }

    if (text.contains('goodbye') ||
        RegExp(r'\bbye\b').hasMatch(text)) {
      return 'Goodbye! I will be here whenever you need me.';
    }

    if (text.contains('help')) {
      return 'You can ask me questions, have conversations, '
          'or ask me about the time and date. '
          'I am still learning new abilities!';
    }

    if (text.contains('open youtube')) {
      return 'Opening YouTube is a feature we will add soon. '
          'I cannot open it just yet.';
    }

    // Unknown questions should go to Gemini.
    return null;
  }

  // ========================================
  // CONNECT TO NOVA BACKEND
  // ========================================

  Future<String> askNova(String message) async {
    // 1. Check local responses first.
    final quickResponse = getBuiltInResponse(message);

    if (quickResponse != null) {
      debugPrint('[NOVA] Instant local response');
      return quickResponse;
    }

    // 2. Contact Gemini for other questions.
    try {
      debugPrint('[NOVA] Connecting to backend...');

      final response = await http.post(
        Uri.parse(backendUrl),
        headers: {
          'Content-Type': 'application/json',
        },
       body: jsonEncode({
  'message': message,
  if (previousInteractionId != null)
    'previousInteractionId': previousInteractionId,
}),
      ).timeout(const Duration(seconds: 12));

      debugPrint(
        '[NOVA] Server status: ${response.statusCode}',
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final reply = data['reply'];
        final interactionId = data['interactionId'];

if (interactionId is String && interactionId.isNotEmpty) {
  previousInteractionId = interactionId;
}

        if (reply is String && reply.trim().isNotEmpty) {
          debugPrint('[NOVA] AI response received');
          return reply;
        }
      }

      if (response.statusCode == 429) {
        return 'My AI service has reached its free usage limit. '
            'Please try again later.';
      }

      debugPrint('[NOVA] Gemini returned an error');

    } catch (e) {
      debugPrint('[NOVA] Backend error: $e');
    }

    // 3. Fallback if Gemini is unavailable.
    return 'I am sorry, my AI connection is unavailable right now. '
        'Please try again in a moment.';
  }

  // ========================================
  // INITIALIZE NOVA
  // ========================================

  @override
  void initState() {
    super.initState();
    _initializeNova();
  }

  Future<void> _initializeNova() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);

      _tts.setCompletionHandler(() {
        if (mounted) {
          setState(() {
            _isSpeaking = false;
            _status = 'NOVA IS READY';
          });
        }
      });

      final available = await _speech.initialize(
        onStatus: (status) {
          if (mounted && status == 'notListening') {
            setState(() {
              _isListening = false;
            });
          }
        },
        onError: (error) {
          if (mounted) {
            setState(() {
              _isListening = false;
              _status = 'VOICE ERROR: ${error.errorMsg}';
            });
          }
        },
      );

      if (!mounted) return;

      setState(() {
        _status = available
            ? 'NOVA IS READY'
            : 'SPEECH RECOGNITION UNAVAILABLE';
      });
    } catch (e) {
      debugPrint('[NOVA] Initialization error: $e');

      if (mounted) {
        setState(() {
          _status = 'INITIALIZATION ERROR';
        });
      }
    }
  }

  // ========================================
  // START LISTENING
  // ========================================

  Future<void> _startListening() async {
    if (_isProcessing) return;

    await _tts.stop();

    if (_isListening) return;

    if (mounted) {
      setState(() {
        _recognizedText = '';
        _novaResponse = '';
        _status = 'NOVA IS LISTENING...';
        _isListening = true;
        _isSpeaking = false;
      });
    }

    try {
      await _speech.listen(
        listenOptions: SpeechListenOptions(
          listenFor: const Duration(seconds: 15),
          pauseFor: const Duration(seconds: 3),
        ),
        onResult: (result) {
          if (!mounted) return;

          setState(() {
            _recognizedText = result.recognizedWords;
          });

          if (result.finalResult &&
              result.recognizedWords.trim().isNotEmpty) {
            _respond(result.recognizedWords);
          }
        },
      );
    } catch (e) {
      debugPrint('[NOVA] Listening error: $e');

      if (mounted) {
        setState(() {
          _isListening = false;
          _status = 'COULD NOT START LISTENING';
        });
      }
    }
  }

  // ========================================
  // PROCESS USER MESSAGE
  // ========================================

  Future<void> _respond(String command) async {
    if (_isProcessing) return;

    _isProcessing = true;

    await _speech.stop();

    if (!mounted) {
      _isProcessing = false;
      return;
    }

    setState(() {
      _isListening = false;
      _status = 'THINKING...';
    });

    try {
      final response = await askNova(command);
      debugPrint('[NOVA] Displaying response: $response');

      if (!mounted) return;

      setState(() {
        _novaResponse = response;
        _status = 'NOVA IS SPEAKING...';
        _isSpeaking = true;
      });

      await _tts.speak(cleanForSpeech(response));
    } catch (e) {
      debugPrint('[NOVA] Response error: $e');

      if (mounted) {
        setState(() {
          _status = 'SOMETHING WENT WRONG';
          _isSpeaking = false;
        });
      }
    } finally {
      _isProcessing = false;
    }
  }

  // ========================================
  // MICROPHONE BUTTON
  // ========================================

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stop();

      if (mounted) {
        setState(() {
          _isListening = false;
          _status = 'NOVA IS READY';
        });
      }
    } else {
      await _startListening();
    }
  }

  // ========================================
  // DISPOSE
  // ========================================

  @override
  void dispose() {
    _speech.cancel();
    _tts.stop();
    super.dispose();
  }

  // ========================================
  // NOVA USER INTERFACE
  // ========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090D18),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 20),

              const Text(
                'N O V A',
                style: TextStyle(
                  fontSize: 34,
                  letterSpacing: 5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF64D8FF),
                ),
              ),

              const SizedBox(height: 10),

              const Text(
                'YOUR PERSONAL AI ASSISTANT',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 2,
                  color: Colors.white54,
                ),
              ),

              const Spacer(),

              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 170,
                width: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFF64D8FF),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF64D8FF).withValues(
                        alpha: _isListening ? 0.5 : 0.2,
                      ),
                      blurRadius: _isListening ? 55 : 30,
                      spreadRadius: _isListening ? 12 : 4,
                    ),
                  ],
                ),
                child: Icon(
                  _isListening
                      ? Icons.graphic_eq
                      : _isSpeaking
                          ? Icons.volume_up
                          : Icons.auto_awesome,
                  size: 85,
                  color: const Color(0xFF64D8FF),
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Hello, I am NOVA.',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 20),

              if (_recognizedText.isNotEmpty)
                Text(
                  'You: $_recognizedText',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),

              
if (_novaResponse.isNotEmpty) ...[
  const SizedBox(height: 15),
  Container(
    width: double.infinity,
    constraints: const BoxConstraints(
      minHeight: 70,
      maxHeight: 160,
    ),
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: const Color(0xFF14253B),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: const Color(0xFF64D8FF).withValues(alpha: 0.3),
      ),
    ),
    child: SingleChildScrollView(
      child: Text(
        'NOVA: $_novaResponse',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 15,
          color: Colors.white,
          height: 1.5,
        ),
      ),
    ),
  ),
] else ...[
  const Text(
    'Talk to me. I am listening.',
    textAlign: TextAlign.center,
    style: TextStyle(
      fontSize: 15,
      color: Colors.white70,
    ),
  ),
],


              const Spacer(),

              Text(
                _status,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  letterSpacing: 2,
                  color: Color(0xFF64D8FF),
                ),
              ),

              const SizedBox(height: 25),

              SizedBox(
                height: 68,
                width: 68,
                child: ElevatedButton(
                  onPressed: _toggleListening,
                  style: ElevatedButton.styleFrom(
                    shape: const CircleBorder(),
                    backgroundColor: const Color(0xFF164D72),
                    foregroundColor: const Color(0xFF64D8FF),
                    padding: EdgeInsets.zero,
                  ),
                  child: Icon(
                    _isListening ? Icons.stop : Icons.mic,
                    size: 35,
                  ),
                ),
              ),

              const SizedBox(height: 18),

              const Text(
                'TAP TO SPEAK',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 2,
                  color: Colors.white38,
                ),
              ),

              const SizedBox(height: 15),
            ],
          ),
        ),
      ),
    );
  }
}
