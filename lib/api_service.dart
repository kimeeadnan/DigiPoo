import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl =
      'https://cat-backend-23953676424.asia-southeast1.run.app';

  // Send text instead of file
  static Future<Map<String, dynamic>> predict(String text) async {
    final response = await http.post(
      Uri.parse('$baseUrl/predict'),
      headers: {"Content-Type": "application/json"},
      body: json.encode({"text": text}),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Prediction failed with status: ${response.statusCode}');
    }
  }
}
