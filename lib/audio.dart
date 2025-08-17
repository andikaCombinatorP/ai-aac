import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:quicktalk/ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:quicktalk/api.dart'; // Adjust based on your API config

class AudioDescriber extends StatefulWidget {
  const AudioDescriber({super.key});

  @override
  State<AudioDescriber> createState() => _AudioDescriberState();
}

class _AudioDescriberState extends State<AudioDescriber> {
  File? _audioFile;
  bool _processing = false;
  String _resultText = '';
  bool _isListening = false;
  bool _isOverlayVisible = false;
  String _overlayText = '';
  String _audioMode = 'transkrip'; // Default mode
  final stt.SpeechToText _speech = stt.SpeechToText();
  static final FlutterTts _flutterTts = FlutterTts();
    final InterstitialAdManager _adManager = InterstitialAdManager();


  @override
  void initState() {
    super.initState();
    _initSpeech();
    _loadSettings();
         _adManager.loadAd();
  }

  void _initSpeech() async {
    bool available = await _speech.initialize(
      onStatus: (status) {
        print('Speech status: $status');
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
          _isOverlayVisible = true;
          _overlayText = 'An error occurred: $error';
        });
      },
    );
    if (!available) {
      print('Speech recognition not available');
      setState(() {
        _overlayText = 'Speech recognition is not available';
        _isOverlayVisible = true;
      });
    }
  }

