import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:digipoo/screen/auth/login_page.dart';
import 'package:digipoo/screen/main/main_navigator.dart';
import 'package:google_fonts/google_fonts.dart'; // 💡 Import Fonts

import 'package:shared_preferences/shared_preferences.dart';
import 'package:digipoo/screen/intro/onboarding_page.dart'; // 💡 Import Onboarding

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool? _seenOnboarding;

  @override
  void initState() {
    super.initState();
    _checkOnboarding();
  }

  Future<void> _checkOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    bool seen = prefs.getBool('seenOnboarding') ?? false;
    final user = FirebaseAuth.instance.currentUser;

    // 💡 If user is already logged in, they are "existing". Skip onboarding.
    if (user != null) {
      seen = true;
      await prefs.setBool('seenOnboarding', true);
    }

    if (mounted) {
      setState(() {
        _seenOnboarding = seen;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show empty/loader while checking prefs
    if (_seenOnboarding == null) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(backgroundColor: Color(0xFFF4F3EA)),
      );
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'DigiPoo',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF4F3EA), // 60% Background
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFB7D532), // 10% Primary
          primary: const Color(0xFFB7D532),
          secondary: const Color(0xFF9A8C98), // 30% Secondary
          surface: const Color(0xFFF4F3EA),
          onSurface: const Color(0xFF333D51), // Text Color
        ),
        // 💡 Apply Inter Font with Custom Text Color
        textTheme: GoogleFonts.interTextTheme().apply(
          bodyColor: const Color(0xFF333D51),
          displayColor: const Color(0xFF333D51),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF4F3EA),
          foregroundColor: Color(0xFF333D51),
          elevation: 0,
        ),
      ),
      // 💡 ROUTING LOGIC
      home: _seenOnboarding! ? const AuthWrapper() : const OnboardingPage(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasData && snapshot.data != null) {
          // 💡 FIXED: Return MainNavigator to keep the navbar visible
          return const MainNavigator();
        }
        return const LoginPage();
      },
    );
  }
}
