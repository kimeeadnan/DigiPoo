import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:digipoo/utils/ui_utils.dart';

class PetForm extends StatefulWidget {
  final String? petId;
  final Map<String, dynamic>? currentData;

  const PetForm({super.key, this.petId, this.currentData});

  @override
  State<PetForm> createState() => _PetFormState();
}

class _PetFormState extends State<PetForm> {
  final _nameController = TextEditingController();
  final _breedController = TextEditingController();
  final _ageController = TextEditingController();
  final _weightController = TextEditingController(); // 💡 Added Weight Controller
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.currentData != null) {
      _nameController.text = widget.currentData!['petName'] ?? '';
      _breedController.text = widget.currentData!['breed'] ?? '';
      _ageController.text = widget.currentData!['age'] ?? '';
      // 💡 Convert number to string for controller
      _weightController.text = widget.currentData!['weight']?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70, // Optimize size
    );
    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
      });
    }
  }

  Future<void> _deletePet() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || widget.petId == null) return;

    // 1. CONFIRMATION
    final confirm = await UiUtils.showConfirmDialog(
      context,
      "Delete Cat",
      "Are you sure you want to delete this cat profile? This cannot be undone.",
    );

    if (!confirm) return;

    setState(() => _isLoading = true);

    try {
      // 2. DELETE FROM FIRESTORE
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('pets')
          .doc(widget.petId)
          .delete();

      if (mounted) {
        Navigator.pop(context, 'deleted'); // 💡 Return 'deleted'
      }
    } catch (e) {
      if (mounted) {
        UiUtils.showPopup(context, "Error deleting cat: $e", isError: true);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _savePet() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      UiUtils.showPopup(context, "Error: You are not logged in.", isError: true);
      return;
    }

    // 💡 VALIDATION LOGIC
    final name = _nameController.text.trim();
    final age = _ageController.text.trim();

    if (name.isEmpty) {
      UiUtils.showPopup(context, "Please enter your cat's name.", isError: true);
      return;
    }

    if (age.isEmpty) {
      UiUtils.showPopup(context, "Please enter your cat's age.", isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      String? imageUrl = widget.currentData?['profileImageUrl'];

      // 1. Upload Image if Picked
      if (_imageFile != null) {
        final fileName =
            'pet_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final ref = FirebaseStorage.instance
            .ref()
            .child('pet_avatars/$uid/$fileName');
        
        await ref.putFile(_imageFile!);
        imageUrl = await ref.getDownloadURL();
      }

      // 2. Save Data
      final collection = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('pets');

      final data = {
        'petName': name,
        'breed': _breedController.text.trim().isEmpty ? 'N/A' : _breedController.text.trim(), // 💡 Default to N/A
        'age': age,
        'weight': _weightController.text.trim().isEmpty 
            ? null 
            : double.tryParse(_weightController.text.trim()), // 💡 Save as number
        'profileImageUrl': imageUrl,
        'updatedAt': FieldValue.serverTimestamp(),
        'createdAt':
            widget.currentData?['createdAt'] ?? FieldValue.serverTimestamp(),
      };

      if (widget.petId == null) {
        await collection.add(data);
      } else {
        await collection.doc(widget.petId).update(data);
        
        // 💡 SYNC NAME UPDATE TO HISTORY
        // Check if name actually changed to avoid unnecessary writes

        // 💡 FORCE SYNC ATTEMPT (Temporary Debugging)
        // Even if name check fails initially, let's try to find records just to be sure
        // Or if the check passed, we want to know.
        
        final historyQuery = await FirebaseFirestore.instance
            .collection('history')
            .where('petId', isEqualTo: widget.petId) // Remove userId filter temporarily to verify
            .get();

        if (historyQuery.docs.isNotEmpty) {
             final batch = FirebaseFirestore.instance.batch();
             for (final doc in historyQuery.docs) {
               batch.update(doc.reference, {'petName': name});
             }
             await batch.commit();
             if (mounted) UiUtils.showPopup(context, "Debug: Synced ${historyQuery.docs.length} history records.");
        } else {
             if (mounted) UiUtils.showPopup(context, "Debug: No history records found for this pet.");
        }
      }

      if (mounted) {
        Navigator.pop(context, widget.petId == null ? 'created' : 'updated'); // 💡 Return status
      }
    } catch (e) {
      if (mounted) {
        UiUtils.showPopup(context, "Failed to save: $e", isError: true);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 24,
        right: 24,
        top: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.petId == null ? "Add New Cat" : "Edit Cat Details",
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  if (widget.petId != null)
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: _isLoading ? null : _deletePet,
                    ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              )
            ],
          ),
          const SizedBox(height: 20),
          
          // 📷 PROFILE PICTURE PICKER
          Center(
            child: GestureDetector(
              onTap: _pickImage,
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.grey[200],
                    backgroundImage: _imageFile != null
                        ? FileImage(_imageFile!)
                        : (widget.currentData?['profileImageUrl'] != null
                            ? NetworkImage(widget.currentData!['profileImageUrl'])
                            : null) as ImageProvider?,
                    child: (_imageFile == null && widget.currentData?['profileImageUrl'] == null)
                        ? const Icon(Icons.camera_alt, size: 40, color: Colors.grey)
                        : null,
                  ),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Color(0xFFB7D532),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.edit,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: "Cat Name (Required)",
              prefixIcon: Icon(Icons.pets),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _breedController,
            decoration: const InputDecoration(
              labelText: "Breed (Optional)",
              prefixIcon: Icon(Icons.category),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ageController,
            decoration: const InputDecoration(
              labelText: "Age (Required)",
              prefixIcon: Icon(Icons.calendar_today),
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _weightController, // 💡 Weight Input
            decoration: const InputDecoration(
              labelText: "Weight (kg) (Optional)",
              prefixIcon: Icon(Icons.monitor_weight_outlined),
              border: OutlineInputBorder(),
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB7D532),
              minimumSize: const Size(double.infinity, 55),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: _isLoading ? null : _savePet,
            child: _isLoading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text(
                    "SAVE CAT PROFILE",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
