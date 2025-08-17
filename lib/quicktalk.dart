import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:quicktalk/ads.dart';
import 'package:quicktalk/photo.dart';
import 'package:quicktalk/suggestion.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:camera/camera.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';

class MainQuick extends StatefulWidget {
  const MainQuick({super.key});

  @override
  State<MainQuick> createState() => _MainQuickState();
}

class _MainQuickState extends State<MainQuick> {
  int _selectedIndex = 0;
  late List<Widget> _pages;
  List<CameraDescription> _cameras = [];

  @override
  void initState() {
    super.initState();

    _pages = [
      const QuickCommunicationPage(),
      const CustomTab(),
      const CameraScreen(),
      const LibraryPage(),
    ];
  }

  Future<void> _initCameras() async {
    try {
      final cameras = await availableCameras();
      setState(() {
        _cameras = cameras;
        _pages = [
          const QuickCommunicationPage(),
          const CustomTab(),
          CameraScreen(),
          const LibraryPage(),
        ];
      });
    } catch (e) {
      print('Error menginisialisasi kamera: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menginisialisasi kamera: $e')),
      );
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
       body: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: _pages,
            ),
          ),
     BannerAdWidget(), // Tambahkan BannerAdWidget di bawah
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.chat),
            label: 'Cepat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.edit),
            label: 'Kustom',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.camera_alt),
            label: 'Kamera',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.library_books),
            label: 'Perpustakaan',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor:  const Color(0xFF5B61D9),
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: _onItemTapped,
      ),
    );
  }
}


class QuickCommunicationPage extends StatefulWidget {
  const QuickCommunicationPage({super.key});

  @override
  _QuickCommunicationPageState createState() => _QuickCommunicationPageState();
}

class _QuickCommunicationPageState extends State<QuickCommunicationPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  static final FlutterTts _flutterTts = FlutterTts();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    loadAndApplySettings();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _flutterTts.stop();
    super.dispose();
  }

  static Future<void> loadAndApplySettings() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    double speechRate = prefs.getDouble('speechRate') ?? 0.5;
    double pitch = prefs.getDouble('pitch') ?? 1.0;
    String? voiceName = prefs.getString('voiceName');
    String? voiceLocale = prefs.getString('voiceLocale');

    await _flutterTts.setSpeechRate(speechRate);
    await _flutterTts.setPitch(pitch);

    if (voiceName != null && voiceLocale != null) {
      await _flutterTts.setVoice({
        'name': voiceName,
        'locale': voiceLocale,
      });
    } else {
      await _flutterTts.setLanguage('id-ID');
    }
  }

  void _showCustomBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: const CustomTab(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        centerTitle: false,
        title: Text(
          "Quick Communication",
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF333333),
          ),
        ),
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_rounded,
            color: Color(0xFF333333),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Color(0xFF5B61D9),
                ),
              ),
              onPressed: () {
                _showCustomBottomSheet(context);
              },
            ),
          ),
        ],
      ),
      body: const AIGeneratedTab(),
    );
  }
}

class AIGeneratedTab extends StatefulWidget {
  const AIGeneratedTab({super.key});

  @override
  _AIGeneratedTabState createState() => _AIGeneratedTabState();
}

class _AIGeneratedTabState extends State<AIGeneratedTab> {
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _writeController = TextEditingController();
  List<String> suggestions = [];
  List<String> responses = [];
  bool isLoading = false;
  bool isOverlayVisible = false;
  bool isWriteInputVisible = false;
  String overlayText = "";
  bool _isListening = false;
  bool _showResponseList = false;
  final stt.SpeechToText _speech = stt.SpeechToText();
  String _username = "";
  String _aiPersonalization = "";
  final FlutterTts flutterTts = FlutterTts();
  final FocusNode _inputFocus = FocusNode();
  final FocusNode _micFocus = FocusNode();
  final FocusNode _writeFocus = FocusNode();
  String? _lastInput;

  @override
  void initState() {
    super.initState();
    _initSpeech();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _username = prefs.getString('username') ?? '';
      _aiPersonalization = prefs.getString('ai_personalization') ?? '';
    });
  }

  void _initSpeech() async {
    bool available = await _speech.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          setState(() {
            _isListening = false;
          });
        }
      },
      onError: (error) => print('Speech recognition error: $error'),
    );
    if (!available) {
      print('Speech recognition not available');
    }
  }

