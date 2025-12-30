import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class HistoryDetailPage extends StatelessWidget {
  final Map<String, dynamic> data;
  const HistoryDetailPage({super.key, required this.data});

  // 💡 PDF Generation Logic
  Future<void> _generatePdf() async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        build: (pw.Context context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Header(level: 0, child: pw.Text("DigiPoo Pet Health Report")),
            pw.SizedBox(height: 20),
            pw.Text(
              "Analysis Date: ${data['timestamp']?.toDate().toString() ?? 'N/A'}",
            ),
            pw.Text("Result Status: ${data['status']}"),
            pw.Divider(),
            pw.Bullet(text: "Color: ${data['color']}"),
            pw.Bullet(text: "Shape: ${data['shape']}"),
            pw.Bullet(text: "Consistency: ${data['consistency']}"),
            pw.SizedBox(height: 40),
            pw.Text(
              "Note: Please consult with your veterinarian for professional advice.",
            ),
          ],
        ),
      ),
    );
    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Analysis Report"),
        actions: [
          IconButton(icon: const Icon(Icons.download), onPressed: _generatePdf),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Large Preview of the Stool Sample
            Image.network(
              data['imageUrl'],
              width: double.infinity,
              height: 350,
              fit: BoxFit.cover,
            ),

            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Analysis Details",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const Divider(),
                  _buildDetailTile("Summary", data['summary'] ?? "Completed"),
                  _buildDetailTile(
                    "Status",
                    data['status'],
                    valColor: Colors.green,
                  ),
                  _buildDetailTile("Color", data['color']),
                  _buildDetailTile("Shape", data['shape']),
                  _buildDetailTile("Consistency", data['consistency']),

                  const SizedBox(height: 40),

                  // Big Download Button
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      onPressed: _generatePdf,
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text("SAVE AS PDF REPORT"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailTile(
    String label,
    String value, {
    Color valColor = Colors.black,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16, color: Colors.grey)),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: valColor,
            ),
          ),
        ],
      ),
    );
  }
}
