import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:digipoo/api_service.dart';
import 'package:digipoo/utils/ui_utils.dart'; // 💡 Import UiUtils
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart'; // 💡 Import Tutorial
import 'package:shared_preferences/shared_preferences.dart'; // 💡 Import Prefs

import 'home_page.dart';
import 'history_page.dart';
import 'profile_page.dart';
import 'settings_page.dart';
import 'analysis_result_page.dart';

class MainNavigator extends StatefulWidget {
  const MainNavigator({super.key});

  @override
  State<MainNavigator> createState() => _MainNavigatorState();
}

class _MainNavigatorState extends State<MainNavigator> {
  int _currentIndex = 0;
  bool _isLoading = false;
  final ImagePicker _picker = ImagePicker();

  // 💡 TUTORIAL KEYS
  final GlobalKey _fabKey = GlobalKey();
  final GlobalKey _homeKey = GlobalKey();
  final GlobalKey _historyKey = GlobalKey();
  final GlobalKey _catsKey = GlobalKey();
  final GlobalKey _settingsKey = GlobalKey();

  final List<Widget> _pages = [
    const HomePage(),
    const HistoryPage(),
    const ProfilePage(),
    const SettingsPage(),
  ];

  @override
  void initState() {
    super.initState();
    // 💡 Add delay to ensure UI is built before showing tutorial
    Future.delayed(const Duration(seconds: 1), _showTutorial);
  }

  Future<void> _showTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    final user = FirebaseAuth.instance.currentUser;
    // Unique key: seenInAppTutorial_UID
    final String tutorialKey = 'seenInAppTutorial_${user?.uid}';

    // If already seen, skip
    if (prefs.getBool(tutorialKey) ?? false) return;

    // Define Targets
    List<TargetFocus> targets = [];

