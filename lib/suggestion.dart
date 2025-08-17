import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:quicktalk/ads.dart';
import 'package:quicktalk/photo.dart';
import 'package:quicktalk/quicktalk.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:camera/camera.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sentence Builder App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const InputPage(),
    );
  }
}

class InputPage extends StatefulWidget {
  const InputPage({super.key});

  @override
  State<InputPage> createState() => _InputPageState();
}

class _InputPageState extends State<InputPage> {
  final TextEditingController _controller = TextEditingController();
  bool _isLoading = false;
  List<String> _words = [];


Future<String> _getSelectedLanguage() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('selected_language') ?? 'English';
}

Future<void> _fetchWords(String inputContext) async {
  setState(() {
    _isLoading = true;
  });

  try {
    final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) {
      throw const FormatException('GEMINI_API_KEY tidak ditemukan di .env');
    }
    final apiUrl =
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$apiKey';
    const headers = {'Content-Type': 'application/json'};

    final String selectedLanguage = await _getSelectedLanguage();
    print('Selected Language: $selectedLanguage'); // Debug
final prompt = """
Generate a list of very short words or phrases (1-2 words) in pure JSON format for the situation: "$inputContext". 
The JSON must include:
1. "words" -> a list of single words or short phrases (max 2 words) describing activities, feelings, objects, or observations relevant to the context, suitable for an AAC (Augmentative and Alternative Communication) system. Include verbs, adjectives, and nouns to support complex sentence formation.
Provide at least 20 unique words/phrases in $selectedLanguage.
JSON format:
{
  "words": ["Word 1", "Word 2", ...]
}
Return only pure JSON. DO NOT include markdown markers like ```json, ```, '''json, or any additional text. Ensure the output is valid JSON without extra characters.
""";
    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {'text': prompt}
          ]
        }
      ]
    });

    final response = await http.post(
      Uri.parse(apiUrl),
      headers: headers,
      body: body,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final textResponse = data['candidates']?[0]['content']?['parts']?[0]['text']?.trim();

      if (textResponse != null && textResponse.isNotEmpty) {
        try {
          final cleanResponse = textResponse
              .replaceAll(RegExp(r'```json|```|\''\'json|\'\'\'|\n|\r|\t|json'), '')
              .trim();
          print('Raw Response: $textResponse');
          print('Cleaned Response: $cleanResponse');

          if (cleanResponse.startsWith('{')) {
            final parsedJson = jsonDecode(cleanResponse) as Map<String, dynamic>;
            final words = List<String>.from(parsedJson['words'] ?? []);

            setState(() {
              _words = words;
              _isLoading = false;
            });

            if (words.isNotEmpty && mounted) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => MainPage(
                    words: _words,
                    initialContext: inputContext,
                  ),
                ),
              );
            } else {
              setState(() {
                _isLoading = false;
              });
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Tidak ada kata ditemukan'),
                    backgroundColor: const Color(0xFFFF6B6B),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    margin: const EdgeInsets.all(16),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            }
          } else {
            throw const FormatException('Respons bukan JSON yang valid');
          }
        } catch (e) {
          print('JSON Parse Error: $e');
          setState(() {
            _isLoading = false;
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Gagal memproses JSON: $e'),
                backgroundColor: const Color(0xFFFF6B6B),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                margin: const EdgeInsets.all(16),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        }
      } else {
        setState(() {
          _isLoading = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Respons API kosong atau tidak valid'),
              backgroundColor: const Color(0xFFFF6B6B),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              margin: const EdgeInsets.all(16),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    } else {
      print('API Error: ${response.statusCode}');
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengambil kata: ${response.statusCode}'),
            backgroundColor: const Color(0xFFFF6B6B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  } catch (e) {
    print('Request Error: $e');
    setState(() {
      _isLoading = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kesalahan: $e'),
          backgroundColor: const Color(0xFFFF6B6B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  } finally {
    setState(() {
      _isLoading = false;
    });
  }
}
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Enter Context',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF5B61D9)),
            onPressed: () {
              _controller.clear();
              setState(() {
                _words.clear();
              });
            },
            tooltip: 'Clear Input',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE0E0E0), width: 1),
              ),
              child: TextField(
                controller: _controller,
                decoration: const InputDecoration(
                  hintText: 'Describe the context',
                  hintStyle: TextStyle(color: Color(0xFF999999)),
                  border: InputBorder.none,
                  prefixIcon: Icon(Icons.edit, color: Color(0xFF5B61D9)),
                ),
                style: const TextStyle(fontSize: 16, color: Color(0xFF333333)),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Example: I am at a noodle stall',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF666666),
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : () {
                        if (_controller.text.trim().isNotEmpty) {
                          _fetchWords(_controller.text);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Please enter a context description!'),
                              backgroundColor: const Color(0xFFFF6B6B),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              margin: const EdgeInsets.all(16),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5B61D9),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'Fetch Words',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class MainPage extends StatefulWidget {
  final List<String> words;
  final String initialContext;

  const MainPage({
    super.key,
    required this.words,
    required this.initialContext,
  });

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _selectedIndex = 0;
  late List<Widget> _pages;
  List<CameraDescription> _cameras = [];

  @override
  void initState() {
    super.initState();
    // Inisialisasi kamera di MainPage

    // Inisialisasi halaman dengan placeholder, akan diperbarui setelah kamera siap
    _pages = [
      SentenceBuilderPage(
        words: widget.words,
        initialContext: widget.initialContext,
      ),
      const CustomTab(),
      const CameraScreen(),
      const LibraryPage(),
    ];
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
            icon: Icon(Icons.build),
            label: 'Rangkai',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.edit),
            label: 'Custom',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.camera_alt),
            label: 'Camera',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.library_books),
            label: 'Library',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: const Color(0xFF5B61D9),
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: _onItemTapped,
      ),
    );
  }
}

