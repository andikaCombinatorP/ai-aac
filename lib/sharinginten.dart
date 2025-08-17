import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;

import 'package:quicktalk/audio.dart';
import 'package:quicktalk/main.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum SharedContentType { audio, unknown }

class MediaCache {
  static const String _cachePrefix = 'media_';

  static Future<String?> getCachedPath(String url) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('$_cachePrefix${_getUrlHash(url)}');
  }

  static Future<void> cacheMedia(String url, String filePath) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_cachePrefix${_getUrlHash(url)}', filePath);
  }

  static String _getUrlHash(String url) {
    return base64Url.encode(utf8.encode(url)).replaceAll(RegExp(r'[^\w]'), '');
  }

  static Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((key) => key.startsWith(_cachePrefix));

    for (final key in keys) {
      final path = prefs.getString(key);
      if (path != null) {
        try {
          final file = File(path);
          if (await file.exists()) {
            await file.delete();
          }
        } catch (e) {
          print('Error deleting cached file: $e');
        }
      }
      await prefs.remove(key);
    }
  }
}

class UniversalShareHandler extends StatefulWidget {
  const UniversalShareHandler({Key? key}) : super(key: key);

  @override
  _UniversalShareHandlerState createState() => _UniversalShareHandlerState();
}

class _UniversalShareHandlerState extends State<UniversalShareHandler> {
  dynamic _sharedContent;
  SharedContentType _contentType = SharedContentType.unknown;
  bool _isProcessing = false;
  String _processedDescription = '';
  String? userRole;
  String _audioMode = 'transkrip'; // Default mode
  static final FlutterTts tts = FlutterTts();
  late StreamSubscription _intentSub;
  final FocusNode _descriptionFocusNode = FocusNode();



  @override
  void initState() {
    super.initState();
    _loadAndApplySettings();
    _setupShareIntentListeners();
    _loadLoginStatus();
  }

  Future<void> _loadAndApplySettings() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    double speechRate = prefs.getDouble('speechRate') ?? 0.5;
    double pitch = prefs.getDouble('pitch') ?? 1.0;
    String? voiceName = prefs.getString('voiceName');
    String? voiceLocale = prefs.getString('voiceLocale');
    String audioMode = prefs.getString('audioMode') ?? 'transkrip';

    setState(() {
      _audioMode = audioMode;
    });

    await tts.setSpeechRate(speechRate);
    await tts.setPitch(pitch);

