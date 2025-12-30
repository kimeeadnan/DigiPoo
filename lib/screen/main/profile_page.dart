import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'package:digipoo/utils/ui_utils.dart'; // 💡 Import UiUtils
import 'package:digipoo/widgets/pet_form.dart'; // 💡 Import PetForm

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _showPetForm(
    BuildContext context, {
    String? petId,
    Map<String, dynamic>? currentData,
  }) async {
    final result = await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder:
          (context) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: PetForm(petId: petId, currentData: currentData),
          ),
    );

    if (result != null && context.mounted) {
      if (result == 'created') UiUtils.showPopup(context, "Cat Added Successfully!");
      if (result == 'updated') UiUtils.showPopup(context, "Cat profile updated successfully");
      if (result == 'deleted') UiUtils.showPopup(context, "Cat Deleted Successfully.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F3EA),
      appBar: AppBar(
        title: const Text(
          "My Cats",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        toolbarHeight: 90, // 💡 Adjusted Height
        backgroundColor: const Color(0xFFF4F3EA),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.add_circle,
              color: Color(0xFFB7D532),
              size: 30,
            ),
            onPressed: () => _showPetForm(context),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .collection('pets')
                .orderBy('updatedAt', descending: true)
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text("Something went wrong. Check Firebase Rules."),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFB7D532)),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.pets, size: 100, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text(
                    "No cats added yet.",
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: () => _showPetForm(context),
                    child: const Text("Add Your First Cat"),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.only(top: 5, left: 20, right: 20, bottom: 100),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final pet = docs[index].data() as Map<String, dynamic>;
              final petId = docs[index].id;

              return Card(
                color: Colors.white,
                surfaceTintColor: Colors.white,
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFE8F5E9),
                    backgroundImage:
                        pet['profileImageUrl'] != null
                            ? NetworkImage(pet['profileImageUrl'])
                            : null,
                    radius: 25,
                    child:
                        pet['profileImageUrl'] == null
                            ? const Icon(Icons.pets, color: Color(0xFFB7D532))
                            : null,
                  ),
                  title: Text(
                    pet['petName'] ?? 'Unnamed',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  subtitle: Builder(
                    builder: (context) {
                      // 💡 Format Display Data
                      String breed = pet['breed'] ?? 'N/A';
                      if (breed == 'Unknown') breed = 'N/A'; // Handle legacy data

                      final weightVal = pet['weight'];
                      String weightStr = weightVal != null ? "$weightVal kg" : "N/A";

                      return Text("$breed • ${pet['age']} years • $weightStr");
                    },
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit_outlined, color: Colors.grey),
                    onPressed: () =>
                        _showPetForm(context, petId: petId, currentData: pet),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}


