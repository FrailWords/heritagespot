import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/temple.dart';

class ApiService {
  Future<List<Temple>> getTemples() async {
    try {
      final response = await http.get(Uri.parse('${AppConfig.apiUrl}/temples'));
      if (response.statusCode == 200) {
        print("📥 API Response: ${response.body}");  // Let's see what we're getting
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
      final response = await http.get(Uri.parse('${AppConfig.apiUrl}/temples/$templeId/detail'));
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      print('Error fetching temple details: $e');
      return null;
    }
  }

  Future<List<Temple>> searchTemples(
      String query, {
        double? lat,
        double? lon,
        double? radius,
      }) async {
    try {
      final queryParams = {
        'q': query,
        if (lat != null) 'lat': lat.toString(),
        if (lon != null) 'lon': lon.toString(),
        if (radius != null) 'radius': radius.toString(),
      };

      final uri = Uri.parse('${AppConfig.apiUrl}/temples/search').replace(
        queryParameters: queryParams,
      );

      final response = await http.get(uri);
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
