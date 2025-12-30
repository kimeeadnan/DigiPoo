import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart'; // For debugPrint

class ApiService {
  // 💡 Updated to the URL provided by the user
  static const String baseUrl =
      'https://cat-health-api-23953676424.us-central1.run.app';

  static Future<dynamic> predict(String imageUrl, String symptoms) async {
    final uri = Uri.parse('$baseUrl/predict');
    debugPrint("📡 Calling API: $uri");
    debugPrint("📦 Payload: {image_url: $imageUrl, symptoms: $symptoms}");

    try {
      final response = await http.post(
        uri,
        headers: {
          "Content-Type": "application/json",
          "accept": "application/json",
        },
        body: json.encode({
          "image_url": imageUrl,
          "symptoms": symptoms,
        }),
      ).timeout(const Duration(seconds: 30));

      debugPrint("📥 Response Code: ${response.statusCode}");
      debugPrint("📄 Response Body: ${response.body}");

      if (response.statusCode == 200) {
        // The API might return a raw string (e.g. "Type 4") or a JSON object.
        // We try to decode JSON, but fallback to the raw body string.
        try {
          return json.decode(response.body);
        } catch (e) {
          // If it's not JSON, it's likely the raw prediction string (e.g. "Healthy")
          // Remove quotes if present
          String cleanBody = response.body.replaceAll('"', '');
          return {"prediction": cleanBody}; // Wrap in a map for consistency
        }
      } else {
        throw Exception('Prediction failed: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      debugPrint("❌ API Error: $e");
      rethrow;
    }
  }
}
