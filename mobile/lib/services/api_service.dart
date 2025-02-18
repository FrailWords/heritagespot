import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/temple.dart';

class ApiService {
  static const String baseUrl = 'http://10.0.2.2:8000/api/v1'; // For Android emulator

  Future<List<Temple>> getTemples() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/temples'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => Temple.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      print('Error fetching temples: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> getTempleDetails(String templeId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/temples/$templeId'));
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      print('Error fetching temple details: $e');
      return null;
    }
  }

  Future<List<Temple>> searchTemples(String query) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/temples/search?q=$query'),
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => Temple.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      print('Error searching temples: $e');
      return [];
    }
  }
}
