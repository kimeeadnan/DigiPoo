import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // 💡 Import FirebaseAuth

import 'package:digipoo/utils/ui_utils.dart'; // 💡 Import UiUtils

class AnalysisResultPage extends StatefulWidget {
  final String imageUrl;
  final Map<String, dynamic> analysisData;
  final bool isFromHistory;

  const AnalysisResultPage({
    super.key,
    required this.imageUrl,
    required this.analysisData,
    this.isFromHistory = false,
  });

  @override
  State<AnalysisResultPage> createState() => _AnalysisResultPageState();
}

class _AnalysisResultPageState extends State<AnalysisResultPage> {
  bool _isGenerating = false;

  // 📄 PDF GENERATION LOGIC
  Future<void> _generatePdf() async {
    setState(() => _isGenerating = true);
    final pdf = pw.Document();

    try {
      // 1. Download the image bytes
      final response = await http.get(Uri.parse(widget.imageUrl));
      final imageBytes = response.bodyBytes;
      final image = pw.MemoryImage(imageBytes);

      // 2. 💡 PRE-FETCH PET DETAILS (Since PDF widgets don't support FutureBuilder)
      String breed = "Unknown";
      String age = "N/A";
      String weight = "N/A";

      if (widget.analysisData['petId'] != null) {
        try {
          final petSnap = await FirebaseFirestore.instance
              .collection('users')
              .doc(FirebaseAuth.instance.currentUser?.uid)
              .collection('pets')
              .doc(widget.analysisData['petId'])
              .get();

          if (petSnap.exists) {
            final data = petSnap.data();
            breed = data?['breed'] ?? "Unknown";
            age = "${data?['age'] ?? 'N/A'} years";
            weight = "${data?['weight'] ?? 'N/A'} kg";
          }
        } catch (e) {
          debugPrint("Error fetching pet details for PDF: $e");
        }
      }

      // 3. Build the PDF Layout
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Padding(
              padding: const pw.EdgeInsets.all(30),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    "DigiPoo Pet Health Report",
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 5),
                  pw.Text(
                    "Generated on: ${DateTime.now().toString().substring(0, 16)}",
                  ),
                  pw.Divider(thickness: 1),
                  pw.SizedBox(height: 10),

                  // 💡 PATIENT DETAILS SECTION (Using pre-fetched data)
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        "Patient Details",
                        style: pw.TextStyle(
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromInt(0xFF1565C0), // Blue
                        ),
                      ),
                      pw.SizedBox(height: 5),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          _buildPdfDetailRow(
                              "Name", widget.analysisData['petName'] ?? "Unknown"),
                          _buildPdfDetailRow("Breed", breed),
                          _buildPdfDetailRow("Age", age),
                          _buildPdfDetailRow("Weight", weight),
                        ],
                      ),
                      pw.SizedBox(height: 10),
                      pw.Divider(thickness: 0.5, color: PdfColors.grey300),
                    ],
                  ),
                  pw.SizedBox(height: 10),

                  // Image Section
                  pw.Center(
                    child: pw.Container(
                      height: 300,
                      width: 400,
                      child: pw.Image(image, fit: pw.BoxFit.contain),
                    ),
                  ),
                  pw.SizedBox(height: 30),

                  // 💡 ANALYSIS SUMMARY
                  pw.Text(
                    "Analysis Summary",
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),

                  // 💡 DYNAMIC STATUS COLOR
                  pw.RichText(
                    text: pw.TextSpan(
                      children: [
                        const pw.TextSpan(
                            text: "Status: ", style: pw.TextStyle(fontSize: 14)),
                        pw.TextSpan(
                          text: widget.analysisData['status'],
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                            color: widget.analysisData['status']
                                    .toString()
                                    .toLowerCase()
                                    .contains('healthy')
                                ? PdfColor.fromInt(0xFF388E3C) // Dark Green
                                : PdfColor.fromInt(0xFFD32F2F), // Red
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 5),

                  // 💡 CONFIDENCE SCORE
                  if (widget.analysisData['confidence'] != null &&
                      widget.analysisData['confidence'] != "N/A")
                    pw.Text(
                      "Confidence: ${widget.analysisData['confidence']}",
                      style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
                    ),

                  // 💡 REMOVED Color, Shape, Consistency as requested
                  pw.SizedBox(height: 10),

                  // 💡 RECOMMENDATION SECTION
                  pw.SizedBox(height: 20),

                  // 💡 RECOMMENDATION SECTION
                  // 💡 RECOMMENDATION SECTION (Always show if not Unidentified)
                  if (widget.analysisData['status'].toString().toLowerCase() != 'unidentified') ...[
                     pw.Container(
                      width: double.infinity, // Ensure full width
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        color: PdfColor.fromInt(0xFFE3F2FD), // Light Blue
                        borderRadius: pw.BorderRadius.circular(8),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            "Recommendation:",
                            style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColor.fromInt(0xFF1565C0)),
                          ),
                          pw.SizedBox(height: 5),
                          pw.Text(
                            widget.analysisData['recommendation'] ?? "Consult a veterinarian for detailed advice.", // Fallback text
                            style: const pw.TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                     // Unidentified Message
                     pw.Container(
                      width: double.infinity,
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        color: PdfColor.fromInt(0xFFFFEBEE), // Light Red
                        borderRadius: pw.BorderRadius.circular(8),
                      ),
                      child: pw.Text(
                        "Image could not be detected. Please provide a clearer image.",
                        style: const pw.TextStyle(fontSize: 11, color: PdfColor.fromInt(0xFFD32F2F)),
                      ),
                    ),
                  ],

                  pw.Spacer(),
                  pw.Divider(),
                  pw.Text(
                    "Note: This report is for informational purposes only. Consult a veterinarian for medical diagnosis.",
                    style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
                  ),
                ],
              ),
            );
          },
        ),
      );

      // 3. Open Print/Save UI
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
        name: 'DigiPoo_Report.pdf',
      );
    } catch (e) {
      debugPrint("PDF Error: $e");
    } finally {
      setState(() => _isGenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F3EA),
      appBar: AppBar(
        title: Text(widget.isFromHistory ? "Analysis Detail" : "Scan Result"),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          // 💡 HIDE PRINT IF UNIDENTIFIED
          if (widget.isFromHistory &&
              widget.analysisData['status']
                      .toString()
                      .toLowerCase() !=
                  'unidentified')
            IconButton(
              icon: _isGenerating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.print, color: Colors.black),
              onPressed: _isGenerating ? null : _generatePdf,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // --- SCREEN UI: Image Preview ---
            Hero(
              tag: widget.imageUrl,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.network(
                  widget.imageUrl,
                  height: 250,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 30),

            // --- SCREEN UI: Analysis Card ---
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Text(
                    "OVERALL STATUS",
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  if (widget.analysisData['petName'] != null) ...[
                    Text(
                      "For ${widget.analysisData['petName']}",
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.black87,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 5),
                  ],
                  Text(
                    widget.analysisData['status'],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      // 💡 Dynamic Color: Green if Healthy, Red otherwise
                      color: widget.analysisData['status']
                                  .toString()
                                  .toLowerCase()
                                  .contains('healthy')
                          ? const Color(0xFFB7D532)
                          : Colors.redAccent,
                    ),
                  ),
                   const SizedBox(height: 8),
                  // 💡 CONFIDENCE SCORE
                  if (widget.analysisData['confidence'] != null &&
                      widget.analysisData['confidence'] != "N/A")
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "Confidence: ${widget.analysisData['confidence']}",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                  const Divider(height: 30),
                  
                  // 💡 Conditionally Show Detailed Info tiles
                  if (widget.analysisData['color'] != 'Not Provided' && 
                      widget.analysisData['color'] != 'Auto-Detected') 
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildInfoTile("Color", widget.analysisData['color'] ?? "N/A"),
                      _buildInfoTile("Shape", widget.analysisData['shape'] ?? "N/A"),
                    ],
                  ),
                  // 💡 RECOMMENDATION SECTION
                  if (widget.analysisData['recommendation'] != null) ...[
                    const Divider(height: 30),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.blue.shade100),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.health_and_safety, color: Colors.blue),
                              SizedBox(width: 8),
                              Text("Recommendation",
                                  style: TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.analysisData['status'].toString().toLowerCase() == 'unidentified'
                                ? "Image could not be detect, please provide clearer image."
                                : widget.analysisData['recommendation'],
                            style: const TextStyle(height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 40),

            // --- SCREEN UI: Buttons ---
            if (widget.isFromHistory) ...[
              // 💡 HIDE DOWNLOAD BUTTON IF UNIDENTIFIED
              if (widget.analysisData['status']
                      .toString()
                      .toLowerCase() !=
                  'unidentified') ...[
                ElevatedButton.icon(
                  onPressed: _isGenerating ? null : _generatePdf,
                  icon: const Icon(Icons.picture_as_pdf),
                  label: Text(
                    _isGenerating ? "GENERATING..." : "DOWNLOAD PDF REPORT",
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 55),
                    backgroundColor: const Color(0xFFB7D532),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
              ],
              TextButton.icon(
                onPressed: () async {
                  final confirm = await UiUtils.showConfirmDialog(
                    context,
                    "Delete Record",
                    "Are you sure you want to delete this analysis record?",
                  );
                  if (confirm && context.mounted) {
                    Navigator.pop(context, 'delete');
                  }
                },
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                label: const Text(
                  "DELETE RECORD",
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ] else ...[
              ElevatedButton(
                onPressed: () =>
                    Navigator.popUntil(context, (route) => route.isFirst),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 55),
                  backgroundColor: const Color(0xFFB7D532),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text("BACK TO DASHBOARD"),
              ),
              const SizedBox(height: 15),
              OutlinedButton(
                onPressed: () => Navigator.pop(context, 'history'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 55),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text("VIEW IN HISTORY"),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.grey)),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ],
    );
  }

  // 💡 HELPERS FOR PDF
  pw.Widget _buildPdfDetailRow(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label, style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 10)),
        pw.Text(value, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
      ],
    );
  }
}