    // 1. Camera / Add Photo
    targets.add(
      TargetFocus(
        identify: "Camera",
        keyTarget: _fabKey,
        alignSkip: Alignment.topRight,
        contents: [
          TargetContent(
            align: ContentAlign.top,
            builder: (context, controller) {
              return const Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Analyze Cat Stool 📸",
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 20),
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: 10.0),
                    child: Text(
                      "Tap here to take a photo or upload from gallery. Our AI will analyze it instantly!",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );

    // 2. Home Tab
    targets.add(
      TargetFocus(
        identify: "Home",
        keyTarget: _homeKey,
        contents: [
          TargetContent(
            align: ContentAlign.top,
            builder: (context, controller) {
              return const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Dashboard 🏠",
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 20),
                  ),
                  Text("View quick stats and recent activity.", style: TextStyle(color: Colors.white)),
                ],
              );
            },
          ),
        ],
      ),
    );

    // 3. Cats Tab
    targets.add(
      TargetFocus(
        identify: "Cats",
        keyTarget: _catsKey,
        contents: [
          TargetContent(
            align: ContentAlign.top,
            builder: (context, controller) {
              return const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Manage Cats 🐾",
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 20),
                  ),
                  Text("Add profiles for all your cats here.", style: TextStyle(color: Colors.white)),
                ],
              );
            },
          ),
        ],
      ),
    );

    if (!mounted) return;

    // Show Tutorial
    TutorialCoachMark(
      targets: targets,
      colorShadow: const Color(0xFFB7D532), // Brand Color
      textSkip: "SKIP",
      paddingFocus: 10,
      opacityShadow: 0.8,
      onFinish: () => prefs.setBool(tutorialKey, true),
      onSkip: () {
        prefs.setBool(tutorialKey, true);
        return true;
      },
    ).show(context: context);
  }

  // 💡 Show Bottom Sheet for options
  Future<void> _showImagePickerOptions() async {
    // 1. Check for Internet Connection (Simple DNS lookup)
    try {
      final result = await InternetAddress.lookup('google.com');
      if (result.isEmpty || result[0].rawAddress.isEmpty) {
        throw SocketException("No internet");
      }
    } catch (_) {
      if (mounted) {
        // 💡 Alert User to Connect to Wifi
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("No Internet Connection"),
            content: const Text(
                "Please connect to the internet (WiFi or Data) to analyze stool samples."),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("OK"),
              ),
            ],
          ),
        );
      }
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // 2. Check High-Level Pet Count (Snapshot)
    final petSnapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('pets')
        .limit(1)
        .get();

    if (petSnapshot.docs.isEmpty) {
      if (!mounted) return;
      // 💡 Alert: Add Cat First
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("No Cats Added"),
          content: const Text(
              "You need to add a cat profile before you can scan a sample."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB7D532),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                setState(() => _currentIndex = 2); // Switch to 'My Cats' tab (Index 2)
              },
              child: const Text("Go to My Cats", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
      return;
    }

    if (!mounted) return;

    // 3. Keep Existing Options Logic
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFFB7D532)),
                title: const Text("Take Photo"),
                onTap: () {
                  Navigator.pop(context);
                  _processImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Color(0xFFB7D532)),
                title: const Text("Upload from Gallery"),
                onTap: () {
                  Navigator.pop(context);
                  _processImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // 💡 Refactored to accept Source (Camera or Gallery)
  Future<void> _processImage(ImageSource source) async {
    final XFile? pickedFile = await _picker.pickImage(
      source: source,
      imageQuality: 80,
    );
    if (pickedFile == null) return;

    if (!mounted) return;

    // 💡 Step 1: Select Pet & Enter Symptoms
    final selection = await _showPetSelectionDialog();
    if (selection == null) return; // User cancelled

    final String petId = selection['id']!;
    final String petName = selection['name']!;
    final String symptoms = selection['symptoms']!;

    setState(() => _isLoading = true);
    debugPrint("🚀 STARTING AI ANALYSIS: $petName, Symptoms: $symptoms");

    try {
      final user = FirebaseAuth.instance.currentUser;
      final file = File(pickedFile.path);
      final fileName = 'analysis_${DateTime.now().millisecondsSinceEpoch}.jpg';

      // 💡 Step 2: Upload to Firebase Storage
      debugPrint("📸 Uploading image...");
      final ref = FirebaseStorage.instance.ref().child(
        'stool_samples/${user!.uid}/$fileName',
      );
      await ref.putFile(file);
      final imageUrl = await ref.getDownloadURL();
      debugPrint("🔗 Image URL: $imageUrl");

      // 💡 Step 3: Call AI API
      debugPrint("🧠 Calling AI Model...");
      final apiResponse = await ApiService.predict(imageUrl, symptoms);
      debugPrint("🤖 AI Response: $apiResponse");

      // 💡 Step 4: Parse Result
      String status = "Unknown";
      String recommendation = "Consult a vet for advice.";
      String confidence = "N/A";

      if (apiResponse is Map) {
        status = apiResponse['prediction']?.toString() ?? "Analyzed";
        recommendation = apiResponse['recommendation']?.toString() ?? recommendation;
        
        // 💡 Catch Confidence
        if (apiResponse['confidence'] != null) {
          confidence = "${apiResponse['confidence']}%";
        }
      } else if (apiResponse is String) {
        status = apiResponse;
      }
      
      status = status.trim().replaceAll('"', '');

      final analysisData = {
        'userId': user.uid,
        'petId': petId,
        'petName': petName,
        'imageUrl': imageUrl,
        'timestamp': FieldValue.serverTimestamp(),
        'status': status,
        'recommendation': recommendation,
        'confidence': confidence, // 💡 Save Confidence
        'symptoms': symptoms,
        // The new model might not return these, so we mark them as such
        'color': 'Not Provided', 
        'shape': 'Not Provided',
        'consistency': 'Not Provided',
      };

      // 💡 Step 5: Save to Firestore
      await FirebaseFirestore.instance.collection('history').add(analysisData);

      if (mounted) {
        setState(() => _isLoading = false);

        // Go to Result Page
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AnalysisResultPage(
              imageUrl: imageUrl,
              analysisData: analysisData,
            ),
          ),
        );

        if (result == 'history') {
          setState(() => _currentIndex = 1);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showErrorDialog("Analysis Failed", e.toString());
      }
      debugPrint("Error: $e");
    }
  }

  void _showErrorDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title, style: const TextStyle(color: Colors.red)),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          )
        ],
      ),
    );
  }

  // 💡 Updated Dialog to include Symptoms TextField
  Future<Map<String, String>?> _showPetSelectionDialog() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;

    String symptoms = ""; // 💡 Changed default to empty for validation
    String? selectedPetId;
    String? selectedPetName;

    return showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: false, // Force user to choose or cancel explicitly
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text("Analysis Details"),
              content: Container(
                // Use Container to constrain height
                width: double.maxFinite,
                constraints: const BoxConstraints(maxHeight: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("1. Select Pet:",
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .doc(uid)
                            .collection('pets')
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return const Center(child: CircularProgressIndicator());
                          }

                          final docs = snapshot.data!.docs;
                          if (docs.isEmpty) {
                            return const Text(
                                "No pets found. Please add a pet in Profile first.");
                          }

                          return ListView.separated(
                            itemCount: docs.length,
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (context, index) {
                              final data =
                                  docs[index].data() as Map<String, dynamic>;
                              final id = docs[index].id;
                              final isSelected = selectedPetId == id;

                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundImage:
                                      data['profileImageUrl'] != null
                                          ? NetworkImage(data['profileImageUrl'])
                                          : null,
                                  child: data['profileImageUrl'] == null
                                      ? const Icon(Icons.pets)
                                      : null,
                                ),
                                title: Text(data['petName'] ?? 'Unknown'),
                                trailing: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isSelected
                                        ? const Color(0xFFB7D532)
                                        : Colors.grey[200],
                                    foregroundColor:
                                        isSelected ? Colors.white : Colors.black,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 8),
                                  ),
                                  onPressed: () {
                                    setStateDialog(() {
                                      selectedPetId = id;
                                      selectedPetName =
                                          (data['petName'] ?? 'Unknown')
                                              .toString();
                                    });
                                  },
                                  child:
                                      Text(isSelected ? "Selected" : "Select"),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 15),
                    Row(
                      children: [
                        const Text("2. Describe the Stool (Required):",
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(width: 5),
                        GestureDetector(
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text("Why is this needed?"),
                                content: const Text(
                                    "Providing details like color (e.g., black, red) and consistency (e.g., watery, hard) helps the AI analyze the health condition more accurately."),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: const Text("Got it"),
                                  )
                                ],
                              ),
                            );
                          },
                          child: const Icon(Icons.info_outline,
                              size: 18, color: Colors.grey),
                        ),
                      ],
                    ),
                    TextField(
                      decoration: const InputDecoration(
                        hintText: "e.g., watery, black color, hard...",
                        border: OutlineInputBorder(),
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      onChanged: (value) => symptoms = value,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, null),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFB7D532),
                  ),
                  onPressed: () {
                    if (selectedPetId == null) {
                      UiUtils.showPopup(context, "Please select a pet to analyze.", isError: true);
                      return;
                    }
                    if (symptoms.trim().isEmpty) {
                      // 💡 Show Alert if symptoms empty
                      UiUtils.showPopup(context, "Please describe the stool symptoms.", isError: true);
                      return;
                    }
                    Navigator.pop(context, {
                      'id': selectedPetId!,
                      'name': selectedPetName!,
                      'symptoms': symptoms,
                    });
                  },
                  child: const Text("Analyze",
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true, // 💡 Content under navbar
      body: Stack(
        children: [
          IndexedStack(index: _currentIndex, children: _pages),
          // 💡 Loading Overlay
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: const Center(
                child: CircularProgressIndicator(color: Color(0xFFB7D532)),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          height: 65,
          margin: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            // mainAxisAlignment is handled by Expanded children taking equal space
            children: [
              Expanded(child: _navItem(0, Icons.dashboard_outlined, "Home", _homeKey)),
              Expanded(child: _navItem(1, Icons.history, "History", _historyKey)),
              
              // 💡 Floating Action Button (Integrated) & Key Assigned
              Expanded(
                child: Center(
                  child: GestureDetector(
                    key: _fabKey, // 💡 ASSIGN KEY
                    onTap: _isLoading ? null : _showImagePickerOptions,
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: _isLoading ? Colors.grey : const Color(0xFFB7D532),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFB7D532).withOpacity(0.4),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.add_a_photo, color: Colors.white, size: 24),
                    ),
                  ),
                ),
              ),

              Expanded(child: _navItem(2, Icons.pets, "My Cats", _catsKey)),
              Expanded(child: _navItem(3, Icons.settings_outlined, "Settings", _settingsKey)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label, GlobalKey? key) {
    bool isSelected = _currentIndex == index;
    return InkWell(
      key: key, // 💡 ASSIGN KEY
      onTap: () => setState(() => _currentIndex = index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: isSelected ? const Color(0xFFB7D532) : const Color(0xFF9A8C98)),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? const Color(0xFFB7D532) : const Color(0xFF9A8C98),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
