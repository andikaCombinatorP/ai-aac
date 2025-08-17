
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quicktalk/ads.dart';
import 'package:quicktalk/language.dart';
import 'package:quicktalk/suggestion.dart';

void main() {
  runApp(MyvoiApp());
}

class MyvoiApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Myvoi',
      theme: ThemeData(
        primaryColor: Color(0xFF5B61D9),
        scaffoldBackgroundColor: Colors.white,
        textTheme: GoogleFonts.poppinsTextTheme(),
      ),
      home: HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {


  @override
  State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
        final InterstitialAdManager _adManager = InterstitialAdManager();
    @override
  void initState() {
    super.initState();

        _adManager.loadAd();
  }
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with logo and app name
              Container(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Row(
                  children: [
                    Container(
                      height: 52,
                      width: 52,
                      decoration: BoxDecoration(
                        color: Color(0xFF5B61D9),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.mic_none_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                    SizedBox(width: 16),
                    Text(
                      'Myvoi',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF333333),
                      ),
                    ),
                  ],
                ),
              ),
              
              // Headline section
              Container(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Unlimited Communication',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF333333),
                      ),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Smart and easy-to-use communication solution for the deaf and speech-impaired.Powered by AI',
                      style: TextStyle(
                        fontSize: 16,
                        color: Color(0xFF666666),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Illustration
              Container(
                padding: EdgeInsets.symmetric(vertical: 32),
                width: double.infinity,
                child: Image.asset(
                  'assets/images/logo/A.png',
                  height: 280,
                ),
              ),
              
              // Main features section
              Container(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Main Features',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF333333),
                      ),
                    ),
                    SizedBox(height: 24),
                    
                    // Feature cards - can be scrolled horizontally
                    Container(
                      height: 180,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                            _buildFeatureCard(
                            context,
                            icon: Icons.chat_bubble_outline,
                            title: 'Quick',
                            description: 'AI creates relevant communication options based on situational context',
                            route: '/quick_chat',
                            color: Color(0xFFFF6B6B),
                          ),
                          _buildFeatureCard(
                            context,
                            icon: Icons.record_voice_over,
                            title: 'Voice to Text',
                            description: 'Convert voice to text for easier conversation understanding',
                            route: '/voice_to_text',
                            color: Color(0xFF4ECDC4),
                          ),
                        
                          _buildFeatureCard(
                            context,
                            icon: Icons.storage,
                            title: 'Word Suggestion',
                            description: 'AI creates relevant phrases based on situational context',
                            route: '/suggestion',
                            color: Color.fromARGB(255, 107, 181, 255),
                          ),
                           _buildFeatureCard(
              context,
              icon: Icons.camera,
              title: 'Photo To Word',
              description: 'Capture a photo of an object then AI makes a word from that object',
              route: '/photo',
              color: Color.fromARGB(255, 255, 107, 245),
            ),
             SizedBox(height: 16),
            
            _buildFeatureCard(
              context,
              icon: Icons.edit,
              title: 'Custom Word',
              description: 'Your Custom Word',
              route: '/custom',
              color: Color.fromARGB(255, 107, 230, 255),
            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              SizedBox(height: 32),
              
              // Tutorial section
              Container(
                margin: EdgeInsets.symmetric(horizontal: 24),
                padding: EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Color(0xFFF5F7FF),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.play_circle_outline,
                          color: Color(0xFF5B61D9),
                          size: 28,
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Brief Tutorial',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF333333),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Learn how to use Myvoi for more effective communication',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF666666),
                      ),
                    ),
                    SizedBox(height: 16),
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => TutorialPage()),
                        );
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Color(0xFF5B61D9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            'Start Tutorial',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              SizedBox(height: 32),
               Container(
                margin: EdgeInsets.symmetric(horizontal: 24),
                padding: EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Color(0xFFF5F7FF),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.library_books,
                          color: Color(0xFF5B61D9),
                          size: 28,
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Word Library',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF333333),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Your Saved Word And Phrase',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF666666),
                      ),
                    ),
                    SizedBox(height: 16),
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) =>LibraryPage()),
                        );
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Color(0xFF5B61D9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            'Library',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
                SizedBox(height: 32),
               Container(
                margin: EdgeInsets.symmetric(horizontal: 24),
                padding: EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Color(0xFFF5F7FF),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.language,
                          color: Color(0xFF5B61D9),
                          size: 28,
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Language Response Of AI',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF333333),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Chose AI Response Language',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF666666),
                      ),
                    ),
                    SizedBox(height: 16),
                    InkWell(
                      onTap: () {
                                    _adManager.showAd();
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) =>ChooseLanguageScreen()),
                        );
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Color(0xFF5B61D9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            'Choose Language',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Start using app button
              Container(
                margin: EdgeInsets.symmetric(horizontal: 24),
                child: InkWell(
                  onTap: () {
                    // Navigate to feature selection page
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => FeatureSelectionPage()),
                    );
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Color(0xFF5B61D9),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0xFF5B61D9).withOpacity(0.3),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        'Start Communication',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              
              // Credit section
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: 24),
                margin: EdgeInsets.only(top: 32),
                child: Center(
                  child: Text(
                    'Made with ♥ by LinkaraAccess,Powered Oairon digital',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF999999),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
            bottomNavigationBar: Container(child: BannerAdWidget()),
    );
  }
  
  Widget _buildFeatureCard(BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
    required String route,
    required Color color,
  }) {
    return Container(
      width: 200,
      margin: EdgeInsets.only(right: 16),
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          Navigator.pushNamed(context, route);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: color,
                size: 24,
              ),
            ),
            SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
            SizedBox(height: 8),
            Text(
              description,
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF666666),
                height: 1.4,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// Feature Selection Page
class FeatureSelectionPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Select Feature',
          style: TextStyle(
            color: Color(0xFF333333),
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Color(0xFF333333)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'What do you want to do today?',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Choose one of the features below to start communication',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF666666),
              ),
            ),
            SizedBox(height: 32),
         
            
            _buildBigFeatureCard(
              context,
              icon: Icons.chat_bubble_outline,
              title: 'Quick Communication',
              description: 'Enter the situational context and get relevant quick response buttons with text-to-speech',
              route: '/quick_chat',
              color: Color(0xFFFF6B6B),
            ),
                SizedBox(height: 16),
            // Feature big cards
            _buildBigFeatureCard(
              context,
              icon: Icons.record_voice_over,
              title: 'Voice to Text',
              description: 'Record your conversation partners voice and convert it to text so you can read the conversation',
              route: '/voice_to_text',
              color: Color(0xFF4ECDC4),
            ),
            
           

            SizedBox(height: 16),
            
            _buildBigFeatureCard(
              context,
              icon: Icons.chat_bubble_outline,
              title: 'Suggestion',
              description: 'Enter the situational context and get relevant quick response buttons with text-to-speech',
              route: '/suggestion',
              color: Color(0xFFFF6B6B),
            ),
                    SizedBox(height: 16),
            
            _buildBigFeatureCard(
              context,
              icon: Icons.camera,
              title: 'Photo To Word',
              description: 'Capture a photo of an object then AI makes a word from that object',
              route: '/photo',
              color: Color.fromARGB(255, 255, 107, 245),
            ),
             SizedBox(height: 16),
            
            _buildBigFeatureCard(
              context,
              icon: Icons.edit,
              title: 'Custom Word',
              description: 'Your Custom Word',
              route: '/custom',
              color: Color.fromARGB(255, 107, 230, 255),
            ),
            Spacer(),
            
            Container(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => TutorialPage()),
                  );
                },
                style: ElevatedButton.styleFrom(
                  foregroundColor: Color(0xFF5B61D9), backgroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Color(0xFF5B61D9)),
                  ),
                ),
                child: Text(
                  'Learn the Tutorial First',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
            bottomNavigationBar: Container(child: BannerAdWidget()),
    );
  }
  
  Widget _buildBigFeatureCard(BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
    required String route,
    required Color color,
  }) {
    return InkWell(
      onTap: () {
        Navigator.pushNamed(context, route);
      },
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                icon,
                color: color,
                size: 32,
              ),
            ),
            SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF333333),
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF666666),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: color,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}


class TutorialPage extends StatefulWidget {
  const TutorialPage({super.key});

  @override
  _TutorialPageState createState() => _TutorialPageState();
}

