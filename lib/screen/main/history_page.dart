import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:digipoo/utils/ui_utils.dart'; // 💡 Import UiUtils
import 'analysis_result_page.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {

  String? _selectedPetId; // null = All
  late String _selectedMonth;
  List<String> _months = [];

  @override
  void initState() {
    super.initState();
    _generateMonthList();
    // 💡 Shortened Date Format to save space
    _selectedMonth = DateFormat('MMM yyyy').format(DateTime.now()).toUpperCase();
    // Ensure current month is in the list (e.g. if user just registered, list might be just this month)
    if (!_months.contains(_selectedMonth)) {
      _months.insert(0, _selectedMonth);
    }
  }

  void _generateMonthList() {
    final user = FirebaseAuth.instance.currentUser;
    final now = DateTime.now();
    // Default to this year if creation time is unavailable
    final creationTime = user?.metadata.creationTime ?? DateTime(now.year, 1);
    
    // Start iterating from creation month/year until present
    DateTime current = DateTime(creationTime.year, creationTime.month);
    
    _months.clear();
    while (current.isBefore(now) || (current.year == now.year && current.month == now.month)) {
      _months.add(DateFormat('MMM yyyy').format(current).toUpperCase()); // 💡 Shortened format
      // Increment month
      if (current.month == 12) {
        current = DateTime(current.year + 1, 1);
      } else {
        current = DateTime(current.year, current.month + 1);
      }
    }
    // Reverse so latest is first
    _months = _months.reversed.toList();
  }

  // Helper to format the Date Header (e.g., "December 28, 2025")
  String _getDateHeader(DateTime date) {
    final now = DateTime.now();
    if (date.day == now.day &&
        date.month == now.month &&
        date.year == now.year) {
      return "Today";
    } else if (date.day == now.day - 1 &&
        date.month == now.month &&
        date.year == now.year) {
      return "Yesterday";
    }
    return DateFormat('EEEE, d MMM').format(date); // 💡 Shortened header too
  }

  @override
  Widget build(BuildContext context) {
    final String uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F3EA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F3EA),
        title: const Text(
          "History",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        toolbarHeight: 90, 
        actions: [
          // 💡 PET FILTER
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .collection('pets')
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox();

              final petDocs = snapshot.data!.docs;
              if (_selectedPetId != null &&
                  !petDocs.any((doc) => doc.id == _selectedPetId)) {
                _selectedPetId = null;
              }

              return Container(
                margin: const EdgeInsets.only(right: 8), // 💡 Reduced margin
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0), // 💡 Reduced padding
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
                    value: _selectedPetId,
                    hint: const SizedBox(
                      width: 60, // 💡 Further Reduced Width
                      child: Text("All", overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13)),
                    ),
                    icon: const Icon(Icons.keyboard_arrow_down, size: 20, color: Color(0xFF2E7D32)),
                    isDense: true,
                    isExpanded: false,
                    
                    // 💡 selectedItemBuilder: Controls what is shown on the BUTTON (Closed state)
                    // We want this to be SHORT (60 width)
                    selectedItemBuilder: (BuildContext context) {
                      return [
                        const SizedBox(
                          width: 60, 
                          child: Text("All", style: TextStyle(fontSize: 13)),
                        ),
                        ...petDocs.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          return SizedBox(
                            width: 60, // Force short width on the button
                            child: Text(
                              data['petName'] ?? 'Unknown',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          );
                        }),
                      ];
                    },

                    // 💡 items: Controls what is shown in the MENU (Open state)
                    // We want this to be LONG (Wider width/Full name)
                    items: [
                       const DropdownMenuItem(value: null, child: Text("All Cats", style: TextStyle(fontSize: 13))),
                      ...petDocs.map((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        return DropdownMenuItem(
                          value: doc.id,
                          child: Text( // No SizedBox constraint here, or a larger one
                             data['petName'] ?? 'Unknown',
                             style: const TextStyle(
                                 color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 13),
                           ),
                        );
                      }).toList(),
                    ],
                    onChanged: (value) => setState(() => _selectedPetId = value),
                  ),
                ),
              );
            },
          ),

          // 💡 MONTH FILTER DROPDOWN
          Container(
            margin: const EdgeInsets.only(right: 15),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0), // 💡 Reduced padding
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedMonth,
                icon: const Icon(Icons.keyboard_arrow_down, size: 20, color: Color(0xFF2E7D32)),
                isDense: true,
                items: _months.map((String month) {
                  return DropdownMenuItem(
                      value: month, child: Text(month, style: const TextStyle(fontSize: 13)));
                }).toList(),
                onChanged: (value) => setState(() => _selectedMonth = value!),
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('history')
            .where('userId', isEqualTo: uid)
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());

          // 💡 FILTER BY SELECTED MONTH AND PET
          final filteredDocs = snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final DateTime dt =
                (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();
            
            final matchesMonth = DateFormat('MMM yyyy').format(dt).toUpperCase() == _selectedMonth;
            final matchesPet = _selectedPetId == null || data['petId'] == _selectedPetId;

            return matchesMonth && matchesPet;
          }).toList();

          if (filteredDocs.isEmpty) {
            return const Center(
              child: Text("No scans found for this month."),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.only(top: 5, left: 20, right: 20, bottom: 100),
            itemCount: filteredDocs.length,
            itemBuilder: (context, index) {
              final doc = filteredDocs[index];
              final data = doc.data() as Map<String, dynamic>;
              final DateTime dt =
                  (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();

              // 💡 SHOW DATE HEADER if it's a new day in the list
              bool showHeader = false;
              if (index == 0) {
                showHeader = true;
              } else {
                final prevData =
                    filteredDocs[index - 1].data() as Map<String, dynamic>;
                final prevDt =
                    (prevData['timestamp'] as Timestamp?)?.toDate() ??
                    DateTime.now();
                if (dt.day != prevDt.day) showHeader = true;
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showHeader)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 5,
                      ),
                      child: Text(
                        _getDateHeader(dt),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  _buildHistoryItem(context, doc.id, data, dt),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildHistoryItem(
    BuildContext context,
    String docId,
    Map<String, dynamic> data,
    DateTime dt,
  ) {
    return Card(
      color: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.network(
            data['imageUrl'],
            width: 60,
            height: 60,
            fit: BoxFit.cover,
          ),
        ),
        title: Text(
          data['status'],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        // 💡 UPDATED SUBTITLE: Shows Pet Name • Time
        subtitle: Text(
          "${data['petName'] ?? 'No Pet'} • ${DateFormat('hh:mm a').format(dt)}",
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AnalysisResultPage(
                imageUrl: data['imageUrl'],
                analysisData: data,
                isFromHistory: true,
              ),
            ),
          );

          if (result == 'delete') {
            await FirebaseFirestore.instance
                .collection('history')
                .doc(docId)
                .delete();
            if (context.mounted) {
              UiUtils.showPopup(context, "Record deleted");
            }
          }
        },
      ),
    );
  }
}
