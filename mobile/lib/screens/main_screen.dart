import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../models/temple.dart';
import '../services/api_service.dart';
import '../services/database_service.dart';
import '../services/location_service.dart';
import '../widgets/temple_card.dart';

class MainScreen extends StatefulWidget {
  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final _searchController = TextEditingController();
  final _apiService = ApiService();
  final _dbService = DatabaseService();
  final _locationService = LocationService();
  List<Temple> _temples = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      final position = await _locationService.getCurrentLocation();
      if (position != null) {
        _temples = await _dbService.getNearbyTemples(
          position.latitude,
          position.longitude,
          100.0, // 10km radius
        );
      }
      
      if (_temples.isEmpty) {
        _temples = await _apiService.getTemples();
        for (var temple in _temples) {
          await _dbService.saveTemple(temple);
        }
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _performSearch(String query) async {
    setState(() => _isLoading = true);
    try {
      if (query.isEmpty) {
        await _loadInitialData();
      } else {
        _temples = await _apiService.searchTemples(query);
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Search temples...',
            border: InputBorder.none,
            hintStyle: TextStyle(color: Colors.white70),
          ),
          style: TextStyle(color: Colors.white),
          onSubmitted: _performSearch,
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: _temples.length,
              itemBuilder: (context, index) {
                final temple = _temples[index];
                return TempleCard(temple: temple);
              },
            ),
    );
  }
}
