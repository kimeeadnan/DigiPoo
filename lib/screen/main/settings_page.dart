import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:digipoo/screen/auth/login_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'package:digipoo/utils/ui_utils.dart'; // 💡 Import UiUtils

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final User? _user = FirebaseAuth.instance.currentUser;
  bool _notificationsEnabled = true;
  bool _isGeneratingPdf = false;
  bool _isDeleting = false;

  // 💡 HELPER: Check if user is signed in with Google
  bool get _isGoogleUser {
    if (_user == null) return false;
    for (final provider in _user!.providerData) {
      if (provider.providerId == 'google.com') {
        return true;
      }
    }
    return false;
  }

  // ================= LOGIC: DELETE ACCOUNT =================
  Future<void> _deleteAccount() async {
    // 1. CONFIRMATION DIALOG
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text(
              "Delete Account?",
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
            content: const Text(
              "This action is PERMANENT. All your cat profiles, scan history, and data will be wiped.\n\nAre you sure?",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("CANCEL"),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  "DELETE PERMANENTLY",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
    );

    if (confirm != true) return;

    setState(() => _isDeleting = true);
    final uid = _user!.uid;

    try {
      // 2. DELETE FIRESTORE DATA
      // A. History
      final historyParams =
          await FirebaseFirestore.instance
              .collection('history')
              .where('userId', isEqualTo: uid)
              .get();
      for (var doc in historyParams.docs) {
        await doc.reference.delete();
      }

      // B. Pets
      final petsParams =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('pets')
              .get();
      for (var doc in petsParams.docs) {
        await doc.reference.delete();
      }

      // C. User Profile
      await FirebaseFirestore.instance.collection('users').doc(uid).delete();

      // 3. DELETE STORAGE FILES
      // A. Stool Samples
      try {
        final stoolRef = FirebaseStorage.instance
            .ref()
            .child('stool_samples/$uid');
        final stoolList = await stoolRef.listAll();
        for (var item in stoolList.items) {
          await item.delete();
        }
      } catch (e) {
        debugPrint("Storage cleanup: Stool samples not found or already deleted");
      }

      // B. Pet Avatars
      try {
        final avatarRef = FirebaseStorage.instance
            .ref()
            .child('pet_avatars/$uid');
        final avatarList = await avatarRef.listAll();
        for (var item in avatarList.items) {
          await item.delete();
        }
      } catch (e) {
        debugPrint("Storage cleanup: Avatars not found or already deleted");
      }

      // 4. DELETE AUTH USER
      await _user!.delete();

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const LoginPage()),
          (route) => false,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Account deleted successfully.")),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        _showSnackBar(
          "Security: Please Log Out and Log In again to delete your account.",
        );
      } else {
        _showSnackBar("Error deleting account: $e");
      }
    } catch (e) {
      _showSnackBar("Unexpected error: $e");
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  // ================= LOGIC: EXPORT OPTIONS =================
  void _showExportOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Export Options",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              // Option 1: All Pets
              ListTile(
                leading: const Icon(Icons.copy_all, color: Color(0xFFB7D532)),
                title: const Text("All Cats (Grouped)"),
                subtitle: const Text("One report with separate sections for each cat"),
                onTap: () {
                  Navigator.pop(context);
                  _generateFullReport(); // No filter = All
                },
              ),
              const Divider(),
              // Option 2: Specific Pet
              ListTile(
                leading: const Icon(Icons.pets, color: Color(0xFFB7D532)),
                title: const Text("Specific Cat"),
                subtitle: const Text("Choose one cat to generate report for"),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  Navigator.pop(context);
                  _showPetSelection();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showPetSelection() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(_user!.uid)
              .collection('pets')
              .orderBy('petName')
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            
            final pets = snapshot.data!.docs;
            if (pets.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Text("No cats found. Add a cat first."),
              );
            }

            return ListView.builder(
              shrinkWrap: true,
              itemCount: pets.length,
              itemBuilder: (context, index) {
                final data = pets[index].data() as Map<String, dynamic>;
                return ListTile(
                  leading: const Icon(Icons.pets),
                  title: Text(data['petName'] ?? "Unknown"),
                  onTap: () {
                    Navigator.pop(context); // Close selection
                    _generateFullReport(petIdFilter: pets[index].id, petNameFilter: data['petName']);
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  // ================= LOGIC: GENERATE FULL REPORT =================
  Future<void> _generateFullReport({String? petIdFilter, String? petNameFilter}) async {
    if (_user == null) return;
    setState(() => _isGeneratingPdf = true);

    try {
      // 1. Fetch Data
      Query query = FirebaseFirestore.instance
          .collection('history')
          .where('userId', isEqualTo: _user!.uid);

      if (petIdFilter != null) {
        query = query.where('petId', isEqualTo: petIdFilter);
      }

      final snapshot = await query.orderBy('timestamp', descending: true).get();

      if (snapshot.docs.isEmpty) {
        _showSnackBar("No history data found${petNameFilter != null ? " for $petNameFilter" : ""}.");
        return;
      }

      // 2. Prepare Data (Grouping)
      Map<String, List<QueryDocumentSnapshot>> groupedData = {};
      
      if (petIdFilter == null) {
        // Group by Pet Name for "All Pets"
        for (var doc in snapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;
          final name = data['petName'] ?? 'Unknown';
          if (!groupedData.containsKey(name)) groupedData[name] = [];
          groupedData[name]!.add(doc);
        }
      } else {
        // Single Group
        groupedData[petNameFilter ?? 'Report'] = snapshot.docs;
      }

      // 3. Create PDF
      final pdf = pw.Document();
      final font = await PdfGoogleFonts.openSansRegular();
      final boldFont = await PdfGoogleFonts.openSansBold();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return [
              // Header
              pw.Header(
                level: 0,
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      petIdFilter != null ? "Health Report: $petNameFilter" : "DigiPoo Health Report",
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 24,
                        color: PdfColors.green800,
                      ),
                    ),
                    pw.Text(
                      "Generated: ${DateFormat('yyyy-MM-dd').format(DateTime.now())}",
                      style: pw.TextStyle(font: font, fontSize: 12, color: PdfColors.grey700),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // Iterating Groups
              ...groupedData.entries.expand((entry) {
                 final petName = entry.key;
                 final docs = entry.value;

                 return [
                   if (petIdFilter == null) ...[
                     pw.SizedBox(height: 15),
                     pw.Text(
                      "History for $petName",
                      style: pw.TextStyle(font: boldFont, fontSize: 16, color: PdfColor.fromInt(0xFF2E7D32)),
                     ),
                     pw.Divider(thickness: 0.5, color: PdfColors.grey400),
                     pw.SizedBox(height: 5),
                   ],
                   
                   pw.Table.fromTextArray(
                    headers: <String>[
                      'Date',
                      'Time',
                      if (petIdFilter == null) 'Pet Name', // Hide Pet Name col if specific report
                      'Status',
                      'Recommendation',
                    ],
                    data: docs.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final dt = (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();
                      
                      return <String>[
                        DateFormat('yyyy-MM-dd').format(dt),
                        DateFormat('HH:mm').format(dt),
                        if (petIdFilter == null) data['petName'] ?? 'Unknown',
                        data['status'] ?? 'N/A',
                        data['recommendation'] ?? 'N/A',
                      ];
                    }).toList(),
                    columnWidths: {
                      0: const pw.FlexColumnWidth(3), // Date
                      1: const pw.FlexColumnWidth(2), // Time
                      if (petIdFilter == null) 2: const pw.FlexColumnWidth(4), // Pet Name
                      (petIdFilter == null ? 3 : 2): const pw.FlexColumnWidth(4), // Status
                      (petIdFilter == null ? 4 : 3): const pw.FlexColumnWidth(6), // Rec
                    },
                    headerStyle: pw.TextStyle(
                      font: boldFont,
                      color: PdfColors.white,
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 10,
                    ),
                    cellStyle: const pw.TextStyle(fontSize: 10),
                    headerDecoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFFB7D532)),
                    cellAlignments: {
                      0: pw.Alignment.centerLeft,
                      1: pw.Alignment.centerLeft,
                      if (petIdFilter == null) 2: pw.Alignment.centerLeft,
                      (petIdFilter == null ? 3 : 2): pw.Alignment.center,
                      (petIdFilter == null ? 4 : 3): pw.Alignment.centerLeft,
                    },
                  ),
                  pw.SizedBox(height: 20),
                 ];
              }).toList(),

              // Footer
              pw.Footer(
                leading: pw.Text(
                  "Report for ${_user?.email ?? 'User'}",
                  style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey),
                ),
                trailing: pw.Text(
                  "DigiPoo App",
                  style: pw.TextStyle(font: boldFont, fontSize: 10, color: PdfColors.grey),
                ),
              ),
            ];
          },
        ),
      );

      // 4. Open Print/Share UI
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
        name: 'DigiPoo_Report_${petNameFilter ?? "All"}.pdf',
      );
    } catch (e) {
      _showSnackBar("Failed to generate report: $e");
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  // ================= LOGIC: UPDATE USERNAME =================
  Future<void> _updateDisplayName(String newName) async {
    try {
      await _user?.updateDisplayName(newName);
      await _user?.reload();
      
      // 💡 SYNC TO FIRESTORE
      await FirebaseFirestore.instance.collection('users').doc(_user!.uid).set({
        'username': newName,
        'email': _user?.email,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      setState(() {}); // Refresh the UI to show new name
      _showSnackBar("Username updated successfully!");
    } catch (e) {
      _showSnackBar("Error: $e");
    }
  }

  // ================= LOGIC: UPDATE EMAIL =================
  Future<void> _updateEmail(String newEmail) async {
    try {
      // Firebase requires verification for new emails
      await _user?.verifyBeforeUpdateEmail(newEmail);
      _showSnackBar("Verification email sent to $newEmail");
    } catch (e) {
      _showSnackBar("Error: $e. You may need to re-login.");
    }
  }

  // ================= LOGIC: UPDATE PASSWORD =================
  Future<void> _updatePassword(String newPassword) async {
    try {
      await _user?.updatePassword(newPassword);
      _showSnackBar("Password updated successfully!");
    } catch (e) {
      _showSnackBar("Re-login required to change security settings.");
    }
  }

  // ================= UI: SHOW INPUT DIALOG =================
  void _showEditDialog({
    required String title,
    required String hint,
    required Function(String) onSave,
    bool isPassword = false,
  }) {
    showDialog(
      context: context,
      builder: (context) => _EditDialog(
        title: title,
        hint: hint,
        onSave: onSave,
        isPassword: isPassword,
      ),
    );
  }


  void _showSnackBar(String message) {
    if (!mounted) return;
    // Determine if it looks like an error
    final isError = message.toLowerCase().contains("error") || 
                    message.toLowerCase().contains("failed");
    UiUtils.showPopup(context, message, isError: isError);
  }


  // ================= LOGOUT DIALOG =================
  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text("Logout"),
            content: const Text("Are you sure you want to sign out?"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await FirebaseAuth.instance.signOut();
                  if (mounted) {
                    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (context) => const LoginPage()),
                      (route) => false,
                    );
                  }
                },
                child: const Text(
                  "Logout",
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isDeleting) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Colors.red),
              SizedBox(height: 20),
              Text(
                "Deleting Account Data...",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Text("Please do not close the app."),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F3EA),
      appBar: AppBar(
        title: const Text(
          "Settings",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        toolbarHeight: 90, // 💡 Adjusted Height
        backgroundColor: const Color(0xFFF4F3EA),
        surfaceTintColor: Colors.transparent, // Ensure no tint
        elevation: 0,
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.only(top: 5, left: 16, right: 16, bottom: 120),
        children: [
          _buildSectionHeader("Account Information"),
          _buildSectionCard([
            _buildSettingsTile(
              icon: Icons.person_outline,
              title: "Username",
              subtitle: _user?.displayName ?? "Not set",
              onTap: () => _showEditDialog(
                title: "Update Username",
                hint: "Enter new username",
                onSave: _updateDisplayName,
              ),
            ),
            _buildDivider(),
            _buildDivider(),
            _buildSettingsTile(
              icon: Icons.email_outlined,
              title: "Email",
              subtitle: _isGoogleUser ? "Managed by Google" : (_user?.email ?? "Not set"),
              trailing: _isGoogleUser ? const Icon(Icons.lock, size: 18, color: Colors.grey) : null,
              onTap: () {
                if (_isGoogleUser) {
                  UiUtils.showPopup(context, "You are logged in with Google. Please manage your email via your Google Account.", isError: true);
                } else {
                  _showEditDialog(
                    title: "Update Email",
                    hint: "Enter new email address",
                    onSave: _updateEmail,
                  );
                }
              },
            ),
            _buildDivider(),
            _buildSettingsTile(
              icon: Icons.lock_outline,
              title: "Password",
              subtitle: _isGoogleUser ? "Managed by Google" : "********",
              trailing: _isGoogleUser ? const Icon(Icons.lock, size: 18, color: Colors.grey) : null,
              onTap: () {
                if (_isGoogleUser) {
                  UiUtils.showPopup(context, "You are logged in with Google. Please manage your security via your Google Account.", isError: true);
                } else {
                  _showEditDialog(
                    title: "Change Password",
                    hint: "Enter new password",
                    isPassword: true,
                    onSave: _updatePassword,
                  );
                }
              },
            ),
          ]),

          const SizedBox(height: 20),
          _buildSectionHeader("Data & Reports"),
          _buildSectionCard([
            ListTile(
              leading:
                  _isGeneratingPdf
                      ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : const Icon(
                        Icons.summarize_outlined,
                        color: Color(0xFF2E7D32),
                      ),
              title: const Text(
                "Export Health Data",
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              subtitle: const Text(
                "Download PDF report of all pets",
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              onTap: _isGeneratingPdf ? null : () => _showExportOptions(context),
            ),
          ]),

          const SizedBox(height: 20),
          _buildSectionHeader("Preferences"),
          _buildSectionCard([
            SwitchListTile(
              secondary: const Icon(
                Icons.notifications_active_outlined,
                color: Color(0xFF2E7D32),
              ),
              title: const Text("Push Notifications"),
              value: _notificationsEnabled,
              activeColor: const Color(0xFF2E7D32),
              onChanged: (bool value) => setState(() => _notificationsEnabled = value),
            ),
          ]),
          
          const SizedBox(height: 40),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ElevatedButton.icon(
              onPressed: _showLogoutDialog,
              icon: const Icon(Icons.logout),
              label: const Text("LOGOUT"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF4F3EA),
                foregroundColor: Colors.red,
                minimumSize: const Size(double.infinity, 55),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                  side: BorderSide(color: Colors.red.shade100),
                ),
              ),
            ),
          ),

          // 💡 DELETE ACCOUNT BUTTON
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: TextButton.icon(
              onPressed: _deleteAccount,
              icon: const Icon(Icons.delete_forever, size: 20),
              label: const Text("Delete Account"),
              style: TextButton.styleFrom(
                foregroundColor: Colors.grey,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ),
          const Center(
            child: Padding(
              padding: EdgeInsets.all(10.0),
              child: Text(
                "v1.0.0",
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 1, thickness: 0.5, indent: 56);
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Widget? trailing, // 💡 Added trailing override
  }) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF2E7D32)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: Colors.grey, fontSize: 13),
      ),
      trailing: trailing ?? const Icon(Icons.edit_outlined, size: 18, color: Colors.grey),
      onTap: onTap,
    );
  }
}

class _EditDialog extends StatefulWidget {
  final String title;
  final String hint;
  final Function(String) onSave;
  final bool isPassword;

  const _EditDialog({
    required this.title,
    required this.hint,
    required this.onSave,
    this.isPassword = false,
  });

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        obscureText: widget.isPassword,
        decoration: InputDecoration(hintText: widget.hint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("CANCEL"),
        ),
        TextButton(
          onPressed: () {
            if (_controller.text.isNotEmpty) {
              widget.onSave(_controller.text);
              Navigator.pop(context);
            }
          },
          child: const Text("SAVE"),
        ),
      ],
    );
  }
}
