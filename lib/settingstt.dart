import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class SettingStt extends StatefulWidget {
  const SettingStt({Key? key}) : super(key: key);

  @override
  _SettingSttState createState() => _SettingSttState();
}

class _SettingSttState extends State<SettingStt> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  String? _selectedLocaleId;
  List<stt.LocaleName> _availableLocales = [];
  final String _defaultLocaleId = 'en_US';
  bool _isLoading = true;
  bool _isListening = false;
  String _recognizedText = 'Press the button to test speech recognition';

  @override
  void initState() {
    super.initState();
    _initializeStt();
  }

  Future<void> _initializeStt() async {
    bool available = await _speech.initialize();
    if (available) {
      await _getAvailableLocales();
      await _loadSettings();
    }
    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _getAvailableLocales() async {
    final locales = await _speech.locales();
    setState(() {
      _availableLocales = locales;
    });
  }

Future<void> _loadSettings() async {
  final prefs = await SharedPreferences.getInstance();
  String? savedLocale = prefs.getString('localeId');

  // Ambil locale dari sistem jika belum tersimpan
  final systemLocaleId = PlatformDispatcher.instance.locale.toString();
print(systemLocaleId);
  setState(() {
    // Cek apakah locale tersimpan masih tersedia
    _selectedLocaleId = savedLocale ??
        (_availableLocales.any((locale) => locale.localeId == systemLocaleId)
            ? systemLocaleId
            : _availableLocales.any((locale) => locale.localeId == _defaultLocaleId)
                ? _defaultLocaleId
                : _availableLocales.first.localeId);
  });
}

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (_selectedLocaleId != null) {
      await prefs.setString('localeId', _selectedLocaleId!);
    }
  }

  Future<void> _testStt() async {
    if (!_isListening) {
      bool available = await _speech.initialize();
      if (available) {
        setState(() {
          _isListening = true;
          _recognizedText = 'Listening...';
        });
        _speech.listen(
          localeId: _selectedLocaleId,
          onResult: (result) {
            setState(() {
              _recognizedText = result.recognizedWords;
            });
            if (result.finalResult) {
              setState(() {
                _isListening = false;
              });
              _showSnackBar('Text recognized: $_recognizedText');
            }
          },
          onSoundLevelChange: (level) {
            // Optional: Use for sound level visualization
          },
        );
      } else {
        _showSnackBar('STT is not available');
      }
    } else {
      setState(() {
        _isListening = false;
        _speech.stop();
      });
    }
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
          'STT Settings',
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
                              'Speech-to-Text Settings',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF333333),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Select language for speech recognition',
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
                          'Language',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF333333),
                          ),
                        ),
                        DropdownButton<String>(
                          value: _selectedLocaleId,
                          isExpanded: true,
                          items: _availableLocales.map((locale) {
                            return DropdownMenuItem(
                              value: locale.localeId,
                              child: Text(
                                "${locale.name} (${locale.localeId})",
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
                                _selectedLocaleId = value;
                              });
                              _saveSettings();
                              _showSnackBar('Language set to $value');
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
                            onPressed: _testStt,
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
                              _isListening ? 'Stop Listening' : 'Test STT',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: Text(
                            _recognizedText,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: const Color(0xFF666666),
                            ),
                            textAlign: TextAlign.center,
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
    _speech.stop();
    super.dispose();
  }
}