import 'package:flutter/material.dart';

// The import path to your first screen
import 'screen/auth/login_page.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart'; // This file was created by flutterfire configure

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  //initialise firebase app
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const DigipPooApp());
}

class DigipPooApp extends StatelessWidget {
  const DigipPooApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DigipPoo',

      // --- Global Theme Definition ---
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          // 💡 NEW LIGHT PURPLE COLOR (Used for buttons, app icon, etc.)
          seedColor: Colors.white,
          brightness: Brightness.light,
          primary: const Color(0xFF000000),
        ),
        useMaterial3: true,

        // Customizing the AppBar globally
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
          // Ensure app bar text is black for light backgrounds
          titleTextStyle: TextStyle(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        // Customizing the Login/Register buttons globally
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            // Uses the new light purple color
            backgroundColor: const Color.fromARGB(255, 8, 8, 8),
            // Ensures button text is white for contrast
            foregroundColor: Colors.white,
          ),
        ),
      ),

      // --- App Entry Point ---
      home: const LoginPage(),

      // Hides the debug banner
      debugShowCheckedModeBanner: false,
    );
  }
}
