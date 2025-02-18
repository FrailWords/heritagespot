class Temple {
  final String id;
  final String name;
  final TempleLocation location;
  final String thumbnail;
  final String brief;
  Map<String, dynamic>? fullData;

  Temple({
    required this.id,
    required this.name,
    required this.location,
    required this.thumbnail,
    required this.brief,
    this.fullData,
  });

  factory Temple.fromJson(Map<String, dynamic> json) {
    return Temple(
      id: json['id'],
      name: json['name'],
      location: TempleLocation.fromJson(json['location']),
      thumbnail: json['thumbnail'] ?? '',
      brief: json['brief'] ?? '',
      fullData: json['fullData'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'location': location.toJson(),
    'thumbnail': thumbnail,
    'brief': brief,
    'fullData': fullData,
  };
}

class TempleLocation {
  final double latitude;
  final double longitude;
  final String address;

  TempleLocation({
    required this.latitude,
    required this.longitude,
    required this.address,
  });

  factory TempleLocation.fromJson(Map<String, dynamic> json) {
    return TempleLocation(
      latitude: json['latitude'],
      longitude: json['longitude'],
      address: json['address'],
    );
  }

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'address': address,
  };
}
