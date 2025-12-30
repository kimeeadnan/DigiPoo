import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'dart:math';
import 'dart:async'; // 💡 Import for Timer

import 'package:digipoo/utils/ui_utils.dart'; // 💡 Import UiUtils
import 'package:digipoo/widgets/pet_form.dart'; // 💡 Import PetForm

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late String _currentTip;
  Timer? _tipTimer; 

  final List<String> _tips = [
    "Sudden changes in stool color can be caused by new treats. Introduce new foods gradually.",
    "Hydration is key! Dry, hard stool often means your cat needs more water.",
    "Black, tarry stool can indicate upper digestive bleeding. See a vet immediately.",
    "Cats are masters of disguise. Regular stool checks help spot illness early.",
    "A healthy cat should poop once or twice a day.",
    "Stress can cause diarrhea. Did you move furniture or have guests recently?",
    "Hairballs are common, but frequent vomiting warrants a vet visit.",
    "Fiber is your friend! Pumpkin (plain) can help with both constipation and diarrhea.",
    "If you see white specks (like rice) in the stool, it might be tapeworms.",
    "Always wash your hands after cleaning the litter box!",
  ];

  @override
  void initState() {
    super.initState();
    _randomizeTip();
    // 💡 Start 10-second timer to rotate tips
    _tipTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (mounted) _randomizeTip();
    });
  }

  void _randomizeTip() {
    setState(() {
      _currentTip = _tips[Random().nextInt(_tips.length)];
    });
  }

  @override
  void dispose() {
    _tipTimer?.cancel(); 
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final String uid = user?.uid ?? '';
    final String name = user?.displayName ?? "User";

    return Scaffold(
      backgroundColor: const Color(0xFFF4F3EA),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(left: 20, right: 20, top: 20, bottom: 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20), // 💡 Added Spacer
              // 1. GREETING
              Text(
                "Hello, $name! 👋",
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text(
                "Let's check on your furry friends.",
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
              const SizedBox(height: 15), // 💡 Reduced Gap

              // 2. MY PETS LIST (Horizontal)
              const Text(
                "My Cats",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 15),
              SizedBox(
                height: 100,
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(uid)
                      .collection('pets')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return _buildAddPetCard(context);
                    }
                    final pets = snapshot.data!.docs;
                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: pets.length + 1, // +1 for "Add" button
                      itemBuilder: (context, index) {
                        if (index == pets.length) {
                          return _buildAddPetCard(context);
                        }
                        final data = pets[index].data() as Map<String, dynamic>;
                        return _buildPetAvatar(data);
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 25),

              // 3. LATEST ANALYSIS CARD
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('history')
                    .where('userId', isEqualTo: uid)
                    .orderBy('timestamp', descending: true)
                    .limit(1)
                    .snapshots(),
                builder: (context, snapshot) {
                  Map<String, dynamic>? latestData;
                  if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                    latestData =
                        snapshot.data!.docs.first.data() as Map<String, dynamic>;
                  }
                  return _buildStatusCard(latestData);
                },
              ),
              
              const SizedBox(height: 30),

              // 4. TIP CARD
              _buildTipCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPetAvatar(Map<String, dynamic> data) {
    return Padding(
      padding: const EdgeInsets.only(right: 0), // 💡 Reduced from 8
      child: SizedBox(
        width: 70, // 💡 Reduced from 80
        child: Column(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: const Color(0xFFB7D532),
              child: CircleAvatar(
                radius: 30,
                backgroundColor: Colors.white,
                backgroundImage: data['profileImageUrl'] != null
                    ? NetworkImage(data['profileImageUrl'])
                    : null,
                child: data['profileImageUrl'] == null
                    ? const Icon(Icons.pets, color: Colors.grey)
                    : null,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              data['petName'] ?? 'Unknown',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis, // 💡 Truncate long names
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddPetCard(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 0), // 💡 Reduced from 8
      child: Column(
        children: [
          GestureDetector(
            onTap: () async {
              // 💡 Open the optimized PetForm
              final result = await showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
                ),
                builder: (context) => Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).viewInsets.bottom,
                  ),
                  child: const PetForm(),
                ),
              );

               if (result == 'created' && context.mounted) {
                 UiUtils.showPopup(context, "Cat Added Successfully!");
               }
            },
            child: CircleAvatar(
              radius: 32,
              backgroundColor: Colors.grey[300],
              child: CircleAvatar(
                radius: 30,
                backgroundColor: Colors.white,
                child: Icon(Icons.add, color: Colors.grey[700]),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Add",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(Map<String, dynamic>? data) {
    bool isHealthy = data?['status'] == "Healthy";
    Color cardColor = data == null
        ? Colors.blueGrey
        : (isHealthy ? const Color(0xFFB7D532) : Colors.orange);
    
    String petName = data?['petName'] != null ? " for ${data!['petName']}" : "";

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: cardColor.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "LATEST ANALYSIS${petName.toUpperCase()}",
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            data?['status'] ?? "No Scans Yet",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            data != null
                ? "Everything looks ${isHealthy ? 'perfect' : 'a bit off'}. Check history for details."
                : "Tap the camera button to start your first analysis!",
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildTipCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
      ),
      clipBehavior: Clip.hardEdge, // 💡 Clip content for sliding
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lightbulb, color: Colors.orange),
              SizedBox(width: 10),
              Text("Daily Health Tip", style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          // 💡 Slide Up Animation
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            transitionBuilder: (Widget child, Animation<double> animation) {
              final offsetAnimation = Tween<Offset>(
                begin: const Offset(0.0, 1.0), // Slide from bottom
                end: Offset.zero,
              ).animate(animation);
              return SlideTransition(
                position: offsetAnimation,
                child: FadeTransition(opacity: animation, child: child),
              );
            },
            child: Text(
              _currentTip,
              key: ValueKey<String>(_currentTip), 
              style: const TextStyle(height: 1.5, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return "N/A";
    return DateFormat('MMM dd').format(timestamp.toDate());
  }
}