    if (voiceName != null && voiceLocale != null) {
      await tts.setVoice({
        'name': voiceName,
        'locale': voiceLocale,
      });
    } else {
      await tts.setLanguage('id-ID');
    }
  }

  Future<void> _loadLoginStatus() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? role = prefs.getString('role');
    setState(() {
      userRole = role;
    });
  }

  void _setupShareIntentListeners() {
    _intentSub = ReceiveSharingIntent.instance.getMediaStream().listen(
      (List<SharedMediaFile> value) {
        if (value.isNotEmpty) {
          _processSharedContent(value.first);
        }
      },
      onError: (err) {
        _handleError('Failed to process shared content: $err');
      },
    );

    ReceiveSharingIntent.instance
        .getInitialMedia()
        .then((List<SharedMediaFile> value) {
      if (value.isNotEmpty) {
        _processSharedContent(value.first);
      }
      ReceiveSharingIntent.instance.reset();
    });
  }

  void _processSharedContent(SharedMediaFile sharedFile) async {
    setState(() {
      _isProcessing = true;
      _sharedContent = null;
      _processedDescription = '';
    });

    try {
      if (sharedFile.type == SharedMediaType.file) {
        if (sharedFile.path.endsWith('.mp3') ||
            sharedFile.path.endsWith('.wav') ||
            sharedFile.path.endsWith('.opus')) {
          _processAudio(File(sharedFile.path));
        } else {
          _handleError('Unsupported file type');
        }
      } else {
        _handleError('Unsupported content type');
      }
    } catch (e) {
      _handleError('Error processing content: $e');
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  void _processAudio(File audioFile) {
    setState(() {
      _contentType = SharedContentType.audio;
      _sharedContent = audioFile;
    });
    _analyzeContentWithAI(audioFile, 'audio');
  }

  void _handleError(String message) {
    setState(() {
      _isProcessing = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
    print('Error: $message');
  }
Future<String> _getSelectedLanguage() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('selected_language') ?? 'English';
}

  Future<void> _analyzeContentWithAI(dynamic content, String type) async {
    try {
          final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) {
      throw const FormatException('GEMINI_API_KEY not found in .env');
    }
    final apiUrl =
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$apiKey';

      String base64Content = '';
      String prompt = '';
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String promptQuality = prefs.getString('promptQuality') ?? 'detail';
          final String selectedLanguage = await _getSelectedLanguage();
    print('Selected Language: $selectedLanguage'); // Debug

      if (type == 'audio') {
        final audioBytes = await (content as File).readAsBytes();
        base64Content = base64Encode(audioBytes);
           prompt = _audioMode == 'transkrip'
          ? 'Transcribe this audio with great $promptQuality, write down all conversation content and sounds to assist deaf individuals, and include some timing information if relevant in $selectedLanguage.'
          : 'Describe the content of this audio with great $promptQuality to assist deaf individuals, provide a detailed overview of sounds, atmosphere, and context without merely transcribing the conversation verbatim in $selectedLanguage.';
      }

      final data = {
        "contents": [
          {
            "parts": [
              {"text": prompt},
              if (base64Content.isNotEmpty)
                {
                  "inlineData": {
                    "mimeType": "audio/mp3",
                    "data": base64Content,
                  }
                }
            ]
          }
        ],
      };

      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        final description =
            result['candidates'][0]['content']['parts'][0]['text'];
        setState(() {
          _processedDescription = description;
        });
        Future.delayed(Duration(milliseconds: 20), () {
          FocusScope.of(context).requestFocus(_descriptionFocusNode);
        });
        Future.delayed(Duration(milliseconds: 100), () async {
          await tts.speak(description);
        });
      } else {
        final errorResponse = jsonDecode(response.body);
        final errorMessage =
            errorResponse['error']['message'] ?? 'Failed to analyze content';
        _handleError(errorMessage);
      }
    } catch (e) {
      _handleError('Error during analysis: $e');
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  @override
  void dispose() {
    _intentSub.cancel();
    tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _isProcessing
            ? _buildLoadingView()
            : (_sharedContent == null
                ? _buildInitialView(userRole)
                : _buildContentView()),
      ),
    );
  }

  Widget _buildLoadingView() {
    return Center(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor:
                  AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: Text(
                'Memproses konten...',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInitialView(String? userRole) {
    return MainScreen(); // Placeholder, adjust as needed
  }

  Widget _buildContentView() {
    if (_processedDescription.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor:
                  AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
            ),
            SizedBox(height: 16),
            Text(
              "Memproses konten...",
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildAudioPlayer(),
          SizedBox(height: 16),
          _buildDescription(),
          if (_shouldShowAskMoreButton()) _buildAskMoreButton(),
        ],
      ),
    );
  }

  Widget _buildAudioPlayer() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.audio_file,
              size: 48, color: Theme.of(context).primaryColor),
          SizedBox(width: 16),
          Expanded(
            child: Text(
              'Konten Audio',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDescription() {
    return Focus(
      focusNode: _descriptionFocusNode,
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Text(
          _processedDescription,
          style: TextStyle(
            fontSize: 16,
            height: 1.5,
            color: Colors.grey[800],
          ),
          textAlign: TextAlign.left,
        ),
      ),
    );
  }

  Widget _buildAskMoreButton() {
    return Padding(
      padding: EdgeInsets.only(top: 16),
      child: ElevatedButton(
        onPressed: () => _handleAskMore(),
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).primaryColor,
          padding: EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
        ),
        child: Text(
          'Tanya Lebih Lanjut',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  bool _shouldShowAskMoreButton() {
    return _contentType == SharedContentType.audio;
  }

  void _handleAskMore() {
    if (_sharedContent == null) return;

    if (_contentType == SharedContentType.audio) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatMoreAudio(
            audioPath: _sharedContent!.path,
            description: _processedDescription,
          ),
        ),
      );
    }
  }
}