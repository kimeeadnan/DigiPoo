import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:cloud_firestore/cloud_firestore.dart'; // 💡 Import Firestore
import 'package:digipoo/screen/main/main_navigator.dart';
import 'package:digipoo/screen/auth/register_page.dart';
import 'package:digipoo/screen/auth/username_setup_page.dart';
import 'dart:ui' as ui; // Needed for ImageFilter
import 'package:firebase_auth/firebase_auth.dart';
import 'package:digipoo/utils/ui_utils.dart'; // 💡 ADDED IMPORT

// 💡 IMPORTANT: Replace this placeholder with your actual cat image URL
// const String catImageUrl =
//    'https://vetmed.tamu.edu/news/wp-content/uploads/sites/9/2023/10/AdobeStock_542062433.jpeg';

// 💡 REMOVED DUPLICATE UiUtils CLASS

// ==================== LOGIN PAGE ====================
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false; // Added _isLoading state

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // 💡 Google Sign-In Method
  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      // 💡 Force Account Selection by signing out locally first
      final GoogleSignIn googleSignIn = GoogleSignIn();
      await googleSignIn.signOut(); 

      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        setState(() => _isLoading = false);
        return; // User canceled
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential = await FirebaseAuth.instance
          .signInWithCredential(credential);

      if (mounted) {
        if (userCredential.additionalUserInfo?.isNewUser ?? false) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const UsernameSetupPage(),
            ),
          );
        } else {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const MainNavigator(),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        UiUtils.showPopup(context, "Google Sign-In failed: $e", isError: true);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 💡 NEW: Function to handle Firebase Sign-In
  Future<void> _signIn() async {
    // You can optionally show a loading indicator here (e.g., setState to show a spinner)

    try {
      String input = _emailController.text.trim();
      String email = input;

      // 💡 Check if input is username (doesn't contain @)
      if (!input.contains('@')) {
        setState(() => _isLoading = true); // Show loading while searching
        final querySnapshot = await FirebaseFirestore.instance
            .collection('users')
            .where('username', isEqualTo: input)
            .limit(1)
            .get();

        if (querySnapshot.docs.isEmpty) {
          if (mounted) {
             ScaffoldMessenger.of(context).showSnackBar(
               const SnackBar(content: Text('Username not found.')),
             );
             setState(() => _isLoading = false);
          }
          return;
        }

        email = querySnapshot.docs.first.data()['email'];
      }

      // 1. Call the Firebase sign-in method
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: _passwordController.text.trim(),
      );

      // 2. SUCCESS: If sign-in is successful, navigate to the main screen
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => const MainNavigator(), // Your main app screen
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      // 3. ERROR: Handle specific Firebase errors (e.g., wrong password)
      String message = 'An unknown authentication error occurred.';
      if (e.code == 'user-not-found') {
        message = 'No user found for that email.';
      } else if (e.code == 'wrong-password') {
        message = 'Wrong password provided for that user.';
      } else if (e.code == 'invalid-email') {
        message = 'The email address is not valid.';
      }

      // Show the error message to the user using a Snackbar
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      // 4. General error handling
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('An unexpected error occurred: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 💡 STACK: Used to place the image behind the content
      body: Stack(
        children: [
          // 1. Background Image Layer
          Positioned.fill(child: Image.asset('assets/images/auth_bg.jpg', fit: BoxFit.cover)),

          // 2. BLUR AND SEMI-TRANSPARENT OVERLAY (REPLACED CODE)
          ClipRRect(
            // ClipRRect prevents the blur from bleeding outside the screen bounds
            child: BackdropFilter(
              // Applying the blur filter
              filter: ui.ImageFilter.blur(
                sigmaX: 7.0,
                sigmaY: 7.0,
              ), // Adjust sigmaX/sigmaY for intensity
              child: Container(
                // This is your semi-transparent color overlay
                color: const Color.fromARGB(
                  100, // Increased alpha/opacity slightly for better reading (was 84)
                  201,
                  198,
                  198,
                ),
              ),
            ),
          ),

          // 3. Content Layer (Your scrollable forms and widgets)
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 10),

                  // DigipPoo Logo/Icon (SVG)
                  SvgPicture.asset(
                    'assets/icon/app_icon.svg',
                    width: 150,
                    height: 150,
                  ),
                  const SizedBox(height: 30),

                  // DigipPoo Text (Bold and black)
                  Text(
                    'DigiPoo',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(255, 38, 34, 34),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Slogan Text (White/light grey for contrast against the dark overlay)
                  const Text(
                    'Monitor Your Cat\'s Health',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: Color.fromARGB(179, 0, 0, 0),
                    ),
                  ),
                  const SizedBox(height: 60),

                  // 💡 EMAIL FIELD (Wrapper for transparency)
                  Opacity(
                    opacity: 0.6, // Adjust this value (0.85 means 85% opaque)
                    child: TextField(
                      controller: _emailController,
                      decoration: InputDecoration(
                        labelText: 'Email or Username',
                        prefixIcon: const Icon(Icons.email_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: const Color.fromARGB(
                          253,
                          245,
                          243,
                          243,
                        ), // Input field background is white
                      ),
                      keyboardType: TextInputType.emailAddress,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 💡 PASSWORD FIELD (Wrapper for transparency)
                  Opacity(
                    opacity: 0.6, // Adjust this value
                    child: TextField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor:
                            Colors.white, // Input field background is white
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Forgot Password Button
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {},
                      child: const Text(
                        'Forgot Password?',
                        style: TextStyle(color: Color.fromARGB(255, 9, 9, 9)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Login Button (Uses the light purple theme from main.dart)
                  ElevatedButton(
                    onPressed:
                        _signIn, // <--- REPLACED: Calls the Firebase sign-in function
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Login',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 💡 GOOGLE SIGN-IN BUTTON
                  ElevatedButton.icon(
                    onPressed: _signInWithGoogle,
                    icon: const Icon(Icons.login, color: Colors.black87), // Generic icon for now
                    label: const Text(
                      'Log in with Google',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black87,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),

                  // Register Link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Don\'t have an account? ',
                        style: TextStyle(
                          color: Color.fromARGB(255, 12, 12, 12),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          // Navigate to the register screen
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => RegisterPage(),
                            ),
                          );
                        },
                        child: Text(
                          'Register',
                          // Uses the light purple theme color for the text link
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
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
