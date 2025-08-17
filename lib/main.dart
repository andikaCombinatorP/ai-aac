// main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:quicktalk/audio.dart';
import 'package:quicktalk/home.dart';
import 'package:quicktalk/personalized.dart';
import 'package:quicktalk/photo.dart';
import 'package:quicktalk/quicktalk.dart';

import 'package:quicktalk/sharinginten.dart';
import 'package:quicktalk/suggestion.dart';
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  await MobileAds.instance.initialize();
  await dotenv.load(fileName: '.env');
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
  
    return MaterialApp(
      title: 'Bottom Navigation Demo',
      debugShowCheckedModeBanner: false,
          theme: ThemeData(
        primaryColor: Color(0xFF5B61D9),
        
        scaffoldBackgroundColor: Colors.white,
        textTheme: GoogleFonts.poppinsTextTheme(),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => UniversalShareHandler(),
        '/voice_to_text': (context) => AudioDescriber(),
        '/quick_chat': (context) => MainQuick(),
                '/suggestion': (context) => InputPage(),
                        '/custom': (context) => CustomTab(),
                '/photo': (context) => CameraScreen(),
      },
 
    );
  }
}
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  final PageController _pageController = PageController();

  static final List<Widget> _pages = <Widget>[
    HomePage(),
    const PersonalizedPage(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(), // Prevent swipe to change pages
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: [
          BottomNavigationBarItem(
            icon: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: EdgeInsets.all(_selectedIndex == 0 ? 8.0 : 0),
              decoration: BoxDecoration(
                color: _selectedIndex == 0
                    ? const Color(0xFF5B61D9).withOpacity(0.1)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.home_rounded,
                size: _selectedIndex == 0 ? 28 : 24,
              ),
            ),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: EdgeInsets.all(_selectedIndex == 1 ? 8.0 : 0),
              decoration: BoxDecoration(
                color: _selectedIndex == 1
                    ? const Color(0xFF5B61D9).withOpacity(0.1)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.person_rounded,
                size: _selectedIndex == 1 ? 28 : 24,
              ),
            ),
            label: 'Personalized',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: const Color(0xFF5B61D9),
        unselectedItemColor: const Color(0xFF666666),
        backgroundColor: Colors.white,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: GoogleFonts.inter(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        unselectedLabelStyle: GoogleFonts.inter(
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
        elevation: 10,
        onTap: _onItemTapped,
      ),
    );
  }
}



// personalized_page.dart

