import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:google_fonts/google_fonts.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Photo to Phrase',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        textTheme: GoogleFonts.interTextTheme(
          const TextTheme(
            bodyLarge: TextStyle(fontSize: 20, color: Color(0xFF333333)),
            bodyMedium: TextStyle(fontSize: 18, color: Color(0xFF666666)),
          ),
        ),
      ),
      home: const CameraScreen(),
    );
  }
}



class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  CameraScreenState createState() => CameraScreenState();
}

class CameraScreenState extends State<CameraScreen> with TickerProviderStateMixin {
  CameraController? _controller;
  Future<void>? _initializeControllerFuture;
  bool _isLoading = false;
  List<String> _sentences = [];
  List<String> _questions = [];
  List<CameraDescription> _cameras = [];
  int _selectedCameraIndex = 0;
  bool _isFlashOn = false;
  double _zoomLevel = 1.0;
  String? _capturedImagePath;
  late AnimationController _buttonAnimationController;

  @override
  void initState() {
    super.initState();
    _buttonAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _initializeCameras();
  }

  Future<void> _initializeCameras() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        throw Exception('No cameras available');
      }
      await _initializeCamera(_cameras[_selectedCameraIndex]);
    } catch (e) {
      _showError('Error initializing cameras: $e');
    }
  }

  Future<void> _initializeCamera(CameraDescription camera) async {
    try {
      _controller?.dispose();
      _controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
      );
      _initializeControllerFuture = _controller!.initialize().then((_) {
        _controller!.setFlashMode(_isFlashOn ? FlashMode.torch : FlashMode.off);
        _controller!.setZoomLevel(_zoomLevel);
      });
      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      _showError('Error initializing camera: $e');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _buttonAnimationController.dispose();
    super.dispose();
  }

  Future<String> _compressImage(String imagePath) async {
    final imageFile = File(imagePath);
    final imageBytes = await imageFile.readAsBytes();
    final decodedImage = img.decodeImage(imageBytes);
    if (decodedImage == null) {
      throw Exception('Failed to decode image');
    }
    final compressedImage = img.encodeJpg(decodedImage, quality: 85);
    final tempFile = File(
        '${imageFile.parent.path}/compressed_${imageFile.path.split('/').last}');
    await tempFile.writeAsBytes(compressedImage);
    return tempFile.path;
  }

  Future<void> _takePicture() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      _showError('Camera not ready');
      return;
    }

    try {
      await _initializeControllerFuture;
      _buttonAnimationController.forward().then((_) {
        _buttonAnimationController.reverse();
      });
      final image = await _controller!.takePicture();
      setState(() {
        _capturedImagePath = image.path;
      });
      _showImagePreview(image.path);
    } catch (e) {
      _showError('Failed to capture image: $e');
    }
  }

  void _showImagePreview(String imagePath) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Captured Image'),
        content: Image.file(File(imagePath), height: 200),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Retake'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5B61D9),
            ),
            onPressed: () async {
              Navigator.pop(context);
              await _processImage(imagePath);
            },
            child: const Text('Process'),
          ),
        ],
      ),
    );
  }

  Future<void> _processImage(String imagePath) async {
    setState(() {
      _isLoading = true;
    });
    try {
      final compressedPath = await _compressImage(imagePath);
      await _sendImageToGemini(compressedPath);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image processed successfully!')),
        );
      }
    } catch (e) {
      _showError('Failed to process image: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<String> _getSelectedLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('selected_language') ?? 'English';
  }

  Future<void> _sendImageToGemini(String imagePath) async {
    try {
      final selectedLanguage = await _getSelectedLanguage();
      final bytes = await File(imagePath).readAsBytes();
      final base64Image = base64Encode(bytes);
      final apiKey = dotenv.env['GEMINI_API_KEY'];
      if (apiKey == null || apiKey.isEmpty) {
        throw const FormatException('API key not found in .env');
      }
      final apiUrl =
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$apiKey';

      final headers = {'Content-Type': 'application/json'};
      final prompt =
          'Analyze the main object in the image and generate a JSON response to support Augmentative and Alternative Communication (AAC) for non-verbal users. The JSON must include:\n'
          '1. "sentences": A list of at least 20 unique, short sentences (maximum 5 words) in $selectedLanguage , describing the object, its activity, or characteristics. Sentences must be simple, clear, and suitable for basic communication.\n'
          '2. "questions": A list of at least 10 simple yes/no questions in $selectedLanguage (maximum 5 words) related to the object, encouraging interaction and engagement.\n'
          'JSON format:\n'
          '{\n'
          '  "sentences": ["Sentence 1", "Sentence 2", ...],\n'
          '  "questions": ["Question 1?", "Question 2?", ...]\n'
          '}\n'
          'Return only pure JSON. Do NOT include markdown markers like ```json, ```, \'\'\'json, or any additional text. Ensure the output is valid JSON without extra characters.';

      final body = jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt},
              {
                'inlineData': {
                  'mimeType': 'image/jpeg',
                  'data': base64Image,
                }
              }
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
        final textResponse =
            data['candidates']?[0]['content']?['parts']?[0]['text']?.trim();

        if (textResponse != null && textResponse.isNotEmpty) {
          try {
            final cleanResponse = textResponse
                .replaceAll(
                    RegExp(r'```json|```|\''\'json|\'\'\'|\n|\r|\t|json'), '')
                .trim();
            if (cleanResponse.startsWith('{')) {
              final parsedJson = jsonDecode(cleanResponse) as Map<String, dynamic>;
              final sentences = List<String>.from(parsedJson['sentences'] ?? []);
              final questions = List<String>.from(parsedJson['questions'] ?? []);

              setState(() {
                _sentences = sentences;
                _questions = questions;
              });

              if (_sentences.isNotEmpty && mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SentenceBuilderPage(
                      sentences: _sentences,
                      questions: _questions,
                    ),
                  ),
                );
              } else {
                _showError('No sentences found');
              }
            } else {
              throw const FormatException('Response is not valid JSON');
            }
          } catch (e) {
            _showError('Failed to process JSON: $e');
          }
        } else {
          _showError('Empty response from API');
        }
      } else {
        _showError('Failed to fetch data: ${response.statusCode}');
      }
    } catch (e) {
      _showError('Error sending to Gemini: $e');
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: const Color(0xFFFF6B6B),
        ),
      );
    }
  }

  void _switchCamera() async {
    if (_cameras.length > 1) {
      setState(() {
        _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
      });
      await _initializeCamera(_cameras[_selectedCameraIndex]);
    }
  }

  void _toggleFlash() async {
    if (_controller != null && _controller!.value.isInitialized) {
      setState(() {
        _isFlashOn = !_isFlashOn;
      });
      await _controller!.setFlashMode(
          _isFlashOn ? FlashMode.torch : FlashMode.off);
    }
  }

  void _updateZoom(double value) async {
    if (_controller != null && _controller!.value.isInitialized) {
      setState(() {
        _zoomLevel = value;
      });
      await _controller!.setZoomLevel(_zoomLevel);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Photo to Phrase'),
        backgroundColor: const Color(0xFF5B61D9),
        elevation: 0,
      ),
      body: Stack(
        children: [
          // Camera Preview
          _controller == null || _initializeControllerFuture == null
              ? const Center(child: CircularProgressIndicator())
              : FutureBuilder<void>(
                  future: _initializeControllerFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.done &&
                        !snapshot.hasError) {
                      return Stack(
                        children: [
                          CameraPreview(_controller!),
                          // Camera Frame Overlay
                          Center(
                            child: Container(
                              margin: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.5),
                                  width: 2,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      );
                    } else if (snapshot.hasError) {
                      return Center(
                          child: Text('Camera error: ${snapshot.error}'));
                    } else {
                      return const Center(child: CircularProgressIndicator());
                    }
                  },
                ),
          // Control Panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Zoom Slider
                  Row(
                    children: [
                      const Icon(Icons.zoom_out, color: Colors.white, size: 20),
                      Expanded(
                        child: Slider(
                          value: _zoomLevel,
                          min: 1.0,
                          max: 10.0,
                          onChanged: _updateZoom,
                          activeColor: const Color(0xFF5B61D9),
                          inactiveColor: Colors.grey,
                        ),
                      ),
                      const Icon(Icons.zoom_in, color: Colors.white, size: 20),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Camera Controls
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        onPressed: _toggleFlash,
                        icon: Icon(
                          _isFlashOn ? Icons.flash_on : Icons.flash_off,
                          color: Colors.white,
                          size: 30,
                        ),
                        tooltip: 'Toggle Flash',
                      ),
                      ScaleTransition(
                        scale: Tween<double>(begin: 1.0, end: 0.8).animate(
                          CurvedAnimation(
                            parent: _buttonAnimationController,
                            curve: Curves.easeInOut,
                          ),
                        ),
                        child: FloatingActionButton(
                          onPressed: _isLoading ? null : _takePicture,
                          backgroundColor: const Color(0xFF5B61D9),
                          child: const Icon(Icons.camera_alt, size: 30),
                        ),
                      ),
                      IconButton(
                        onPressed: _cameras.length > 1 ? _switchCamera : null,
                        icon: const Icon(
                          Icons.switch_camera,
                          color: Colors.white,
                          size: 30,
                        ),
                        tooltip: 'Switch Camera',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Loading Overlay
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Color(0xFF5B61D9)),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Processing Image...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
class SentenceBuilderPage extends StatefulWidget {
  final List<String> sentences;
  final List<String> questions;

  const SentenceBuilderPage({
    super.key,
    required this.sentences,
    required this.questions,
  });

  @override
  SentenceBuilderPageState createState() => SentenceBuilderPageState();
}

class SentenceBuilderPageState extends State<SentenceBuilderPage> {
  final TextEditingController _writeController = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts flutterTts = FlutterTts();
  final FocusNode _writeFocus = FocusNode();
  bool _isLoading = false;
  bool _isOverlayVisible = false;
  bool _isWriteInputVisible = false;
  String _overlayText = '';
  bool _isListening = false;
  List<String> _suggestions = [];

  @override
  void initState() {
    super.initState();
    _initSpeech();
    _suggestions = [...widget.sentences, ...widget.questions];
    loadAndApplySettings();
    setState(() {
      _isLoading = false;
    });
  }

  Future<void> loadAndApplySettings() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      double speechRate = prefs.getDouble('speechRate') ?? 0.5;
      double pitch = prefs.getDouble('pitch') ?? 1.0;
      String? voiceName = prefs.getString('voiceName');
      String? voiceLocale = prefs.getString('voiceLocale');

      await flutterTts.setSpeechRate(speechRate);
      await flutterTts.setPitch(pitch);

      if (voiceName != null && voiceLocale != null) {
        await flutterTts.setVoice({
          'name': voiceName,
          'locale': voiceLocale,
        });
      } else {
        await flutterTts.setLanguage('en-US');
      }
    } catch (e) {
      print('Error loading TTS settings: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load TTS settings: $e'),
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
      onError: (error) {
        print('Speech recognition error: $error');
        setState(() {
          _isListening = false;
          _overlayText = 'Failed to recognize speech: ${error.errorMsg}';
        });
      },
    );
    if (!available && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Speech-to-Text not available'),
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

void _startListening() async {
  if (!_isListening) {
    // Mendapatkan locale perangkat
    String deviceLocale = PlatformDispatcher.instance.locale.toString();

    setState(() {
      _isListening = true;
      _isOverlayVisible = true;
      _overlayText = 'Listening...';
      _isWriteInputVisible = false;
    });

    try {
      bool available = await _speech.initialize();
      if (available) {
        await _speech.listen(
          onResult: (result) {
            setState(() {
              _overlayText = result.recognizedWords;
              if (result.finalResult) {
                _isListening = false;
                if (_overlayText.isNotEmpty && _overlayText != 'Listening...') {
                  flutterTts.speak(_overlayText);
                } else {
                  _isOverlayVisible = false;
                }
              }
            });
          },
          localeId: deviceLocale, // Menggunakan locale perangkat
        );
      } else {
        setState(() {
          _isListening = false;
          _isOverlayVisible = false;
          _overlayText = 'Speech recognition not available';
        });
      }
    } catch (e) {
      setState(() {
        _isListening = false;
        _isOverlayVisible = false;
        _overlayText = 'Error: $e';
      });
    }
  } else {
    try {
      await _speech.stop();
      setState(() {
        _isListening = false;
        if (_overlayText == 'Listening...') {
          _isOverlayVisible = false;
        }
      });
    } catch (e) {
      setState(() {
        _isListening = false;
        _isOverlayVisible = false;
        _overlayText = 'Error stopping: $e';
      });
    }
  }
}
  void _showOverlay(String text) {
    setState(() {
      _isOverlayVisible = true;
      _overlayText = text;
      _isWriteInputVisible = false;
    });
    flutterTts.speak(text);
  }

  void _toggleWriteInput() {
    setState(() {
      _isWriteInputVisible = !_isWriteInputVisible;
      if (_isWriteInputVisible) {
        _writeController.clear();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _writeFocus.requestFocus();
        });
      } else {
        _isOverlayVisible = false;
      }
    });
  }

  void _submitWrittenText() {
    if (_writeController.text.isNotEmpty) {
      _showOverlay(_writeController.text);
      _writeController.clear();
      setState(() {
        _isWriteInputVisible = false;
      });
    }
  }

  @override
  void dispose() {
    _writeController.dispose();
    _speech.stop();
    flutterTts.stop();
    _writeFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          'Select Phrase',
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF5B61D9),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_rounded,
            color: Colors.white,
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
                            'Select a Phrase',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF333333),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap a phrase to speak or write a custom message.',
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
                  child: _isLoading
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5B61D9)),
                            ),
                            const SizedBox(height: 16),
                            Semantics(
                              label: 'Loading communication options',
                              child: Text(
                                'Loading communication options...',
                                style: GoogleFonts.inter(
                                  color: const Color(0xFF666666),
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        )
                      : _suggestions.isEmpty
                          ? const EmptyStateWidget()
                          : SuggestionGrid(
                              suggestions: _suggestions,
                              onPressed: (text) => _showOverlay(text),
                            ),
                ),
              ),
            ],
          ),
          if (_isOverlayVisible)
            Positioned.fill(
              child: Semantics(
                label: _isListening
                    ? 'Listening to voice input'
                    : _isWriteInputVisible
                        ? 'Writing text input'
                        : 'Displaying text: $_overlayText',
                child: GestureDetector(
                  onTap: () {
                    if (!_isListening && !_isWriteInputVisible) {
                      setState(() {
                        _isOverlayVisible = false;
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
                            child: _isWriteInputVisible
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
                                            hintText: 'Write your message...',
                                            hintStyle: GoogleFonts.inter(
                                              color: const Color(0xFF999999),
                                            ),
                                            border: const OutlineInputBorder(
                                              borderRadius: BorderRadius.all(Radius.circular(12)),
                                              borderSide: BorderSide(
                                                color: Color(0xFFE0E0E0),
                                              ),
                                            ),
                                            focusedBorder: const OutlineInputBorder(
                                              borderRadius: BorderRadius.all(Radius.circular(12)),
                                              borderSide: BorderSide(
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
                                          onSubmitted: (value) => _submitWrittenText(),
                                        ),
                                        const SizedBox(height: 16),
                                        ElevatedButton.icon(
                                          onPressed: _submitWrittenText,
                                          icon: const Icon(Icons.volume_up_rounded, color: Colors.white),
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
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : Text(
                                    _overlayText,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.inter(
                                      fontSize: 40,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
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
                                backgroundColor: _isWriteInputVisible
                                    ? const Color(0xFFFF6B6B)
                                    : const Color(0xFF5B61D9),
                                elevation: 8,
                                icon: const Icon(
                                  Icons.edit_rounded,
                                  size: 24,
                                  color: Colors.white,
                                ),
                                label: Text(
                                  _isWriteInputVisible ? 'Close' : 'Write',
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
      ),
    );
  }
}

class SuggestionGrid extends StatelessWidget {
  final List<String> suggestions;
  final Function(String) onPressed;

  const SuggestionGrid({
    super.key,
    required this.suggestions,
    required this.onPressed,
  });

  @override
  Widget build(context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 2,
      ),
      itemCount: suggestions.length,
      itemBuilder: (context, index) {
        final suggestion = suggestions[index];
        return GestureDetector(
          onTap: () => onPressed(suggestion),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF5F7FF),
              borderRadius: BorderRadius.circular(12),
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
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(
                  suggestion,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF333333),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        );
      },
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
        const Icon(
          Icons.chat_bubble_outline,
          size: 64,
          color: Color(0xFF666666),
        ),
        const SizedBox(height: 16),
        Text(
          'No phrases available',
          style: GoogleFonts.inter(
            fontSize: 18,
            color: const Color(0xFF666666),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Try capturing another image.',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: const Color(0xFF999999),
          ),
        ),
      ],
    );
  }
}