void _startListening() async {
  if (!_isListening) {
    // Mendapatkan locale perangkat
    String deviceLocale = PlatformDispatcher.instance.locale.toString();

    setState(() {
      _isListening = true;
      _isOverlayVisible = true;
      _overlayText = "Listening...";
    });

    await _speech.listen(
      onResult: (result) {
        setState(() {
          if (result.finalResult) {
            _overlayText = result.recognizedWords;
            _isListening = false;
            if (_overlayText.isEmpty) {
              _isOverlayVisible = false;
            }
          }
        });
      },
      localeId: deviceLocale, // Menggunakan locale perangkat
      partialResults: false,
    );
  } else {
    _speech.stop();
    setState(() {
      _isListening = false;
      if (_overlayText == "Listening...") {
        _isOverlayVisible = false;
      }
    });
  }
}

  Future<void> _loadSettings() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    double speechRate = prefs.getDouble('speechRate') ?? 0.5;
    double pitch = prefs.getDouble('pitch') ?? 1.0;
    String? voiceName = prefs.getString('voiceName');
    String? voiceLocale = prefs.getString('voiceLocale');
    String audioMode = prefs.getString('audioMode') ?? 'transkrip';

    setState(() {
      _audioMode = audioMode;
    });

    await _flutterTts.setSpeechRate(speechRate);
    await _flutterTts.setPitch(pitch);

    if (voiceName != null && voiceLocale != null) {
      await _flutterTts.setVoice({'name': voiceName, 'locale': voiceLocale});
    } else {
      await _flutterTts.setLanguage('id-ID');
    }
  }

  void _showSettingsDialog() {
    String tempMode = _audioMode;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Audio Settings',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setStateDialog) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RadioListTile<String>(
                    title: Text(
                      'Transcript',
                      style: TextStyle(
                        fontSize: 16,
                        color: Color(0xFF333333),
                      ),
                    ),
                    value: 'transkrip',
                    groupValue: tempMode,
                    activeColor: Color(0xFF5B61D9),
                    onChanged: (String? value) {
                      setStateDialog(() {
                        tempMode = value!;
                      });
                    },
                  ),
                  RadioListTile<String>(
                    title: Text(
                      'Description',
                      style: TextStyle(
                        fontSize: 16,
                        color: Color(0xFF333333),
                      ),
                    ),
                    value: 'deskripsi',
                    groupValue: tempMode,
                    activeColor: Color(0xFF5B61D9),
                    onChanged: (String? value) {
                      setStateDialog(() {
                        tempMode = value!;
                      });
                    },
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Cancel',
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF666666),
                ),
              ),
            ),
            TextButton(
              onPressed: () async {
                SharedPreferences prefs = await SharedPreferences.getInstance();
                await prefs.setString('audioMode', tempMode);
                setState(() {
                  _audioMode = tempMode;
                });
                Navigator.pop(context);
              },
              child: Text(
                'Save',
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF5B61D9),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _pickAudioFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3'],
    );

    if (result != null) {
      setState(() {
        _audioFile = File(result.files.single.path!);
      });
      _processAudio(_audioFile!);
    }
  }
  Future<String> _getSelectedLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('selected_language') ?? 'English';
  }

  Future<void> _processAudio(File audioFile) async {
    setState(() {
      _processing = true;
      _resultText = '';
      _isOverlayVisible = true;
      _overlayText = "Processing audio...";
    });

    try {
          final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) {
      throw const FormatException('not found in .env');
    }
    final apiUrl =
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$apiKey';
  final header = {'Content-Type': 'application/json'};
        final selectedLanguage = await _getSelectedLanguage();
      final audioBytes = await audioFile.readAsBytes();
      final base64File = base64Encode(audioBytes);
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String promptQuality = prefs.getString('promptQuality') ?? 'detail';

      final promptText = _audioMode == 'transkrip'
          ? "Transcribe or write down all conversations and sounds to assist deaf individuals in $selectedLanguage."
          : "Describe the audio content in detail to assist deaf individuals in $selectedLanguage.";

      final data = {
        "contents": [
          {
            "parts": [
              {
                "text": promptText,
              },
              {
                "inlineData": {
                  "mimeType": "audio/mp3",
                  "data": base64File,
                }
              }
            ]
          }
        ],
      };

      final response = await http.post(
        Uri.parse(apiUrl),
        headers: header,
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
                   _adManager.showAd();
        final result = jsonDecode(response.body);
        setState(() {
          _resultText = result['candidates'][0]['content']['parts'][0]['text'];
          _overlayText = _resultText;
          _flutterTts.speak(_resultText);
        });
      } else {
        setState(() {
          _resultText = 'Error: ${response.statusCode}';
          _overlayText = _resultText;
        });
      }
    } catch (e) {
      setState(() {
        _resultText = 'An error occurred: $e';
        _overlayText = _resultText;
      });
    }

    setState(() {
      _processing = false;
    });
  }

  void _showChatMoreAudio() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Semantics(
          label: 'Swipe down to return',
          child: ChatMoreAudio(
            audioPath: _audioFile?.path ?? '',
            description: _resultText,
          ),
        );
      },
    ).whenComplete(() {
      Future.delayed(Duration(milliseconds: 100), () {
        SemanticsService.announce(
          'You closed the tab',
          TextDirection.ltr,
        );
      });
    });
  }

  @override
  void dispose() {
    _speech.stop();
    _flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        centerTitle: false,
        title: Text(
          'Linkara Audio Describer',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_rounded,
            color: Color(0xFF333333),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.settings,
              color: Color(0xFF333333),
            ),
            onPressed: _showSettingsDialog,
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Information banner
              Container(
                width: double.infinity,
                margin: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Color(0xFFF5F7FF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Color(0xFF5B61D9).withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Color(0xFF5B61D9).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.info_outline_rounded,
                        color: Color(0xFF5B61D9),
                        size: 24,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Audio Describer",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF333333),
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "Select audio or use the microphone for voice transcription",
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

              // Main content
              Expanded(
                child: _audioFile == null && _resultText.isEmpty
                    ? Column(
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
                              Icons.audio_file_rounded,
                              size: 80,
                              color: Color(0xFF5B61D9),
                            ),
                          ),
                          SizedBox(height: 24),
                          Text(
                            "No Audio Yet",
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF333333),
                            ),
                          ),
                          SizedBox(height: 12),
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 32.0),
                            child: Text(
                              "Select an audio file or use the microphone to start",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                color: Color(0xFF666666),
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      )
                    : SingleChildScrollView(
                        padding: EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_audioFile != null)
                              Container(
                                padding: EdgeInsets.all(16),
                                margin: EdgeInsets.only(bottom: 16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Color(0xFFE0E0E0),
                                    width: 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.03),
                                      blurRadius: 8,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.audio_file_rounded,
                                      color: Color(0xFF5B61D9),
                                      size: 24,
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        _audioFile!.path.split('/').last,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Color(0xFF333333),
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
              ),

              // Bottom actions
              Container(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Audio picker button
                    Expanded(
                      child: GestureDetector(
                        onTap: _processing ? null : _pickAudioFile,
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: Color(0xFF5B61D9),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Color(0xFF5B61D9).withOpacity(0.3),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.folder_open_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              _processing
                                  ? SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      'Select Audio',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    // Microphone button
                    GestureDetector(
                      onTap: _startListening,
                      child: Container(
                        height: 50,
                        width: 50,
                        decoration: BoxDecoration(
                          color:
                              _isListening ? Color(0xFFFF6B6B) : Color(0xFF5B61D9),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: (_isListening
                                      ? Color(0xFFFF6B6B)
                                      : Color(0xFF5B61D9))
                                  .withOpacity(0.3),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Icon(
                            _isListening ? Icons.mic : Icons.mic_none,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Overlay for speech and AI results
          if (_isOverlayVisible)
            Positioned.fill(
              child: GestureDetector(
                onTap: () {
                  if (!_isListening && !_processing) {
                    setState(() {
                      _isOverlayVisible = false;
                    });
                    _flutterTts.stop();
                  }
                },
                child: Container(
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
                      if (_resultText.isNotEmpty &&
                          _overlayText != "Listening..." &&
                          _overlayText != "Processing audio...")
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Semantics(
                            label: 'Ask more about the transcription',
                            child: ElevatedButton(
                              onPressed: _showChatMoreAudio,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Color(0xFF5B61D9),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.question_answer_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Ask More',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 40.0),
                        child: FloatingActionButton.extended(
                          onPressed: _startListening,
                          backgroundColor:
                              _isListening ? Color(0xFFFF6B6B) : Color(0xFF5B61D9),
                          elevation: 8,
                          icon: Icon(
                            _isListening ? Icons.mic : Icons.mic_none,
                            size: 24,
                          ),
                          label: Text(
                            _isListening ? 'Stop' : 'Listen Again',
                            style: TextStyle(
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
            bottomNavigationBar: Container(child: BannerAdWidget()),
    );
  }
}
// class ChatMoreAudio extends StatefulWidget {
//   final String audioPath;
//   final String description;

//   const ChatMoreAudio({
//     super.key,
//     required this.audioPath,
//     required this.description,
//   });

//   @override
//   State<ChatMoreAudio> createState() => _ChatMoreAudioState();
// }

// class _ChatMoreAudioState extends State<ChatMoreAudio> {
//   final TextEditingController _questionController = TextEditingController();
//   final List<Map<String, String>> _chatMessages = [];
//   bool _isLoading = false;



//   final apiUrl =
//       "${ApiConfig.geminiApi}";

//   final header = {
//     'Content-Type': 'application/json',
//   };

//   Future<void> _sendQuestion(String question) async {
//     setState(() {
//       _isLoading = true;
//       _chatMessages.add({"sender": "user", "message": question});
//     });

//     try {
//       final audioBytes = await File(widget.audioPath).readAsBytes();
//       final base64File = base64Encode(audioBytes);

//       final data = {
//         "contents": [
//           {
//             "parts": [
//               {"text": question},
//               {
//                 "inlineData": {
//                   "mimeType": "audio/mpeg",
//                   "data": base64File,
//                 }
//               }
//             ]
//           }
//         ],
//       };

//       final response = await http.post(Uri.parse(apiUrl),
//           headers: header, body: jsonEncode(data));

//       if (response.statusCode == 200) {
//         final result = jsonDecode(response.body);
//         final answer = result['candidates'][0]['content']['parts'][0]['text'];

//         setState(() {
//           _chatMessages.add({"sender": "bot", "message": answer});
//         });

        
//       } else {
//         setState(() {
//           _chatMessages.add({
//             "sender": "bot",
//             "message": "Error: ${response.statusCode}. Please try again."
//           });
//         });
//       }
//     } catch (e) {
//       setState(() {
//         _chatMessages.add({
//           "sender": "bot",
//           "message": "An error occurred: $e"
//         });
//       });
//     } finally {
//       setState(() {
//         _isLoading = false;
//         _questionController.clear();
//       });
//     }
//   }

//   @override
//   void dispose() {

//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text(
//           'Chat More',
//           style: TextStyle(color: Colors.white),
//         ),
//         backgroundColor: Colors.black,
//       ),
//       body: Column(
//         children: [
//           Expanded(
//             flex: 2,
//             child: SingleChildScrollView(
//               child: Padding(
//                 padding: const EdgeInsets.all(20.0),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     const Text(
//                       'Description:',
//                       style:
//                           TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
//                     ),
//                     const SizedBox(height: 10),
//                     Text(
//                       widget.description,
//                       style: const TextStyle(fontSize: 14),
//                     ),
//                     const SizedBox(height: 20),
//                     Center(
//                       child: Icon(
//                         Icons.audiotrack,
//                         size: 100,
//                         color: Colors.blue,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//           Expanded(
//             child: Container(
//               color: Colors.grey[100],
//               child: ListView.builder(
//                 padding: const EdgeInsets.all(10.0),
//                 itemCount: _chatMessages.length,
//                 itemBuilder: (context, index) {
//                   final message = _chatMessages[index];
//                   final isUser = message["sender"] == "user";
//                   return Align(
//                     alignment:
//                         isUser ? Alignment.centerRight : Alignment.centerLeft,
//                     child: Container(
//                       margin: const EdgeInsets.symmetric(vertical: 5.0),
//                       padding: const EdgeInsets.all(10.0),
//                       decoration: BoxDecoration(
//                         color: isUser ? Colors.blue : Colors.grey[300],
//                         borderRadius: BorderRadius.circular(10.0),
//                       ),
//                       child: Text(
//                         message["message"]!,
//                         style: TextStyle(
//                           color: isUser ? Colors.white : Colors.black,
//                         ),
//                       ),
//                     ),
//                   );
//                 },
//               ),
//             ),
//           ),
//           if (_isLoading)
//             const Padding(
//               padding: EdgeInsets.all(10.0),
//               child: CircularProgressIndicator(),
//             ),
//           Padding(
//             padding: const EdgeInsets.all(10.0),
//             child: Row(
//               children: [
//                 Expanded(
//                   child: TextField(
//                     controller: _questionController,
//                     decoration: InputDecoration(
//                       labelText: 'Ask a question',
//                       border: OutlineInputBorder(
//                         borderRadius: BorderRadius.circular(10.0),
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(width: 10),
//                 ElevatedButton(
//                   onPressed: () {
//                     final question = _questionController.text.trim();
//                     if (question.isNotEmpty) {
//                       _sendQuestion(question);
//                     }
//                   },
//                   style:
//                       ElevatedButton.styleFrom(backgroundColor: Colors.black),
//                   child: const Text('Send'),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }


class ChatMoreAudio extends StatefulWidget {
  final String audioPath;
  final String description;

  const ChatMoreAudio({
    super.key,
    required this.audioPath,
    required this.description,
  });

  @override
  State<ChatMoreAudio> createState() => _ChatMoreAudioState();
}

class _ChatMoreAudioState extends State<ChatMoreAudio> {
  final TextEditingController _questionController = TextEditingController();
  final List<Map<String, String>> _chatMessages = [];
  final FocusNode _progressFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  bool _isListening = false;
  final FocusNode _latestResponseFocusNode = FocusNode();
  final FocusNode _focusAwal = FocusNode();
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isLoading = false;
  Timer? _debounceTimer;

  final apiUrl = "${ApiConfig.geminiApi}";
  final header = {'Content-Type': 'application/json'};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        FocusScope.of(context).requestFocus(_focusAwal);
      }
    });
  }

  void _startListening() async {
    bool available = await _speech.initialize();
    if (available) {
      setState(() => _isListening = true);
      _speech.listen(onResult: (result) {
        setState(() {
          _questionController.text = result.recognizedWords;
          _debounceTimer?.cancel();
          _debounceTimer = Timer(Duration(seconds: 2), _onSpeechEnded);
        });
      });
    }
  }

  void _onSpeechEnded() async {
    final question = _questionController.text.trim();
    if (question.isNotEmpty) {
      _sendQuestion(question);
    }
    _stopListening();
  }

  void _stopListening() {
    _speech.stop();
    setState(() => _isListening = false);
  }

  Future<void> _sendQuestion(String question) async {
    setState(() {
      _isLoading = true;
      _chatMessages.add({"sender": "user", "message": question});
    });
    FocusScope.of(context).requestFocus(_progressFocusNode);
    Future.delayed(const Duration(milliseconds: 100), () {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
      );
    });

    try {
      final audioBytes = await File(widget.audioPath).readAsBytes();
      final base64File = base64Encode(audioBytes);

      final data = {
        "contents": [
          {
            "parts": [
              {"text": "in audio ,$question"},
              {
                "inlineData": {
                  "mimeType": "audio/mp3",
                  "data": base64File,
                }}
            ]
          }
        ],
      };

      final response = await http.post(
        Uri.parse(apiUrl),
        headers: header,
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        final answer = result['candidates'][0]['content']['parts'][0]['text'];

        setState(() {
          _chatMessages.add({"sender": "bot", "message": answer});
          _isLoading = false;
          _questionController.clear();
        });

        Future.delayed(const Duration(milliseconds: 100), () {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 100),
            curve: Curves.easeOut,
          );
        });

        FocusScope.of(context).requestFocus(_latestResponseFocusNode);
      } else {
        setState(() {
          _chatMessages.add({
            "sender": "bot",
            "message": "Error: ${response.statusCode}. Please try again."
          });
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _chatMessages.add({"sender": "bot", "message": "An error occurred: $e"});
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    _progressFocusNode.dispose();
    _latestResponseFocusNode.dispose();
    _focusAwal.dispose();
    _scrollController.dispose();
    _speech.stop();
    _debounceTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_rounded,
            color: Color(0xFF333333),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Ask More',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
      ),
      body: Column(
        children: [
          // Description Section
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF5B61D9).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.audio_file_rounded,
                        color: Color(0xFF5B61D9),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.audioPath.split('/').last,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF333333),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Semantics(
                  label: 'Previous audio description: ${widget.description}',
                  child: Text(
                    widget.description,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF666666),
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Chat Section
          Expanded(
            child: Container(
              color: Colors.white,
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16.0),
                itemCount: _chatMessages.length,
                itemBuilder: (context, index) {
                  final message = _chatMessages[index];
                  final isUser = message["sender"] == "user";
                  final isLastMessage = index == _chatMessages.length - 1 && !isUser;

                  return Align(
                    alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Focus(
                      focusNode: isLastMessage ? _latestResponseFocusNode : null,
                      child: Semantics(
                        label: isUser
                            ? 'Your message: ${message["message"]}'
                            : 'AI response: ${message["message"]}',
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
                          padding: const EdgeInsets.all(12.0),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.75,
                          ),
                          decoration: BoxDecoration(
                            color: isUser
                                ? const Color(0xFF5B61D9)
                                : const Color(0xFFE0E0E0),
                            borderRadius: BorderRadius.circular(12.0),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            message["message"]!,
                            style: TextStyle(
                              color: isUser ? Colors.white : const Color(0xFF333333),
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Loading Indicator
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Focus(
                focusNode: _progressFocusNode,
                child: Semantics(
                  label: 'Processing your question, please wait',
                  child: const CircularProgressIndicator(
                    color: Color(0xFF5B61D9),
                  ),
                ),
              ),
            ),

          // Input Section
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
            child: Row(
              children: [
                Semantics(
                  label: 'Microphone button, click to start or stop speaking',
                  child: Focus(
                    focusNode: _focusAwal,
                    child: GestureDetector(
                      onTap: _isListening ? _stopListening : _startListening,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: _isListening
                              ? const Color(0xFFFF6B6B)
                              : const Color(0xFF5B61D9),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: (_isListening
                                      ? const Color(0xFFFF6B6B)
                                      : const Color(0xFF5B61D9))
                                  .withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          _isListening ? Icons.mic : Icons.mic_none,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    label: 'Input field for your question',
                    child: TextField(
                      controller: _questionController,
                      decoration: InputDecoration(
                        hintText: 'Ask a question about the audio...',
                        hintStyle: const TextStyle(color: Color(0xFF666666)),
                        filled: true,
                        fillColor: const Color(0xFFF5F7FF),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      style: const TextStyle(
                        fontSize: 16,
                        color: Color(0xFF333333),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Semantics(
                  label: 'Send button, click to submit the question',
                  child: ElevatedButton(
                    onPressed: () {
                      final question = _questionController.text.trim();
                      if (question.isNotEmpty) {
                        _sendQuestion(question);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5B61D9),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                      shadowColor: const Color(0xFF5B61D9).withOpacity(0.3),
                    ),
                    child: const Text(
                      'Send',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}