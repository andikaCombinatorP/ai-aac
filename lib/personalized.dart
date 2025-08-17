import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quicktalk/ads.dart';
import 'package:quicktalk/setting.dart';
import 'package:quicktalk/settingstt.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math';

class PersonalizedPage extends StatefulWidget {
  const PersonalizedPage({super.key});

  @override
  State<PersonalizedPage> createState() => _PersonalizedPageState();
}

class _PersonalizedPageState extends State<PersonalizedPage> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _aiPersonalizationController = TextEditingController();
  final FocusNode _usernameFocus = FocusNode();
  final FocusNode _aiPersonalizationFocus = FocusNode();
  String _currentQuote = '';
      final InterstitialAdManager _adManager = InterstitialAdManager();
  
  // List of inspirational quotes related to communication and accessibility
  final List<String> _inspirationalQuotes = [
    "Communication is not just about speaking, but also about being understood.",
    "Everyone has a voice worth hearing, regardless of how they communicate.",
    "Technology helps make the world more inclusive for everyone.",
    "When communication has no boundaries, our potential is limitless.",
    "Speaking is not the only way to be heard.",
    "Myvoi: Opening the world of communication for all.",
    "There are no limits for those determined to communicate.",
    "Sign language is the song of hands and the dance of thoughts.",
    "The world speaks in many ways; we just need to listen.",
    "Challenges are not barriers, but opportunities for innovation.",
  ];

  @override
  void initState() {
    super.initState();
    _loadPreferences();
    _setRandomQuote();
            _adManager.loadAd();
  }

  void _setRandomQuote() {
    final random = Random();
    setState(() {
      _currentQuote = _inspirationalQuotes[random.nextInt(_inspirationalQuotes.length)];
    });
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _usernameController.text = prefs.getString('username') ?? '';
      _aiPersonalizationController.text = prefs.getString('ai_personalization') ?? '';
    });
  }

  Future<void> _savePreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('username', _usernameController.text.trim());
    await prefs.setString('ai_personalization', _aiPersonalizationController.text.trim());
              _adManager.showAd();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Settings saved'),
        backgroundColor: const Color(0xFF5B61D9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _aiPersonalizationController.dispose();
    _usernameFocus.dispose();
    _aiPersonalizationFocus.dispose();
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
          'AI Personalization',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Banner with Logo
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF5B61D9), Color(0xFF3A40B5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF5B61D9).withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/images/logo/logo.png',
                        width: 40,
                        height: 40,
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.record_voice_over,
                            color: Color(0xFF5B61D9),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Myvoi',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'by Linkara Access',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Voice your thoughts without limits',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Inspirational Quote Card
            GestureDetector(
              onTap: _setRandomQuote,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF5B61D9).withOpacity(0.2),
                  ),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.format_quote_rounded,
                      color: Color(0xFF5B61D9),
                      size: 28,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _currentQuote,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontStyle: FontStyle.italic,
                        color: Color(0xFF333333),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Tap for a new quote',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF5B61D9),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Username Input
            Semantics(
              label: 'Enter your username',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      'Username',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF333333),
                      ),
                    ),
                  ),
                  TextField(
                    controller: _usernameController,
                    focusNode: _usernameFocus,
                    decoration: InputDecoration(
                      hintText: 'Enter your name...',
                      hintStyle: const TextStyle(color: Color(0xFF666666)),
                      filled: true,
                      fillColor: const Color(0xFFF5F7FF),
                      prefixIcon: const Icon(
                        Icons.person_outline_rounded,
                        color: Color(0xFF5B61D9),
                      ),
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
                ],
              ),
            ),
            const SizedBox(height: 24),

            // AI Personalization Input
            Semantics(
              label: 'Enter AI personalization preferences, such as tone or story',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      'Personalization Preferences',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF333333),
                      ),
                    ),
                  ),
                  TextField(
                    controller: _aiPersonalizationController,
                    focusNode: _aiPersonalizationFocus,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'Example: Relaxed tone, adventure stories...',
                      hintStyle: const TextStyle(color: Color(0xFF666666)),
                      filled: true,
                      fillColor: const Color(0xFFF5F7FF),
                      prefixIcon: const Padding(
                        padding: EdgeInsets.only(left: 12, top: 12),
                        child: Icon(
                          Icons.settings_voice_rounded,
                          color: Color(0xFF5B61D9),
                        ),
                      ),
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
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Save Button
            Semantics(
              label: 'Save button, click to save username and AI personalization',
              child: ElevatedButton(
                onPressed: _savePreferences,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5B61D9),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                  shadowColor: const Color(0xFF5B61D9).withOpacity(0.3),
                  minimumSize: const Size(double.infinity, 48),
                ),
                child: const Text(
                  'Save Preferences',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
             Semantics(
              label: 'Save button, click to save username and AI personalization',
              child: ElevatedButton(
                onPressed: (){
                  
                            _adManager.showAd();
                             Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SettingsScreen()
          ),
        );},
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5B61D9),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                  shadowColor: const Color(0xFF5B61D9).withOpacity(0.3),
                  minimumSize: const Size(double.infinity, 48),
                ),
                child: const Text(
                  'TTS Setting',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
   
            const SizedBox(height: 32),
             Semantics(
              label: 'Save button, click to save username and AI personalization',
              child: ElevatedButton(
                onPressed: (){
                  
                            _adManager.showAd();
                             Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SettingStt()
          ),
        );},
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5B61D9),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                  shadowColor: const Color(0xFF5B61D9).withOpacity(0.3),
                  minimumSize: const Size(double.infinity, 48),
                ),
                child: const Text(
                  'STT Setting',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Features section
            const Text(
              'Myvoi Features',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 16),
            
            // Feature cards
            Column(
              children: [
                _buildFeatureCard(
                  icon: Icons.record_voice_over_rounded,
                  title: 'Voice to Text Conversion',
                  description: 'Convert voice to text for easier communication',
                ),
                const SizedBox(height: 12),
                _buildFeatureCard(
                  icon: Icons.message_rounded,
                  title: 'AI Communication Quick Assistant',
                  description: 'AI assistant to support daily conversations from Contextual',
                ),
                   const SizedBox(height: 12),
                _buildFeatureCard(
                  icon: Icons.message_rounded,
                  title: 'AI Word Suggestion',
                  description: 'AI assistant to support daily conversations',
                ),
                   const SizedBox(height: 12),
                _buildFeatureCard(
                  icon: Icons.camera,
                  title: 'AI Photo To word',
                  description: 'AI assistant to suggestion from photo',
                ),
                   _buildFeatureCard(
                  icon: Icons.edit,
                  title: 'Custom Word',
                  description: 'Your custom Word',
                ),
              ],
            ),
            const SizedBox(height: 32),

            // About and Help Cards
            Row(
              children: [
                Expanded(
                  child: _buildCard(
                    icon: Icons.info_outline_rounded,
                    title: 'About',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AboutPage()),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildCard(
                    icon: Icons.help_outline_rounded,
                    title: 'Help',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const HelpPage()),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Made in Indonesia badge
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE3E3E3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.flag_rounded,
                      color: Color(0xFFFF0000), // Red color for Indonesian flag
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Made with ❤️ in Indonesia',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF333333),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
           bottomNavigationBar: Container(child: BannerAdWidget()),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE3E3E3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF5B61D9).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF5B61D9),
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF333333),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF666666),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Semantics(
      label: '$title card, click to open $title page',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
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
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF5B61D9).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFF5B61D9),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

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
          'About',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // App Logo
            Center(
              child: Column(
                children: [
                  Image.asset(
                    'assets/images/logo/logo.png',
                    width: 80,
                    height: 80,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 80,
                      height: 80,
                      decoration: const BoxDecoration(
                        color: Color(0xFF5B61D9),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.record_voice_over,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Myvoi',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF333333),
                    ),
                  ),
                  const Text(
                    'by Linkara Access',
                    style: TextStyle(
                      fontSize: 16,
                      color: Color(0xFF666666),
                    ),
                  ),
                  const Text(
                    'Version 1.0.0',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF999999),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            
            // App Description
            Semantics(
              label: 'Information about the application',
              child: const Text(
                'About Myvoi',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Semantics(
              label: 'Description of the Myvoi application',
              child: const Text(
                'Myvoi is an innovative application designed to assist users with hearing and speech impairments in communicating effectively. The app uses advanced AI technology to translate sign language into text and voice, as well as convert voice into text to make communication easier and more inclusive.',
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF666666),
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 24),
            
            // Mission
            const Text(
              'Our Mission',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Our mission is to make the world more inclusive by removing communication barriers. We believe that everyone has the right to be heard and understood, regardless of their physical abilities.',
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFF666666),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            
            // Company Info
            const Text(
              'About Linkara Access',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Linkara Access is an Indonesian technology company focused on developing accessibility solutions. Our team consists of dedicated experts committed to creating inclusive technology that enhances the quality of life for individuals with special needs.',
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFF666666),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),
            
            // Social Media section
            const Text(
              'Follow Us',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildSocialButton(Icons.camera_alt, 'Instagram', '@accessbylinkara')
              ],
            ),
            const SizedBox(height: 32),
            
            // Made in Indonesia badge
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE3E3E3)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.flag_rounded,
                      color: Color(0xFFFF0000), // Red color for Indonesian flag
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Made with ❤️ in Indonesia',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF333333),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
            bottomNavigationBar: Container(child: BannerAdWidget()),
    );
  }
  
  Widget _buildSocialButton(IconData icon, String platform, String handle) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      margin: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF5B61D9),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5B61D9).withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            handle,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}