class _TutorialPageState extends State<TutorialPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, dynamic>> _tutorials = [
    {
      'title': 'Welcome to Myvoi',
      'description': 'An AI-powered app designed to enhance communication, especially for those with speech impairments, with intuitive features.',
      'icon': Icons.waving_hand_rounded,
    },
    {
      'title': 'Select Your Language',
      'description': 'Choose from a variety of languages to tailor the app’s text-to-speech output to your needs.',
      'icon': Icons.language_rounded,
    },
    {
      'title': 'Customize Text-to-Speech',
      'description': 'Fine-tune speech rate, pitch, and voice in the TTS settings for a personalized speaking experience.',
      'icon': Icons.tune_rounded,
    },
    {
      'title': 'Test Your TTS Settings',
      'description': 'Use the "Test TTS" button to preview your customized speech settings before using them.',
      'icon': Icons.play_circle_rounded,
    },
    {
      'title': 'Voice to Text',
      'description': 'Speak into the microphone to convert your words into text instantly, ideal for quick communication.',
      'icon': Icons.mic_rounded,
    },
    {
      'title': 'Type Custom Messages',
      'description': 'Write your own messages and tap "Speak" to hear them spoken aloud with your TTS settings.',
      'icon': Icons.edit_rounded,
    },
    {
      'title': 'Select Predefined Phrases',
      'description': 'Choose from a list of pre-generated phrases or questions to communicate common ideas quickly.',
      'icon': Icons.chat_bubble_rounded,
    },
    {
      'title': 'Text-to-Speech Output',
      'description': 'Tap a phrase or message, and the app will speak it using your customized voice settings.',
      'icon': Icons.volume_up_rounded,
    },
    {
      'title': 'Photo to Words or Phrases',
      'description': 'Capture a photo, and the AI will generate short words or phrases describing the objects in the image.',
      'icon': Icons.camera_alt_rounded,
    },
    {
      'title': 'Speak Image Descriptions',
      'description': 'Tap AI-generated words or phrases from photos to have them spoken aloud for easy communication.',
      'icon': Icons.image_rounded,
    },
    {
      'title': 'Save to Your Library',
      'description': 'Save frequently used phrases or words to your library by typing or speaking and tapping "Save".',
      'icon': Icons.bookmark_rounded,
    },
    {
      'title': 'Manage Your Library',
      'description': 'Search, speak, or delete saved phrases in the Library to keep your responses organized.',
      'icon': Icons.library_books_rounded,
    },
    {
      'title': 'Search Your Library',
      'description': 'Quickly find saved phrases by typing in the search bar to access them instantly.',
      'icon': Icons.search_rounded,
    },
    {
      'title': 'Quick AI Communication',
      'description': 'Describe a situation (e.g., "At a restaurant") to get AI-generated response buttons for instant speech.',
      'icon': Icons.smart_toy_rounded,
    },
    {
      'title': 'AI-Generated Responses',
      'description': 'Select from AI-suggested responses after voice input to speed up communication.',
      'icon': Icons.reply_rounded,
    },
    {
      'title': 'Personalize AI Tone',
      'description': 'Adjust the AI’s tone and style to match your communication preferences.',
      'icon': Icons.person_rounded,
    },
    {
      'title': 'Share Audio Files',
      'description': 'Import audio from other apps, and Myvoi’s AI will transcribe or describe it for communication.',
      'icon': Icons.share_rounded,
    },
    {
      'title': 'Ready to Communicate!',
      'description': 'With Myvoi’s robust features, you’re ready to communicate confidently in any situation.',
      'icon': Icons.check_circle_rounded,
    },
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: Semantics(
                      label: 'Skip tutorial',
                      child: Text(
                        'Skip',
                        style: GoogleFonts.inter(
                          color: const Color(0xFF666666),
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: List.generate(
                      _tutorials.length,
                      (index) => Semantics(
                        label: 'Page ${index + 1} of ${_tutorials.length}',
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          height: 8,
                          width: _currentPage == index ? 24 : 8,
                          decoration: BoxDecoration(
                            color: _currentPage == index
                                ? const Color(0xFF5B61D9)
                                : const Color(0xFFDDDDDD),
                            borderRadius: BorderRadius.circular(4),
                            boxShadow: [
                              if (_currentPage == index)
                                BoxShadow(
                                  color: const Color(0xFF5B61D9).withOpacity(0.3),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                itemCount: _tutorials.length,
                itemBuilder: (context, index) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          height: 200,
                          width: 200,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F7FF),
                            borderRadius: BorderRadius.circular(100),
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
                          child: Icon(
                            _tutorials[index]['icon'],
                            size: 100,
                            color: const Color(0xFF5B61D9),
                          ),
                        ),
                        const SizedBox(height: 40),
                        Text(
                          _tutorials[index]['title'],
                          style: GoogleFonts.inter(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF333333),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _tutorials[index]['description'],
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            color: const Color(0xFF666666),
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _currentPage > 0
                      ? InkWell(
                          onTap: () {
                            _pageController.previousPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            );
                          },
                          child: Semantics(
                            label: 'Previous page',
                            child: Container(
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
                              child: const Icon(
                                Icons.arrow_back_rounded,
                                color: Color(0xFF5B61D9),
                              ),
                            ),
                          ),
                        )
                      : const SizedBox(width: 50),
                  InkWell(
                    onTap: () {
                      if (_currentPage < _tutorials.length - 1) {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      } else {
                        Navigator.pop(context); // Replace with actual navigation to main app page
                      }
                    },
                    child: Semantics(
                      label: _currentPage < _tutorials.length - 1 ? 'Next page' : 'Get started',
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF5B61D9),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF5B61D9).withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          _currentPage < _tutorials.length - 1 ? 'Next' : 'Get Started',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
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

            bottomNavigationBar: Container(child: BannerAdWidget()),
    );
  }
}