class SentenceBuilderPage extends StatefulWidget {
  final List<String> words;
  final String initialContext;

  const SentenceBuilderPage({
    super.key,
    required this.words,
    required this.initialContext,
  });

  @override
  State<SentenceBuilderPage> createState() => _SentenceBuilderPageState();
}

class _SentenceBuilderPageState extends State<SentenceBuilderPage> with TickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  List<String> _nextSuggestions = [];
  bool _isLoadingSuggestions = false;
  late TabController _tabController;
  bool _showAISuggestionTab = false;
  final FlutterTts _tts = FlutterTts();
  late stt.SpeechToText _speech;
  bool _isRealtimeTtsEnabled = false;
  bool _isListening = false;
  bool _isSpeaking = false;
  bool _isOverlayVisible = false;
  String _overlayText = '';
  bool _isSttInitialized = false;
    final InterstitialAdManager _adManager = InterstitialAdManager();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 1, vsync: this);
    _speech = stt.SpeechToText();
    _initTts();
    _initStt();
    _controller.addListener(_onTextChanged);
            _adManager.loadAd();
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage("id-ID").catchError((e) async {
        print('Gagal mengatur id-ID, beralih ke en-US: $e');
        await _tts.setLanguage("en-US");
      });
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _tts.setStartHandler(() {
        setState(() {
          _isSpeaking = true;
          if (_isListening) {
            _isListening = false;
            _speech.stop();
          }
        });
      });
      _tts.setCompletionHandler(() {
        setState(() {
          _isSpeaking = false;
          _isOverlayVisible = false;
          _overlayText = '';
        });
      });
      _tts.setErrorHandler((msg) {
        setState(() {
          _isSpeaking = false;
          _isOverlayVisible = false;
          _overlayText = '';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Kesalahan TTS: $msg'),
            backgroundColor: const Color(0xFFFF6B6B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
          ),
        );
      });
    } catch (e) {
      print('Kesalahan Inisialisasi TTS: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to initialize TTS: $e'),
          backgroundColor: const Color(0xFFFF6B6B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _initStt() async {
    _isSttInitialized = await _speech.initialize(
      onStatus: (status) {
        print('Status STT: $status');
        if (status == 'done' || status == 'notListening') {
          setState(() {
            _isListening = false;
            if (_overlayText == 'Listening...' || _overlayText.isEmpty) {
              _isOverlayVisible = false;
            }
          });
        }
      },
      onError: (error) {
        print('Kesalahan STT: $error');
        setState(() {
          _isListening = false;
          _isOverlayVisible = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('STT Error: ${error.errorMsg}'),
            backgroundColor: const Color(0xFFFF6B6B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
          ),
        );
      },
    );
    if (!_isSttInitialized) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('STT is not available on this device'),
          backgroundColor: const Color(0xFFFF6B6B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _onTextChanged() {
    if (_isRealtimeTtsEnabled && !_isListening && _controller.text.trim().isNotEmpty) {
      _tts.speak(_controller.text);
      setState(() {
        _isOverlayVisible = true;
        _overlayText = _controller.text;
      });
    } else if (!_isRealtimeTtsEnabled && _isOverlayVisible && !_isListening) {
      setState(() {
        _isOverlayVisible = false;
        _overlayText = '';
      });
    }
  }

  Future<void> _speakWithOverlay(String text) async {
    if (text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Enter text to read!'),
          backgroundColor: const Color(0xFFFF6B6B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() {
      _isSpeaking = true;
      _isOverlayVisible = true;
      _overlayText = text;
    });
    await _tts.speak(text);
  }

  Future<void> _listen() async {
    String deviceLocale = PlatformDispatcher.instance.locale.toString();
    if (_isListening) {
      await _speech.stop();
      setState(() {
        _isListening = false;
        if (_overlayText == 'Listening...') {
          _isOverlayVisible = false;
        }
      });
      return;
    }

    // Perbarui UI secara optimistis
    setState(() {
      _isListening = true;
      _isOverlayVisible = true;
      _overlayText = 'Listening...';
    });

    // Hentikan TTS jika sedang berjalan
    await _tts.stop();

    // Periksa apakah STT telah diinisialisasi
    if (!_isSttInitialized) {
      _isSttInitialized = await _speech.initialize(
        onStatus: (status) {
          print('Status STT: $status');
          if (status == 'done' || status == 'notListening') {
            setState(() {
              _isListening = false;
              if (_overlayText == 'Listening...' || _overlayText.isEmpty) {
                _isOverlayVisible = false;
              }
            });
          }
        },
        onError: (error) {
          print('Kesalahan STT: $error');
          setState(() {
            _isListening = false;
            _isOverlayVisible = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('STT Error: ${error.errorMsg}'),
              backgroundColor: const Color(0xFFFF6B6B),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              margin: const EdgeInsets.all(16),
              duration: const Duration(seconds: 2),
            ),
          );
        },
      );
      if (!_isSttInitialized) {
        setState(() {
          _isListening = false;
          _isOverlayVisible = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('STT is not available on this device'),
            backgroundColor: const Color(0xFFFF6B6B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
          ),
        );
        return;
      }
    }

    // Mulai mendengarkan
    try {
      print('Memulai mendengar pada: ${DateTime.now()}');
      await _speech.listen(
        onResult: (result) {
          setState(() {
            _overlayText = result.recognizedWords.isEmpty
                ? 'Listening...'
                : result.recognizedWords;
            if (result.finalResult) {
              _isListening = false;
              if (_overlayText.isEmpty) {
                _isOverlayVisible = false;
              } else {
                Future.delayed(const Duration(seconds: 2), () {
                  if (mounted) {
                    setState(() {
                      _isOverlayVisible = false;
                    });
                  }
                });
              }
            }
          });
        },
        localeId: deviceLocale,
      );
      print('Mendengar dimulai pada: ${DateTime.now()}');
    } catch (e) {
      setState(() {
        _isListening = false;
        _isOverlayVisible = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to start STT: $e'),
          backgroundColor: const Color(0xFFFF6B6B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
Future<String> _getSelectedLanguage() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('selected_language') ?? 'English';
}

Future<void> _fetchNextSuggestions(String currentInput) async {
  setState(() {
    _isLoadingSuggestions = true;
  });

  try {
    final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) {
      throw const FormatException('GEMINI_API_KEY tidak ditemukan di .env');
    }
    final apiUrl =
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$apiKey';
    const headers = {'Content-Type': 'application/json'};

    final String selectedLanguage = await _getSelectedLanguage();
    print('Selected Language: $selectedLanguage'); // Debug
final prompt = """
Initial context: "${widget.initialContext}"
Current sentence: "$currentInput"

Based on the initial context and the current sentence, generate a list of moderately long sentence continuations (5–10 words) in pure JSON format. These continuations should logically and contextually extend the sentence, without repeating or including the current sentence text ("$currentInput").

The sentences must:
1. Be relevant to the initial context ("${widget.initialContext}"), such as matching the activity, emotion, or observation.
2. Be grammatically compatible to combine with the current sentence into a complex sentence.
3. Be suitable for an AAC (Augmentative and Alternative Communication) system.

Provide at least 10 unique sentence continuations in $selectedLanguage.
JSON format:
{
  "sentences": ["Sentence 1", "Sentence 2", ...]
}
Return only pure JSON. DO NOT include markdown markers such as ```json, ```, '''json, or any additional text. Ensure the output is valid JSON with no extra characters.
""";


    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {'text': prompt}
          ]
        }
      ]
    });

    final response = await http.post(
      Uri.parse(apiUrl),
      headers: headers,
      body: body,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final textResponse = data['candidates']?[0]['content']?['parts']?[0]['text']?.trim();

      if (textResponse != null && textResponse.isNotEmpty) {
        try {
          final cleanResponse = textResponse
              .replaceAll(RegExp(r'```json|```|\''\'json|\'\'\'|\n|\r|\t|json'), '')
              .trim();
          print('Raw Response: $textResponse');
          print('Cleaned Response: $cleanResponse');

          if (cleanResponse.startsWith('{')) {
            final parsedJson = jsonDecode(cleanResponse) as Map<String, dynamic>;
            final sentences = List<String>.from(parsedJson['sentences'] ?? []);

            setState(() {
              _nextSuggestions = sentences;
              _isLoadingSuggestions = false;
              if (!_showAISuggestionTab) {
                _showAISuggestionTab = true;
                _tabController.dispose();
                _tabController = TabController(length: 2, vsync: this);
                _tabController.animateTo(0);
              }
            });
          } else {
            throw const FormatException('Respons bukan JSON yang valid');
          }
        } catch (e) {
          print('Kesalahan Parsing JSON Saran Berikutnya: $e');
          setState(() {
            _isLoadingSuggestions = false;
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Gagal memproses saran berikutnya: $e'),
                backgroundColor: const Color(0xFFFF6B6B),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                margin: const EdgeInsets.all(16),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        }
      } else {
        setState(() {
          _isLoadingSuggestions = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Respons API kosong atau tidak valid'),
              backgroundColor: const Color(0xFFFF6B6B),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              margin: const EdgeInsets.all(16),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    } else {
      print('Kesalahan API Saran Berikutnya: ${response.statusCode}');
      setState(() {
        _isLoadingSuggestions = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memuat saran berikutnya: ${response.statusCode}'),
            backgroundColor: const Color(0xFFFF6B6B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  } catch (e) {
    print('Kesalahan Permintaan Saran Berikutnya: $e');
    setState(() {
      _isLoadingSuggestions = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kesalahan: $e'),
          backgroundColor: const Color(0xFFFF6B6B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  } finally {
    setState(() {
      _isLoadingSuggestions = false;
    });
  }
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _saveAllToLibrary(List<String> items) async {
                   _adManager.showAd();
    final prefs = await SharedPreferences.getInstance();
    List<String> library = prefs.getStringList('library') ?? [];
    int addedCount = 0;

    for (var item in items) {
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _addWordToInput(String text) {
    final currentText = _controller.text;
    final newText = currentText.isEmpty ? text : '$currentText $text';
    _controller.text = newText;
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: _controller.text.length),
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _tabController.dispose();
    _tts.stop();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Sentence Builder',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF5B61D9)),
            onPressed: () {
              _controller.clear();
              setState(() {
                _nextSuggestions.clear();
                _showAISuggestionTab = false;
                _tabController.dispose();
                _tabController = TabController(length: 1, vsync: this);
              });
            },
            tooltip: 'Reset',
          ),
        ],
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE0E0E0), width: 1),
                        ),
                        child: TextField(
                          controller: _controller,
                          decoration: const InputDecoration(
                            hintText: 'Type or select word/sentence...',
                            hintStyle: TextStyle(color: Color(0xFF999999)),
                            border: InputBorder.none,
                            prefixIcon: Icon(Icons.edit, color: Color(0xFF5B61D9)),
                          ),
                          style: const TextStyle(fontSize: 16, color: Color(0xFF333333)),
                          minLines: 2,
                          maxLines: 4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        if (_controller.text.trim().isNotEmpty) {
                          _saveToLibrary(_controller.text);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Enter text to save!'),
                              backgroundColor: const Color(0xFFFF6B6B),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              margin: const EdgeInsets.all(16),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF5B61D9),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      child: const Text(
                        'Save',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isLoadingSuggestions
                            ? null
                            : () {
                                final input = _controller.text.trim();
                                if (input.isNotEmpty) {
                                  _fetchNextSuggestions(input);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: const Text('Enter text for next suggestion!'),
                                      backgroundColor: const Color(0xFFFF6B6B),
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      margin: const EdgeInsets.all(16),
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5B61D9),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: _isLoadingSuggestions
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : const Text(
                                'Next Suggestion',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _speakWithOverlay(_controller.text),
                        icon: Icon(_isSpeaking ? Icons.volume_mute : Icons.volume_up, size: 20),
                        label: const Text('Speak'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isSpeaking ? const Color(0xFFFF6B6B) : const Color(0xFF5B61D9),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _listen,
                        icon: Icon(_isListening ? Icons.mic_off : Icons.mic, size: 20),
                        label: const Text('Listen'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isListening ? const Color(0xFFFF6B6B) : const Color(0xFF5B61D9),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    const Text(
                      'Realtime TTS:',
                      style: TextStyle(fontSize: 16, color: Color(0xFF333333)),
                    ),
                    const SizedBox(width: 8),
                    Switch(
                      value: _isRealtimeTtsEnabled,
                      activeColor: const Color(0xFFFF6B6B),
                      activeTrackColor: const Color(0xFFFF6B6B).withOpacity(0.3),
                      inactiveThumbColor: const Color(0xFF5B61D9),
                      inactiveTrackColor: const Color(0xFF5B61D9).withOpacity(0.3),
                      onChanged: (value) {
                        setState(() {
                          _isRealtimeTtsEnabled = value;
                          if (!value) {
                            _tts.stop();
                            _isSpeaking = false;
                            _isOverlayVisible = false;
                            _overlayText = '';
                          }
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TabBar(
                  controller: _tabController,
                  indicatorColor: const Color(0xFF5B61D9),
                  indicatorWeight: 4,
                  labelColor: const Color(0xFF5B61D9),
                  unselectedLabelColor: const Color(0xFF999999),
                  tabs: [
                    if (_showAISuggestionTab) const Tab(text: 'AI Suggestions'),
                    const Tab(text: 'Context'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      if (_showAISuggestionTab)
                        Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8.0),
                              child: ElevatedButton(
                                onPressed: () => _saveAllToLibrary(_nextSuggestions),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF5B61D9),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                                child: const Text(
                                  'Save All to Library',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                            Expanded(
                              child: _nextSuggestions.isEmpty
                                  ? const Center(
                                      child: Text(
                                        'No next suggestions yet',
                                        style: TextStyle(fontSize: 16, color: Color(0xFF666666)),
                                      ),
                                    )
                                  : ListView.builder(
                                      itemCount: _nextSuggestions.length,
                                      itemBuilder: (context, index) {
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 4.0),
                                          child: GestureDetector(
                                            onTap: () => _addWordToInput(_nextSuggestions[index]),
                                            onLongPress: () => _saveToLibrary(_nextSuggestions[index]),
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF5F7FF),
                                                borderRadius: BorderRadius.circular(8),
                                                border: Border.all(color: const Color(0xFFE0E0E0)),
                                              ),
                                              padding: const EdgeInsets.all(12),
                                              child: Text(
                                                _nextSuggestions[index],
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  color: Color(0xFF333333),
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                            ),
                          ],
                        ),
                      Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: ElevatedButton(
                              onPressed: () => _saveAllToLibrary(widget.words),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF5B61D9),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              child: const Text(
                                'Save All to Library',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                          Expanded(
                            child: widget.words.isEmpty
                                ? const Center(
                                    child: Text(
                                      'No context words',
                                      style: TextStyle(fontSize: 16, color: Color(0xFF666666)),
                                    ),
                                  )
                                : GridView.builder(
                                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      crossAxisSpacing: 8,
                                      mainAxisSpacing: 8,
                                      childAspectRatio: 2,
                                    ),
                                    itemCount: widget.words.length,
                                    itemBuilder: (context, index) {
                                      return GestureDetector(
                                        onTap: () => _addWordToInput(widget.words[index]),
                                        onLongPress: () => _saveToLibrary(widget.words[index]),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF5F7FF),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: const Color(0xFFE0E0E0)),
                                          ),
                                          padding: const EdgeInsets.all(8),
                                          child: Center(
                                            child: Text(
                                              widget.words[index],
                                              style: const TextStyle(
                                                fontSize: 14,
                                                color: Color(0xFF333333),
                                              ),
                                              textAlign: TextAlign.center,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_isOverlayVisible)
            Positioned.fill(
              child: GestureDetector(
                onTap: () {
                  if (!_isListening) {
                    setState(() {
                      _isOverlayVisible = false;
                      _overlayText = '';
                    });
                    _tts.stop();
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
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              _overlayText,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 55,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 40.0),
                        child: FloatingActionButton.extended(
                          onPressed: _listen,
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
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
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


class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  List<String> _savedWords = [];
  List<String> _filteredWords = [];
  final TextEditingController _searchController = TextEditingController();
  final ValueNotifier<List<String>> _filteredWordsNotifier = ValueNotifier([]);
  final FlutterTts _tts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  bool _isSpeaking = false;
  bool _isOverlayVisible = false;
  String _overlayText = '';
  Timer? _debounce;
  bool _isSttInitialized = false;

  @override
  void initState() {
    super.initState();
    _loadLibrary();
    loadAndApplySettings();
    _initStt();
    _searchController.addListener(_onSearchChanged);
    _filteredWordsNotifier.value = _savedWords;
  }

  Future<void> loadAndApplySettings() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      double speechRate = prefs.getDouble('speechRate') ?? 0.5;
      double pitch = prefs.getDouble('pitch') ?? 1.0;
      String? voiceName = prefs.getString('voiceName');
      String? voiceLocale = prefs.getString('voiceLocale');

      await _tts.setSpeechRate(speechRate);
      await _tts.setPitch(pitch);
      await _tts.setVolume(1.0);

      if (voiceName != null && voiceLocale != null) {
        await _tts.setVoice({
          'name': voiceName,
          'locale': voiceLocale,
        });
      } else {
        await _tts.setLanguage('en-US');
      }

      _tts.setStartHandler(() {
        setState(() {
          _isSpeaking = true;
          if (_isListening) {
            _isListening = false;
            _speech.stop();
          }
        });
      });
      _tts.setCompletionHandler(() {
        setState(() {
          _isSpeaking = false;
        });
      });
      _tts.setErrorHandler((msg) {
        setState(() {
          _isSpeaking = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('TTS Error: $msg'),
            backgroundColor: const Color(0xFFFF6B6B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
          ),
        );
      });
    } catch (e) {
      print('Error loading TTS settings: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load TTS settings: $e'),
            backgroundColor: const Color(0xFFFF6B6B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _initStt() async {
    _isSttInitialized = await _speech.initialize(
      onStatus: (status) {
        print('STT Status: $status');
        if (status == 'done' || status == 'notListening') {
          setState(() {
            _isListening = false;
          });
        }
      },
      onError: (error) {
        print('STT Error: $error');
        setState(() {
          _isListening = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('STT Error: ${error.errorMsg}'),
            backgroundColor: const Color(0xFFFF6B6B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
          ),
        );
      },
    );
    if (!_isSttInitialized) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('STT is not available on this device'),
          backgroundColor: const Color(0xFFFF6B6B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _loadLibrary() async {
    final prefs = await SharedPreferences.getInstance();
    final library = prefs.getStringList('library') ?? [];
    setState(() {
      _savedWords = library;
      _filteredWords = library;
      _filteredWordsNotifier.value = library;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Library updated: ${library.length} items loaded'),
        backgroundColor: const Color(0xFF5B61D9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveToLibrary(String text) async {
    if (text.trim().isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    List<String> library = prefs.getStringList('library') ?? [];
    if (!library.contains(text.trim())) {
      library.add(text.trim());
      await prefs.setStringList('library', library);
      setState(() {
        _savedWords = library;
        _filterWords(_searchController.text);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved to library: $text'),
          backgroundColor: const Color(0xFF5B61D9),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _removeFromLibrary(int index) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> library = prefs.getStringList('library') ?? [];
    if (index >= 0 && index < library.length) {
      final removedItem = library.removeAt(index);
      await prefs.setStringList('library', library);
      setState(() {
        _savedWords = library;
        _filterWords(_searchController.text);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Removed from library: $removedItem'),
          backgroundColor: const Color(0xFFFF6B6B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _onSearchChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _filterWords(_searchController.text);
    });
  }

  void _filterWords(String query) {
    final startTime = DateTime.now();
    final filtered = _savedWords
        .where((word) => word.toLowerCase().contains(query.toLowerCase()))
        .toList();
    _filteredWordsNotifier.value = filtered;
    final duration = DateTime.now().difference(startTime).inMilliseconds;
    print('FilterWords took $duration ms for query: $query');
  }

  void _showOverlay(String text) {
    setState(() {
      _isOverlayVisible = true;
      _overlayText = text;
    });
    _tts.speak(text);
  }

  void _hideOverlay() {
    setState(() {
      _isOverlayVisible = false;
      _overlayText = '';
    });
    _tts.stop();
  }

  Future<void> _startListening() async {
    String deviceLocale = PlatformDispatcher.instance.locale.toString();
    print(deviceLocale);
    if (_isListening) {
      await _speech.stop();
      setState(() {
        _isListening = false;
        if (_overlayText == 'Listening...') {
          _isOverlayVisible = false;
        }
      });
      return;
    }

    // Optimistically update UI
    setState(() {
      _isListening = true;
      _isOverlayVisible = true;
      _overlayText = 'Listening...';
    });

    // Stop TTS if running
    await _tts.stop();

    // Check if STT is initialized
    if (!_isSttInitialized) {
      _isSttInitialized = await _speech.initialize(
        onStatus: (status) {
          print('STT Status: $status');
          if (status == 'done' || status == 'notListening') {
            setState(() {
              _isListening = false;
            });
          }
        },
        onError: (error) {
          print('STT Error: $error');
          setState(() {
            _isListening = false;
            _isOverlayVisible = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('STT Error: ${error.errorMsg}'),
              backgroundColor: const Color(0xFFFF6B6B),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              margin: const EdgeInsets.all(16),
              duration: const Duration(seconds: 2),
            ),
          );
        },
      );
      if (!_isSttInitialized) {
        setState(() {
          _isListening = false;
          _isOverlayVisible = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('STT is not available on this device'),
            backgroundColor: const Color(0xFFFF6B6B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
          ),
        );
        return;
      }
    }

    // Start listening
    try {
      print('Starting listening at: ${DateTime.now()}');
      await _speech.listen(
        onResult: (result) {
          setState(() {
            _overlayText = result.recognizedWords.isEmpty
                ? 'Listening...'
                : result.recognizedWords;
            if (result.finalResult) {
              _isListening = false;
              if (_overlayText.isEmpty) {
                _isOverlayVisible = false;
              }
            }
          });
        },
        localeId:deviceLocale,
      );
      print('Listening started at: ${DateTime.now()}');
    } catch (e) {
      setState(() {
        _isListening = false;
        _isOverlayVisible = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to start STT: $e'),
          backgroundColor: const Color(0xFFFF6B6B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _filteredWordsNotifier.dispose();
    _tts.stop();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Library',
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
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF5B61D9)),
            onPressed: _loadLibrary,
            tooltip: 'Refresh Library',
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE0E0E0), width: 1),
                        ),
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Search for words or sentences...',
                            hintStyle: GoogleFonts.inter(color: const Color(0xFF999999)),
                            border: InputBorder.none,
                            prefixIcon: const Icon(Icons.search, color: Color(0xFF5B61D9)),
                          ),
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            color: const Color(0xFF333333),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () => _saveToLibrary(_searchController.text),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF5B61D9),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      child: Text(
                        'Save',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ValueListenableBuilder<List<String>>(
                  valueListenable: _filteredWordsNotifier,
                  builder: (context, filteredWords, child) {
                    return filteredWords.isEmpty
                        ? Center(
                            child: Text(
                              'No words found',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                color: const Color(0xFF666666),
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16.0),
                            itemCount: filteredWords.length,
                            itemBuilder: (context, index) {
                              return Card(
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 8),
                                  title: GestureDetector(
                                    onTap: () => _showOverlay(filteredWords[index]),
                                    child: Text(
                                      filteredWords[index],
                                      style: GoogleFonts.inter(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                        color: const Color(0xFF333333),
                                      ),
                                    ),
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete, color: Color(0xFFFF6B6B)),
                                    onPressed: () => _removeFromLibrary(
                                        _savedWords.indexOf(filteredWords[index])),
                                  ),
                                ),
                              );
                            },
                          );
                  },
                ),
              ),
            ],
          ),
          if (_isOverlayVisible)
            Positioned.fill(
              child: GestureDetector(
                onTap: () {
                  if (!_isListening) {
                    _hideOverlay();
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
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              _overlayText,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                fontSize: 55,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 40.0),
                        child: FloatingActionButton.extended(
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
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
         bottomNavigationBar: Container(child: BannerAdWidget()),
    );
  }
}
