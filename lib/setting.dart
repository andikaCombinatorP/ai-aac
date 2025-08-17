
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_tts/flutter_tts.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  _SettingsScreenState createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final FlutterTts _flutterTts = FlutterTts();
  double _speechRate = 0.5;
  double _pitch = 1.0;
  Map<dynamic, dynamic>? _selectedVoice;
  List<Map<dynamic, dynamic>> _availableVoices = [];
  final String _defaultLanguage = 'en-US';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeTts();
  }

  Future<void> _initializeTts() async {
    await _getAvailableVoices();
    await _loadSettings();
    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _getAvailableVoices() async {
    final voices = await _flutterTts.getVoices;
    if (voices != null) {
      setState(() {
        _availableVoices = List<Map<dynamic, dynamic>>.from(voices);
      });
    }
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _speechRate = prefs.getDouble('speechRate') ?? 0.5;
      _pitch = prefs.getDouble('pitch') ?? 1.0;

      String? savedVoiceName = prefs.getString('voiceName');
      String? savedVoiceLocale = prefs.getString('voiceLocale');
      if (savedVoiceName != null && savedVoiceLocale != null && _availableVoices.isNotEmpty) {
        _selectedVoice = _availableVoices.firstWhere(
          (voice) => voice['name'] == savedVoiceName && voice['locale'] == savedVoiceLocale,
          orElse: () => _availableVoices.firstWhere(
            (voice) => voice['locale'] == _defaultLanguage,
            orElse: () => _availableVoices.first,
          ),
        );
      } else if (_availableVoices.isNotEmpty) {
        _selectedVoice = _availableVoices.firstWhere(
          (voice) => voice['locale'] == _defaultLanguage,
          orElse: () => _availableVoices.first,
        );
      }
    });
    await _initTts();
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('speechRate', _speechRate);
    await prefs.setDouble('pitch', _pitch);
    if (_selectedVoice != null) {
      await prefs.setString('voiceName', _selectedVoice!['name']);
      await prefs.setString('voiceLocale', _selectedVoice!['locale']);
    }
    await _initTts();
  }

  Future<void> _initTts() async {
    if (_selectedVoice != null) {
      await _flutterTts.setLanguage(_selectedVoice!['locale']);
      await _flutterTts.setVoice({
        'name': _selectedVoice!['name'],
        'locale': _selectedVoice!['locale'],
      });
    } else {
      await _flutterTts.setLanguage(_defaultLanguage);
    }
    await _flutterTts.setSpeechRate(_speechRate);
    await _flutterTts.setPitch(_pitch);
  }

  Future<void> _testTts() async {
    await _initTts();
    await _flutterTts.speak('This is a test of the text-to-speech settings');
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white),
            const SizedBox(width: 12),
            Text(
              message,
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        centerTitle: false,
        title: Text(
          'TTS Settings',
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
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF5B61D9)),
              ),
            )
          : Column(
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
                              'Text-to-Speech Settings',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF333333),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Customize the speech rate, pitch, and voice for text-to-speech',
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
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Speech Rate',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF333333),
                          ),
                        ),
                        Slider(
                          value: _speechRate,
                          min: 0.1,
                          max: 1.0,
                          divisions: 9,
                          label: _speechRate.toStringAsFixed(1),
                          onChanged: (value) {
                            setState(() {
                              _speechRate = value;
                            });
                            _saveSettings();
                            _showSnackBar('Speech rate set to ${_speechRate.toStringAsFixed(1)}');
                          },
                          activeColor: const Color(0xFF5B61D9),
                          inactiveColor: const Color(0xFFE0E0E0),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Pitch',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF333333),
                          ),
                        ),
                        Slider(
                          value: _pitch,
                          min: 0.5,
                          max: 2.0,
                          divisions: 15,
                          label: _pitch.toStringAsFixed(1),
                          onChanged: (value) {
                            setState(() {
                              _pitch = value;
                            });
                            _saveSettings();
                            _showSnackBar('Pitch set to ${_pitch.toStringAsFixed(1)}');
                          },
                          activeColor: const Color(0xFF5B61D9),
                          inactiveColor: const Color(0xFFE0E0E0),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Voice',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF333333),
                          ),
                        ),
                        DropdownButton<Map<dynamic, dynamic>>(
                          value: _selectedVoice,
                          isExpanded: true,
                          items: _availableVoices.map((voice) {
                            return DropdownMenuItem(
                              value: voice,
                              child: Text(
                                "${voice['name']} (${voice['locale']})",
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  color: const Color(0xFF333333),
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _selectedVoice = value;
                              });
                              _saveSettings();
                              _showSnackBar('Voice set to ${value['name']}');
                            }
                          },
                          style: GoogleFonts.inter(
                            color: const Color(0xFF333333),
                          ),
                          icon: const Icon(
                            Icons.arrow_drop_down,
                            color: Color(0xFF5B61D9),
                          ),
                          dropdownColor: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        const SizedBox(height: 24),
                        Center(
                          child: ElevatedButton(
                            onPressed: _testTts,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF5B61D9),
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 8,
                              shadowColor: const Color(0xFF5B61D9).withOpacity(0.3),
                            ),
                            child: Text(
                              'Test TTS',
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
              ],
            ),
    );
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }
}