class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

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
          tooltip: 'Back',
        ),
        title: Text(
          'Help',
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF333333),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Help title
            Semantics(
              label: 'Application help information',
              child: Text(
                'Myvoi Help Center',
                style: GoogleFonts.inter(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF333333),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Contact info
            Text(
              'Contact Us',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 12),
            Semantics(
              label: 'Help and contact description',
              child: Text(
                'For assistance, reach out via email at linkaraaccess@gmail.com or message us at the phone number below.',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  color: const Color(0xFF666666),
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // FAQ Section
            Text(
              'Frequently Asked Questions (FAQ)',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 16),
            _buildFaqItem(
              question: 'What is the Myvoi app?',
              answer: 'Myvoi is an AI-powered communication app designed to assist users, especially those with speech impairments, using features like speech-to-text, text-to-speech, photo-to-phrase conversion, and a customizable phrase library.',
            ),
            _buildFaqItem(
              question: 'How do I select a language for the app?',
              answer: 'Go to the Language Selection screen from the main menu, choose your preferred language from the list, and save to apply it to text-to-speech output.',
            ),
            _buildFaqItem(
              question: 'Can I customize the text-to-speech voice?',
              answer: 'Yes, in the TTS Settings, adjust the speech rate, pitch, and select a voice. Save your settings to apply them to all spoken output.',
            ),
            _buildFaqItem(
              question: 'How do I test my TTS settings?',
              answer: 'In the TTS Settings, tap the "Test TTS" button to hear a sample of your customized speech rate, pitch, and voice settings.',
            ),
            _buildFaqItem(
              question: 'How does the speech-to-text feature work?',
              answer: 'Tap the microphone button in the Sentence Builder or Library page, speak clearly, and the app will convert your speech to text in real-time.',
            ),
            _buildFaqItem(
              question: 'Can I type my own messages?',
              answer: 'Yes, in the Sentence Builder, tap the "Write" button, type your message, and press "Speak" to hear it spoken with your TTS settings.',
            ),
            _buildFaqItem(
              question: 'What are predefined phrases, and how do I use them?',
              answer: 'Predefined phrases are common expressions in the Sentence Builder. Tap a phrase to display and speak it using text-to-speech.',
            ),
            _buildFaqItem(
              question: 'How do I convert a photo to words or phrases?',
              answer: 'Capture or upload a photo in the app, and the AI will analyze it to generate short words or phrases describing the objects in the image.',
            ),
            _buildFaqItem(
              question: 'Can I speak the words generated from photos?',
              answer: 'Yes, tap the AI-generated words or phrases from a photo in the Sentence Builder to have them spoken aloud using your TTS settings.',
            ),
            _buildFaqItem(
              question: 'How do I save phrases to my library?',
              answer: 'In the Library page, type or speak a phrase, then tap "Save" to add it to your library for quick access later.',
            ),
            _buildFaqItem(
              question: 'How do I manage my saved phrases?',
              answer: 'In the Library page, view your saved phrases, tap to speak them, or use the delete icon to remove unwanted phrases.',
            ),
            _buildFaqItem(
              question: 'Can I search for phrases in my library?',
              answer: 'Yes, use the search bar in the Library page to quickly find specific saved phrases by typing keywords.',
            ),
            _buildFaqItem(
              question: 'What is Quick AI Communication?',
              answer: 'Describe a situation (e.g., "At a restaurant") in the app, and the AI will generate response buttons you can tap to speak instantly.',
            ),
            _buildFaqItem(
              question: 'How do AI-generated responses work?',
              answer: 'After using speech-to-text, the app suggests AI-generated responses. Tap one to display and speak it for faster communication.',
            ),
            _buildFaqItem(
              question: 'Can I personalize the AI’s tone?',
              answer: 'Yes, in the AI Personalization settings, adjust the tone and style to match your communication preferences.',
            ),
            _buildFaqItem(
              question: 'How do I share audio files with Myvoi?',
              answer: 'Use the share option in another app to send audio files to Myvoi, where the AI will transcribe or describe them for you.',
            ),
            _buildFaqItem(
              question: 'Does Myvoi work offline?',
              answer: 'Some features like saved phrases and TTS work offline, but AI-driven features like photo-to-phrase or Quick AI Communication require an internet connection.',
            ),
            _buildFaqItem(
              question: 'Which languages does Myvoi support?',
              answer: 'Myvoi supports English, Indonesian, and other languages for TTS. Check the Language Selection screen for the full list.',
            ),
            _buildFaqItem(
              question: 'What should I do if speech-to-text doesn’t work?',
              answer: 'Ensure your microphone is enabled, check your internet connection, and try again. Contact support if the issue persists.',
            ),
            _buildFaqItem(
              question: 'How do I get help if I encounter issues?',
              answer: 'Contact us via email at linkaraaccess@gmail.com or message us at 089514823933. Check this FAQ or the Tutorial page for guidance.',
            ),

            const SizedBox(height: 24),

            // Support section
            Text(
              'Additional Support',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildSupportCard(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'WhatsApp',
                    description: '089514823933',
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildSupportCard(
                    icon: Icons.email_rounded,
                    title: 'Email',
                    description: 'linkaraaccess@gmail.com',
                  ),
                ),
              ],
            ),

            // Inspirational message
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 24),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF5B61D9), Color(0xFF3A40B5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF5B61D9).withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    '"With Myvoi, We Voice a World Without Limits"',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      fontStyle: FontStyle.italic,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Linkara Access is dedicated to innovating inclusive communication tools for all.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: Colors.white70,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildFaqItem({required String question, required String answer}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE3E3E3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ExpansionTile(
        title: Text(
          question,
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF333333),
          ),
        ),
        iconColor: const Color(0xFF5B61D9),
        collapsedIconColor: const Color(0xFF666666),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              answer,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: const Color(0xFF666666),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupportCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE3E3E3)),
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
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF5B61D9).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF5B61D9),
              size: 24,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: const Color(0xFF666666),
            ),
          ),
        ],
      ),
    );
  }
}