void _startListening() async {
  if (!_isListening) {
    // Mendapatkan locale perangkat
    String deviceLocale = PlatformDispatcher.instance.locale.toString();

    setState(() {
      _isListening = true;
      isOverlayVisible = true;
      overlayText = "Listening...";
      _showResponseList = false;
      isWriteInputVisible = false;
    });

    try {
      bool available = await _speech.initialize();
      if (available) {
        await _speech.listen(
          onResult: (result) {
            setState(() {
              overlayText = result.recognizedWords;
              if (result.finalResult) {
                _isListening = false;
                _controller.text = overlayText;
                if (overlayText.isNotEmpty && overlayText != "Listening...") {
                  _showResponseList = true;
                } else {
                  isOverlayVisible = false;
                }
              }
            });
          },
          localeId: deviceLocale, // Menggunakan locale perangkat
        );
      } else {
        setState(() {
          _isListening = false;
          isOverlayVisible = false;
          overlayText = "Speech recognition not available";
        });
      }
    } catch (e) {
      setState(() {
        _isListening = false;
        isOverlayVisible = false;
        overlayText = "Error: $e";
      });
    }
  } else {
    try {
      await _speech.stop();
      setState(() {
        _isListening = false;
        if (overlayText == "Listening...") {
          isOverlayVisible = false;
        } else {
          _showResponseList = true;
        }
      });
    } catch (e) {
      setState(() {
        _isListening = false;
        isOverlayVisible = false;
        overlayText = "Error stopping: $e";
      });
    }
  }
}
Future<String> _getSelectedLanguage() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('selected_language') ?? 'English';
}
  Future<void> fetchAIResponse(String userInput) async {
    setState(() {
      isLoading = true;
      suggestions.clear();
      responses.clear();
      _lastInput = userInput;
    });

    final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) {
      throw const FormatException('not found in .env');
    }
    final apiUrl =
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$apiKey';

    final headers = {'Content-Type': 'application/json'};
      final String selectedLanguage = await _getSelectedLanguage();
  print('Selected Language: $selectedLanguage'); // Debug

    final personalizationText = _aiPersonalization.isNotEmpty
        ? "Use tone and style according to user preference: $_aiPersonalization"
        : "Use a friendly and simple tone";
    final userText = _username.isNotEmpty
        ? "for user named $_username"
        : "for a general user";

