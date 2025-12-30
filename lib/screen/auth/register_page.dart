import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart'; // 💡 Import Firestore
import 'package:digipoo/screen/main/main_navigator.dart';
import 'package:digipoo/screen/auth/username_setup_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:digipoo/screen/auth/login_page.dart'; // For Login Navigation
import 'package:digipoo/utils/ui_utils.dart'; // 💡 Import UiUtils
import 'package:flutter_svg/flutter_svg.dart';


class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _fullNameController = TextEditingController(); // 💡 Renamed to match usage
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;

  // 💡 Google Sign-In Method
  Future<void> _signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) return;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential = await FirebaseAuth.instance
          .signInWithCredential(credential);

      if (mounted) {
        if (userCredential.additionalUserInfo?.isNewUser ?? false) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const UsernameSetupPage()),
            (route) => false,
          );
        } else {
          // Navigate to Main Screen and remove all previous routes
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const MainNavigator()),
            (Route<dynamic> route) => false,
          );
        }
      }
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Google Sign-In Failed: ${e.message}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e. ensure SHA-1 is added to Firebase.')),
      );
    }
  }

  // Renamed _register to _createAccount and updated its logic
  Future<void> _createAccount() async {
    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Passwords don't match")));
      return;
    }
    if (_fullNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please enter your name")));
      return;
    }

    setState(() => _isLoading = true);
    try {
      UserCredential credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
          );

      // 💡 SAVE THE FULL NAME
      await credential.user?.updateDisplayName(_fullNameController.text.trim());
      await credential.user?.reload();

      // 💡 SAVE TO FIRESTORE (Crucial for Username Login)
      await FirebaseFirestore.instance.collection('users').doc(credential.user!.uid).set({
        'username': _fullNameController.text.trim(),
        'email': _emailController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 💡 Prevent auto-login (so we don't load Home/Tutorial in background)
      await FirebaseAuth.instance.signOut();

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text("Registration Successful! 🎉"),
            content: const Text(
                "Welcome to DigiPoo! Your account has been created successfully.\n\nPlease log in with your credentials to start analyzing."),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context); // Close dialog
                  Navigator.pop(context); // Go back to Login
                },
                child: const Text("Go to Login", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true, // 💡 Make body extend behind AppBar
      appBar: AppBar(
        title: const Text('Create Account'),
        backgroundColor: Colors.transparent, // 💡 Transparent AppBar
        elevation: 0,
      ),
      body: Stack(
        children: [
          // 1. Background Image Layer
          Positioned.fill(
              child: Image.asset('assets/images/auth_bg.jpg', fit: BoxFit.cover)),

          // 2. BLUR AND SEMI-TRANSPARENT OVERLAY
          ClipRRect(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(
                sigmaX: 7.0,
                sigmaY: 7.0,
              ),
              child: Container(
                color: const Color.fromARGB(
                  100,
                  201,
                  198,
                  198,
                ),
              ),
            ),
          ),

          // 3. Content Layer
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  // 💡 Added Logo for consistency/branding (Optional, fits design)
                  SvgPicture.asset(
                    'assets/icon/app_icon.svg',
                    width: 100,
                    height: 100,
                  ),
                  const SizedBox(height: 20),

                  // 💡 WRAP FIELDS IN OPACITY/BACKGROUND if needed for readability
                  // (Similar to Login Page style)
                  _buildTransparentField(
                    controller: _fullNameController,
                    label: "Username",
                    prefixIcon: Icons.person,
                    helperText: "lowercase letters, numbers, _, .",
                  ),
                  const SizedBox(height: 16),
                  _buildTransparentField(
                    controller: _emailController,
                    label: 'Email',
                    prefixIcon: Icons.email_outlined,
                  ),
                  const SizedBox(height: 16),
                  _buildTransparentField(
                    controller: _passwordController,
                    label: 'Password',
                    isPassword: true,
                  ),
                  const SizedBox(height: 16),
                  _buildTransparentField(
                    controller: _confirmPasswordController,
                    label: 'Confirm Password',
                    isPassword: true,
                  ),
                  const SizedBox(height: 32),
                  
                  ElevatedButton(
                    onPressed: _isLoading ? null : _createAccount,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator()
                        : const Text(
                            'Register',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                  ),
                  const SizedBox(height: 24),

                  // 💡 GOOGLE SIGN-IN BUTTON
                  ElevatedButton.icon(
                    onPressed: _signInWithGoogle,
                    icon: const Icon(Icons.login, color: Colors.black87),
                    label: const Text(
                      'Sign in with Google',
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
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Colors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Already have an account? Login
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text("Already have an account? ", style: TextStyle(fontWeight: FontWeight.w500)),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context); // Go back to Login Page
                        },
                        child: const Text('Login', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransparentField({
    required TextEditingController controller,
    required String label,
    IconData? prefixIcon,
    bool isPassword = false,
    String? helperText,
  }) {
    return Opacity(
      opacity: 0.8,
      child: TextField(
        controller: controller,
        obscureText: isPassword,
        decoration: InputDecoration(
          labelText: label,
          helperText: helperText,
          prefixIcon: prefixIcon != null ? Icon(prefixIcon) : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }
}