final prompt = '''
$personalizationText $userText. Create a communication list in JSON format to assist speech-impaired individuals in the situation: '$userInput'. The JSON should include:
1. "questions" → a list of questions for the speech-impaired user to ask their interlocutor. It must include common and basic questions such as greetings, requests for help, information requests, permission requests, and context-specific questions.
2. "responses" → a list of responses for the speech-impaired user to use when replying to their interlocutor.

Provide at least 10 questions and 10 responses relevant to the context. JSON format:
{
  "questions": ["Question 1", "Question 2", ...],
  "responses": ["My response 1", "My response 2", ...]
}

Return only the JSON, without additional explanations. 'responses' are the speech-impaired user's responses, not the interlocutor's replies. All questions and responses must be in $selectedLanguage.
''';

    final body = jsonEncode({
      "contents": [
        {
          "parts": [
            {"text": prompt.replaceAll('\$userInput', userInput)}
          ]
        }
      ]
    });

    try {
      final response = await http.post(Uri.parse(apiUrl),
          headers: headers, body: body);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final textResponse =
            data["candidates"]?[0]["content"]?["parts"]?[0]["text"]?.trim();

        if (textResponse != null && textResponse.isNotEmpty) {
          try {
            final cleanJson =
                textResponse.replaceAll(RegExp(r'```json|```'), '').trim();
            final parsedJson = jsonDecode(cleanJson);

            List<String> questions =
                List<String>.from(parsedJson["questions"] ?? []);
            List<String> fetchedResponses =
                List<String>.from(parsedJson["responses"] ?? []);

            setState(() {
              suggestions = [...questions, ...fetchedResponses];
              responses = fetchedResponses;
            });
          } catch (e) {
            print("JSON parsing error: $e");
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Failed to process AI response'),
                backgroundColor: const Color(0xFFFF6B6B),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                margin: const EdgeInsets.all(16),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        } else {
          print("Error: Empty or invalid response text.");
        }
      } else {
        print("Error: ${response.statusCode}");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${response.statusCode}'),
            backgroundColor: const Color(0xFFFF6B6B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print("Request failed: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Failed to connect to server'),
          backgroundColor: const Color(0xFFFF6B6B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void showOverlay(String text) {
    setState(() {
      isOverlayVisible = true;
      overlayText = text;
      _showResponseList = false;
      isWriteInputVisible = false;
    });
    flutterTts.speak(text);
  }

  void _regenerateResponse() {
    if (_lastInput != null && _lastInput!.isNotEmpty) {
      fetchAIResponse(_lastInput!);
    }
  }

  void _toggleWriteInput() {
    setState(() {
      isWriteInputVisible = !isWriteInputVisible;
      _showResponseList = false;
      if (isWriteInputVisible) {
        _writeController.clear();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _writeFocus.requestFocus();
        });
      }
    });
  }

  void _submitWrittenText() {
    if (_writeController.text.isNotEmpty) {
      showOverlay(_writeController.text);
      _writeController.clear();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _writeController.dispose();
    _speech.stop();
    flutterTts.stop();
    _inputFocus.dispose();
    _micFocus.dispose();
    _writeFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F7FF),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFF5B61D9).withOpacity(0.2),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF5B61D9).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.info_outline_rounded,
                      color: Color(0xFF5B61D9),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Enter Your Situation",
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF333333),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _username.isNotEmpty
                              ? "AI will generate communication options for $_username. Long press to save to custom."
                              : "AI will generate relevant communication options. Long press to save to custom.",
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: const Color(0xFF666666),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: isLoading
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const CircularProgressIndicator(
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Color(0xFF5B61D9)),
                          ),
                          const SizedBox(height: 16),
                          Semantics(
                            label: 'Generating communication options',
                            child: Text(
                              "Generating communication options...",
                              style: GoogleFonts.inter(
                                color: const Color(0xFF666666),
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      )
                    : suggestions.isEmpty
                        ? const EmptyStateWidget()
                        : Column(
                            children: [
                              if (suggestions.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16.0, vertical: 8.0),
                                  child: ElevatedButton.icon(
                                    onPressed: _regenerateResponse,
                                    icon: const Icon(Icons.refresh_rounded,
                                        color: Colors.white),
                                    label: Text(
                                      'Regenerate',
                                      style: GoogleFonts.inter(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF5B61D9),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 20, vertical: 12),
                                      elevation: 8,
                                      shadowColor:
                                          const Color(0xFF5B61D9).withOpacity(0.3),
                                    ),
                                  ),
                                ),
                              Expanded(
                                child: SuggestionGrid(
                                  suggestions,
                                  onPressed: (text) => showOverlay(text),
                                ),
                              ),
                            ],
                          ),
              ),
            ),
            BottomInputBar(
              controller: _controller,
              onSubmit: (value) {
                fetchAIResponse(value);
              },
            ),
          ],
        ),
        if (isOverlayVisible)
          Positioned.fill(
            child: Semantics(
              label: _isListening
                  ? 'Listening to voice input'
                  : isWriteInputVisible
                      ? 'Writing text'
                      : 'Displaying text: $overlayText',
              child: GestureDetector(
                onTap: () {
                  if (!_isListening && !isWriteInputVisible) {
                    setState(() {
                      isOverlayVisible = false;
                      _showResponseList = false;
                    });
                    flutterTts.stop();
                  }
                },
                child: Container(
                  height: MediaQuery.of(context).size.height,
                  color: Colors.black.withOpacity(0.8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Center(
                          child: isWriteInputVisible
                              ? Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 24),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.2),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextField(
                                        controller: _writeController,
                                        focusNode: _writeFocus,
                                        autofocus: true,
                                        decoration: InputDecoration(
                                          hintText: "Write your message...",
                                          hintStyle: GoogleFonts.inter(
                                            color: const Color(0xFF999999),
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFE0E0E0),
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            borderSide: const BorderSide(
                                              color: Color(0xFF5B61D9),
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                        style: GoogleFonts.inter(
                                          fontSize: 16,
                                          color: const Color(0xFF333333),
                                        ),
                                        maxLines: 3,
                                        textInputAction: TextInputAction.done,
                                        onSubmitted: (value) {
                                          _submitWrittenText();
                                        },
                                      ),
                                      const SizedBox(height: 16),
                                      ElevatedButton.icon(
                                        onPressed: _submitWrittenText,
                                        icon: const Icon(Icons.volume_up_rounded,
                                            color: Colors.white),
                                        label: Text(
                                          'Speak',
                                          style: GoogleFonts.inter(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF5B61D9),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 20, vertical: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Text(
                                  overlayText,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.inter(
                                    fontSize: 40,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                      if (_showResponseList && responses.isNotEmpty)
                        Container(
                          height: 100,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: responses.length,
                            itemBuilder: (context, index) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                child: ElevatedButton(
                                  onPressed: () {
                                    setState(() {
                                      overlayText = responses[index];
                                      isOverlayVisible = true;
                                      _showResponseList = false;
                                    });
                                    flutterTts.speak(responses[index]);
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF5B61D9),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 12),
                                  ),
                                  child: Text(
                                    responses[index],
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 40.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            FloatingActionButton.extended(
                              onPressed: _startListening,
                              backgroundColor: _isListening
                                  ? const Color(0xFFFF6B6B)
                                  : const Color(0xFF5B61D9),
                              elevation: 8,
                              icon: Icon(
                                _isListening ? Icons.mic : Icons.mic_none,
                                size: 24,
                                color: Colors.white,
                              ),
                              label: Text(
                                _isListening ? 'Stop' : 'Listen',
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            FloatingActionButton.extended(
                              onPressed: _toggleWriteInput,
                              backgroundColor: isWriteInputVisible
                                  ? const Color(0xFFFF6B6B)
                                  : const Color(0xFF5B61D9),
                              elevation: 8,
                              icon: const Icon(
                                Icons.edit_rounded,
                                size: 24,
                                color: Colors.white,
                              ),
                              label: Text(
                                isWriteInputVisible ? 'Close' : 'Write',
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class EmptyStateWidget extends StatelessWidget {
  const EmptyStateWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          height: 160,
          width: 160,
          decoration: BoxDecoration(
            color: const Color(0xFFF5F7FF),
            borderRadius: BorderRadius.circular(80),
          ),
          child: const Icon(
            Icons.chat_bubble_outline_rounded,
            size: 80,
            color: Color(0xFF5B61D9),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          "Quick Communication",
          style: GoogleFonts.inter(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF333333),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0),
          child: Text(
            "Enter your situation to get context-relevant communication options",
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 16,
              color: const Color(0xFF666666),
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

class SuggestionGrid extends StatefulWidget {
  final List<String> suggestions;
  final Function(String) onPressed;

  const SuggestionGrid(this.suggestions, {super.key, required this.onPressed});

  @override
  _SuggestionGridState createState() => _SuggestionGridState();
}

class _SuggestionGridState extends State<SuggestionGrid> {
    final InterstitialAdManager _adManager = InterstitialAdManager();
  @override
  void initState() {
    super.initState();

        _adManager.loadAd();
  }

  Future<void> _saveToLibrary(String text) async {
    if (text.trim().isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    List<String> library = prefs.getStringList('library') ?? [];
    if (!library.contains(text)) {
      library.add(text);
      await prefs.setStringList('library', library);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white),
              const SizedBox(width: 12),
              Text(
                'Saved to library: $text',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF5B61D9),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Item already in library',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: Colors.white,
            ),
          ),
          backgroundColor: const Color(0xFFFF6B6B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _saveAllToLibrary() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> library = prefs.getStringList('library') ?? [];
    int addedCount = 0;

    for (var item in widget.suggestions) {
      if (item.trim().isNotEmpty && !library.contains(item)) {
        library.add(item);
        addedCount++;
      }
    }

    await prefs.setStringList('library', library);
                    _adManager.showAd();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$addedCount items saved to library',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF5B61D9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (widget.suggestions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: GestureDetector(
              onTap: _saveAllToLibrary,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF5B61D9).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.library_add_rounded,
                      color: Color(0xFF5B61D9),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Save All to Library',
                      style: GoogleFonts.inter(
                        color: const Color(0xFF5B61D9),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 2.2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: widget.suggestions.length,
              itemBuilder: (context, index) {
                return GestureDetector(
                  onTap: () => widget.onPressed(widget.suggestions[index]),
                  onLongPress: () => _saveToLibrary(widget.suggestions[index]),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFE0E0E0),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        widget.suggestions[index],
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: const Color(0xFF333333),
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class BottomInputBar extends StatelessWidget {
  final TextEditingController controller;
  final Function(String) onSubmit;

  const BottomInputBar({
    required this.controller,
    required this.onSubmit,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Color(0xFFF5F7FF),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Color(0xFFE0E0E0),
                  width: 1,
                ),
              ),
              child: TextField(
                controller: controller,
                decoration: InputDecoration(
                  hintText: "Enter communication situation...",
                  hintStyle: TextStyle(
                    color: Color(0xFF999999),
                  ),
                  border: InputBorder.none,
                ),
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF333333),
                ),
              ),
            ),
          ),
          SizedBox(width: 12),
          GestureDetector(
            onTap: () {
              if (controller.text.isNotEmpty) {
                onSubmit(controller.text);
                controller.clear();
              }
            },
            child: Container(
              height: 50,
              width: 50,
              decoration: BoxDecoration(
                color: Color(0xFF5B61D9),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Color(0xFF5B61D9).withOpacity(0.3),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  Icons.send_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CustomTab extends StatefulWidget {
  const CustomTab({super.key});

  @override
  _CustomTabState createState() => _CustomTabState();
}

class _CustomTabState extends State<CustomTab> {
  final TextEditingController _customController = TextEditingController();
  List<String> customButtons = [];
  bool isOverlayVisible = false;
  String overlayText = "";
  bool isRealtime = false;
  bool _isListening = false;
  final stt.SpeechToText _speech = stt.SpeechToText();
  static final FlutterTts _flutterTts = FlutterTts();
      final InterstitialAdManager _adManager = InterstitialAdManager();

  @override
  void initState() {
    super.initState();
    _loadCustomButtons();
    loadAndApplySettings();
    _initSpeech();
          _adManager.loadAd();
  }

  void _initSpeech() async {
    bool available = await _speech.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          setState(() {
            _isListening = false;
          });
        }
      },
      onError: (error) => print('Speech recognition error: $error'),
    );
    if (!available) {
      print('Speech recognition not available');
    }
  }

  void _startListening() async {
    if (!_isListening) {
      setState(() {
        _isListening = true;
        isOverlayVisible = true;
        overlayText = "Listening...";
      });

      await _speech.listen(
        onResult: (result) {
          setState(() {
            overlayText = result.recognizedWords;
            if (result.finalResult) {
              _isListening = false;
              if (overlayText.isEmpty) {
                isOverlayVisible = false;
              }
            }
          });
        },
        localeId: 'id_ID',
      );
    } else {
      _speech.stop();
      setState(() {
        _isListening = false;
        if (overlayText == "Listening...") {
          isOverlayVisible = false;
        }
      });
    }
  }

  static Future<void> loadAndApplySettings() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    double speechRate = prefs.getDouble('speechRate') ?? 0.5;
    double pitch = prefs.getDouble('pitch') ?? 1.0;
    String? voiceName = prefs.getString('voiceName');
    String? voiceLocale = prefs.getString('voiceLocale');

    await _flutterTts.setSpeechRate(speechRate);
    await _flutterTts.setPitch(pitch);

    if (voiceName != null && voiceLocale != null) {
      await _flutterTts.setVoice({
        'name': voiceName,
        'locale': voiceLocale,
      });
    } else {
      await _flutterTts.setLanguage('id-ID');
    }
  }

  Future<void> _loadCustomButtons() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? savedButtons = prefs.getStringList('customButtons');
    if (savedButtons != null) {
      setState(() {
        customButtons = savedButtons;
      });
    }
  }

  Future<void> _saveCustomButtons() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('customButtons', customButtons);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: const [
            Icon(Icons.check_circle_rounded, color: Colors.white),
            SizedBox(width: 12),
            Text('Successfully saved'),
          ],
        ),
        backgroundColor: const Color(0xFF5B61D9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveToLibrary(String item) async {
    if (item.trim().isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    List<String> library = prefs.getStringList('library') ?? [];
    if (!library.contains(item)) {
      library.add(item);
      await prefs.setStringList('library', library);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved to library: $item'),
          backgroundColor: const Color(0xFF5B61D9),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Item already in library'),
          backgroundColor: const Color(0xFFFF6B6B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _saveAllToLibrary() async {
           _adManager.showAd();
    final prefs = await SharedPreferences.getInstance();
    List<String> library = prefs.getStringList('library') ?? [];
    int addedCount = 0;

    for (var item in customButtons) {
      if (item.trim().isNotEmpty && !library.contains(item)) {
        library.add(item);
        addedCount++;
      }
    }

    await prefs.setStringList('library', library);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$addedCount items saved to library'),
        backgroundColor: const Color(0xFF5B61D9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _deleteCustomButtons() async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Delete All',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          content: const Text(
            'Are you sure you want to delete all custom buttons?',
            style: TextStyle(
              color: Color(0xFF666666),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: Color(0xFF666666),
                ),
              ),
            ),
            TextButton(
              onPressed: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.remove('customButtons');
                setState(() {
                  customButtons = [];
                });
                Navigator.of(context).pop();

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: const [
                        Icon(Icons.delete_outline_rounded, color: Colors.white),
                        SizedBox(width: 12),
                        Text('All buttons successfully deleted'),
                      ],
                    ),
                    backgroundColor: const Color(0xFFFF6B6B),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    margin: const EdgeInsets.all(16),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              child: const Text(
                'Delete',
                style: TextStyle(
                  color: Color(0xFFFF6B6B),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _deleteSingleButton(int index) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Delete Button',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          content: Text(
            'Are you sure you want to delete "${customButtons[index]}"?',
            style: const TextStyle(
              color: Color(0xFF666666),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: Color(0xFF666666),
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  customButtons.removeAt(index);
                });
                _saveCustomButtons();
                Navigator.of(context).pop();
              },
              child: const Text(
                'Delete',
                style: TextStyle(
                  color: Color(0xFFFF6B6B),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void addCustomButton(String text) {
    if (text.trim().isNotEmpty) {
      setState(() {
        customButtons.add(text.trim());
        _customController.clear();
      });
      _saveCustomButtons();
    }
  }

  void showOverlay(String text) {
    setState(() {
      isOverlayVisible = true;
      overlayText = text;
    });
    _flutterTts.speak(text);
  }

  void onSubmit(String value) {
    if (isRealtime) {
      showOverlay(value);
    } else {
      addCustomButton(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        centerTitle: false,
        title: const Text(
          'Custom Buttons',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_rounded,
            color: Color(0xFF333333),
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFF5B61D9).withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF5B61D9).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.info_outline_rounded,
                        color: Color(0xFF5B61D9),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            "Custom Buttons",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF333333),
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "Create and manage buttons with custom text for communication",
                            style: TextStyle(
                              fontSize: 14,
                              color: Color(0xFF666666),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isRealtime ? Icons.flash_on_rounded : Icons.edit_rounded,
                          color: isRealtime ? const Color(0xFFFF6B6B) : const Color(0xFF5B61D9),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Real-time Mode',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF333333),
                          ),
                        ),
                      ],
                    ),
                    Switch(
                      value: isRealtime,
                      activeColor: const Color(0xFFFF6B6B),
                      activeTrackColor: const Color(0xFFFF6B6B).withOpacity(0.3),
                      inactiveThumbColor: const Color(0xFF5B61D9),
                      inactiveTrackColor: const Color(0xFF5B61D9).withOpacity(0.3),
                      onChanged: (value) {
                        setState(() {
                          isRealtime = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                alignment: Alignment.centerLeft,
                child: Text(
                  isRealtime
                      ? 'Text will be spoken immediately without saving'
                      : 'Text will be saved as a button for later use',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF666666),
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: customButtons.isEmpty
                    ? const Center(child: Text('No custom buttons yet'))
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: GridView.builder(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 2.5,
                          ),
                          itemCount: customButtons.length,
                          itemBuilder: (context, index) {
                            return Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFE0E0E0),
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.03),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: InkWell(
                                      onTap: () => showOverlay(customButtons[index]),
                                      onLongPress: () => _saveToLibrary(customButtons[index]),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF5B61D9).withOpacity(0.8),
                                          borderRadius: const BorderRadius.only(
                                            topLeft: Radius.circular(16),
                                            bottomLeft: Radius.circular(16),
                                          ),
                                        ),
                                        child: Text(
                                          customButtons[index],
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 1,
                                    child: InkWell(
                                      onTap: () => _deleteSingleButton(index),
                                      borderRadius: const BorderRadius.only(
                                        topRight: Radius.circular(16),
                                        bottomRight: Radius.circular(16),
                                      ),
                                      child: Container(
                                        decoration: const BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.only(
                                            topRight: Radius.circular(16),
                                            bottomRight: Radius.circular(16),
                                          ),
                                        ),
                                        child: const Center(
                                          child: Icon(
                                            Icons.delete_outline_rounded,
                                            color: Color(0xFFFF6B6B),
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F7FF),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFE0E0E0),
                                width: 1,
                              ),
                            ),
                            child: TextField(
                              controller: _customController,
                              decoration: InputDecoration(
                                hintText: isRealtime
                                    ? "Enter text to speak..."
                                    : "Enter text for new button...",
                                hintStyle: const TextStyle(
                                  color: Color(0xFF999999),
                                ),
                                border: InputBorder.none,
                              ),
                              style: const TextStyle(
                                fontSize: 16,
                                color: Color(0xFF333333),
                              ),
                              onSubmitted: onSubmit,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: () {
                            if (_customController.text.isNotEmpty) {
                              onSubmit(_customController.text);
                            }
                          },
                          child: Container(
                            height: 50,
                            width: 50,
                            decoration: BoxDecoration(
                              color: isRealtime ? const Color(0xFFFF6B6B) : const Color(0xFF5B61D9),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: (isRealtime ? const Color(0xFFFF6B6B) : const Color(0xFF5B61D9)).withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Icon(
                                isRealtime ? Icons.volume_up_rounded : Icons.add_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (!isRealtime && customButtons.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: _saveCustomButtons,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF5B61D9).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: const [
                                      Icon(
                                        Icons.save_rounded,
                                        color: Color(0xFF5B61D9),
                                        size: 18,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Save',
                                        style: TextStyle(
                                          color: Color(0xFF5B61D9),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: GestureDetector(
                                onTap: _saveAllToLibrary,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF5B61D9).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: const [
                                      Icon(
                                        Icons.library_add_rounded,
                                        color: Color(0xFF5B61D9),
                                        size: 18,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Save All to Lib',
                                        style: TextStyle(
                                          color: Color(0xFF5B61D9),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: GestureDetector(
                                onTap: _deleteCustomButtons,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF6B6B).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: const [
                                      Icon(
                                        Icons.delete_outline_rounded,
                                        color: Color(0xFFFF6B6B),
                                        size: 18,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Delete All',
                                        style: TextStyle(
                                          color: Color(0xFFFF6B6B),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (isOverlayVisible)
            Positioned.fill(
              child: GestureDetector(
                onTap: () {
                  if (!_isListening) {
                    setState(() {
                      isOverlayVisible = false;
                    });
                    _flutterTts.stop();
                  }
                },
                child: Container(
                  height: MediaQuery.of(context).size.height,
                  color: Colors.black.withOpacity(0.8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Center(
                          child: Text(
                            overlayText,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 55,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 40.0),
                        child: FloatingActionButton.extended(
                          onPressed: _startListening,
                          backgroundColor: _isListening ? const Color(0xFFFF6B6B) : const Color(0xFF5B61D9),
                          elevation: 8,
                          icon: Icon(
                            _isListening ? Icons.mic : Icons.mic_none,
                            size: 24,
                          ),
                          label: Text(
                            _isListening ? 'Stop' : 'Listen',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class EmptyCustomButtons extends StatelessWidget {
  const EmptyCustomButtons({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          height: 160,
          width: 160,
          decoration: BoxDecoration(
            color: Color(0xFFF5F7FF),
            borderRadius: BorderRadius.circular(80),
          ),
          child: Icon(
            Icons.touch_app_rounded,
            size: 80,
            color: Color(0xFF5B61D9),
          ),
        ),
        SizedBox(height: 24),
        Text(
          "No Custom Buttons Yet",
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
        SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0),
          child: Text(
            "Add custom buttons for faster and easier communication",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Color(0xFF666666),
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}