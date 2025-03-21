class HeritageSite {
  final String id;
  final String name;
  final String type; // Added type field: "temple", "mosque", "church", "fort", etc.
  final Location location;
  final History history;
  final Architecture architecture;
  final List<Deity> deities; // For temples
  final List<Saint> saints; // For
  // churches and some mosques
  final List<HistoricalFigure> historicalFigures; // For forts and palaces
  final VisitingInfo visitingInfo;
  final Significance significance;
  final List<Festival> festivals;
  final List<CommonQuery> commonQueries;

  HeritageSite({
    required this.id,
    required this.name,
    required this.type,
    required this.location,
    required this.history,
    required this.architecture,
    this.deities = const [], // Optional for non-temple sites
    this.saints = const [], // Optional for non-church sites
    this.historicalFigures = const [], // Optional for non-historical sites
    required this.visitingInfo,
    required this.significance,
    required this.festivals,
    required this.commonQueries,
  });

  factory HeritageSite.fromJson(Map<String, dynamic> json) {
    return HeritageSite(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      type: json['type'] ?? 'temple',
      location: Location.fromJson(json['location'] ?? {}),
      history: History.fromJson(json['history'] ?? {}),
      architecture: Architecture.fromJson(json['architecture'] ?? {}),
      deities: json['deities'] != null
          ? (json['deities'] as List).map((d) => Deity.fromJson(d)).toList()
          : [],
      saints: json['saints'] != null
          ? (json['saints'] as List).map((s) => Saint.fromJson(s)).toList()
          : [],
      historicalFigures: json['historical_figures'] != null
          ? (json['historical_figures'] as List).map((h) => HistoricalFigure.fromJson(h)).toList()
          : [],
      visitingInfo: VisitingInfo.fromJson(json['visiting_info'] ?? {}),
      significance: Significance.fromJson(json['significance'] ?? {}),
      festivals: json['festivals'] != null
          ? (json['festivals'] as List).map((f) => Festival.fromJson(f)).toList()
          : [],
      commonQueries: json['common_queries'] != null
          ? (json['common_queries'] as List).map((q) => CommonQuery.fromJson(q)).toList()
          : [],
    );
  }

  // Brief description for site card
  String get brief => significance.religious;

  // Helper method to check if site is a temple
  bool get isTemple => type == 'temple';

  // Helper method to check if site is a mosque
  bool get isMosque => type == 'mosque';

  // Helper method to check if site is a church
  bool get isChurch => type == 'church';

  // Helper method to check if site is a historical fort
  bool get isFort => type == 'fort';

// Add more helper methods as needed
}

class Location {
  final double latitude;
  final double longitude;
  final int elevation;
  final String address;
  final Map<String, String> directionalSignificance;
  final List<String> nearbyLandmarks;

  Location({
    required this.latitude,
    required this.longitude,
    required this.elevation,
    required this.address,
    required this.directionalSignificance,
    required this.nearbyLandmarks,
  });

  factory Location.fromJson(Map<String, dynamic> json) {
    return Location(
      latitude: json['latitude'],
      longitude: json['longitude'],
      elevation: json['elevation'],
      address: json['address'],
      directionalSignificance: Map<String, String>.from(
        json['directional_significance'],
      ),
      nearbyLandmarks: List<String>.from(json['nearby_landmarks']),
    );
  }

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'elevation': elevation,
    'address': address,
    'directional_significance': directionalSignificance,
    'nearby_landmarks': nearbyLandmarks,
  };
}

class History {
  final String origin;
  final List<KeyEvent> keyEvents;
  final List<String> mythology;

  History({
    required this.origin,
    required this.keyEvents,
    required this.mythology,
  });

  factory History.fromJson(Map<String, dynamic> json) {
    return History(
      origin: json['origin'] ?? '',
      keyEvents: json['key_events'] != null
          ? (json['key_events'] as List).map((e) => KeyEvent.fromJson(e)).toList()
          : [],
      mythology: json['mythology'] != null
          ? List<String>.from(json['mythology'])
          : [],
    );
  }

  Map<String, dynamic> toJson() => {
    'origin': origin,
    'key_events': keyEvents.map((e) => e.toJson()).toList(),
    'mythology': mythology,
  };
}

class KeyEvent {
  final String date;
  final String event;
  final String significance;

  KeyEvent({
    required this.date,
    required this.event,
    required this.significance,
  });

  factory KeyEvent.fromJson(Map<String, dynamic> json) {
    return KeyEvent(
      date: json['date'],
      event: json['event'],
      significance: json['significance'],
    );
  }

  Map<String, dynamic> toJson() => {
    'date': date,
    'event': event,
    'significance': significance,
  };
}

class Architecture {
  final String style;
  final List<Structure> mainStructures;
  final String conservationStatus;

  Architecture({
    required this.style,
    required this.mainStructures,
    required this.conservationStatus,
  });

  factory Architecture.fromJson(Map<String, dynamic> json) {
    return Architecture(
      style: json['style'] ?? '',
      mainStructures: json['main_structures'] != null
          ? (json['main_structures'] as List).map((s) => Structure.fromJson(s)).toList()
          : [],
      conservationStatus: json['conservation_status'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'style': style,
    'main_structures': mainStructures.map((s) => s.toJson()).toList(),
    'conservation_status': conservationStatus,
  };
}

class Structure {
  final String name;
  final String description;
  final String significance;
  final List<String> features;

  Structure({
    required this.name,
    required this.description,
    required this.significance,
    required this.features,
  });

  factory Structure.fromJson(Map<String, dynamic> json) {
    return Structure(
      name: json['name'],
      description: json['description'],
      significance: json['significance'],
      features: List<String>.from(json['features']),
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'description': description,
    'significance': significance,
    'features': features,
  };
}

class Deity {
  final String name;
  final String description;
  final String significance;
  final List<String> forms;
  final Map<String, String> specialDays;

  Deity({
    required this.name,
    required this.description,
    required this.significance,
    required this.forms,
    required this.specialDays,
  });

  static Map<String, String> parseSpecialDays(String specialDaysString) {
    final Map<String, String> result = {};

    try {
      // Split by pipe to get individual day-description pairs
      final pairs = specialDaysString.split('|');

      for (var pair in pairs) {
        // Split each pair by colon to separate key and value
        final parts = pair.split(':');
        if (parts.length == 2) {
          result[parts[0]] = parts[1];
        }
      }
    } catch (e) {
      print('Error parsing special days: $e');
    }

    return result;
  }

  factory Deity.fromJson(Map<String, dynamic> json) {
    Map<String, String> specialDays = {};

    if (json['special_days'] is Map) {
      specialDays = Map<String, String>.from(json['special_days']);
    } else if (json['special_days'] is String) {
      specialDays = parseSpecialDays(json['special_days']);
    }

    return Deity(
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      significance: json['significance'] ?? '',
      forms: json['forms'] != null ? List<String>.from(json['forms']) : [],
      specialDays: specialDays,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'description': description,
    'significance': significance,
    'forms': forms,
    'special_days': specialDays,
  };
}


class Saint {
  final String name;
  final String description;
  final String significance;
  final String period; // Historical period
  final Map<String, String> specialDays;

  Saint({
    required this.name,
    required this.description,
    required this.significance,
    required this.period,
    required this.specialDays,
  });

  factory Saint.fromJson(Map<String, dynamic> json) {
    Map<String, String> specialDays = {};

    if (json['special_days'] is Map) {
      specialDays = Map<String, String>.from(json['special_days']);
    } else if (json['special_days'] is String) {
      specialDays = Deity.parseSpecialDays(json['special_days']);
    }

    return Saint(
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      significance: json['significance'] ?? '',
      period: json['period'] ?? '',
      specialDays: specialDays,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'description': description,
    'significance': significance,
    'period': period,
    'special_days': specialDays,
  };
}

class HistoricalFigure {
  final String name;
  final String title;
  final String period;
  final String description;
  final String significance;

  HistoricalFigure({
    required this.name,
    required this.title,
    required this.period,
    required this.description,
    required this.significance,
  });

  factory HistoricalFigure.fromJson(Map<String, dynamic> json) {
    return HistoricalFigure(
      name: json['name'],
      title: json['title'] ?? json['role'] ?? '',
      period: json['period'],
      description: json['description'] ?? json['contribution'] ?? '',
      significance: json['significance'] ?? json['historical_significance'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'title': title,
    'period': period,
    'description': description,
    'significance': significance,
  };
}

class VisitingInfo {
  final Map<String, Timing> timings;
  final Map<String, List<String>> dressCode;
  final List<String> guidelines;
  final Map<String, List<String>> accessibility;

  VisitingInfo({
    required this.timings,
    required this.dressCode,
    required this.guidelines,
    required this.accessibility,
  });

  factory VisitingInfo.fromJson(Map<String, dynamic> json) {
    return VisitingInfo(
      timings: json['timings'] != null
          ? (json['timings'] as Map<String, dynamic>).map(
            (k, v) => MapEntry(k, Timing.fromJson(v)),
      )
          : {},
      dressCode: json['dress_code'] != null
          ? (json['dress_code'] as Map<String, dynamic>).map(
            (k, v) => MapEntry(k, List<String>.from(v)),
      )
          : {},
      guidelines: json['guidelines'] != null
          ? List<String>.from(json['guidelines'])
          : [],
      accessibility: json['accessibility'] != null
          ? (json['accessibility'] as Map<String, dynamic>).map(
            (k, v) => MapEntry(k, List<String>.from(v)),
      )
          : {},
    );
  }

  Map<String, dynamic> toJson() => {
    'timings': timings.map((key, value) => MapEntry(key, value.toJson())),
    'dress_code': dressCode,
    'guidelines': guidelines,
    'accessibility': accessibility,
  };
}


class Timing {
  final String open;
  final String close;
  final List<String> specialRituals;

  Timing({
    required this.open,
    required this.close,
    required this.specialRituals,
  });

  factory Timing.fromJson(Map<String, dynamic> json) {
    return Timing(
      open: json['open'] ?? '',
      close: json['close'] ?? '',
      specialRituals: json['special_rituals'] != null
          ? List<String>.from(json['special_rituals'])
          : [],
    );
  }

  Map<String, dynamic> toJson() => {
    'open': open,
    'close': close,
    'special_rituals': specialRituals,
  };
}

class Significance {
  final String religious;
  final String architectural;
  final String cultural;
  final String? historical; // New field for historical sites
  final String? archaeological; // New field for archaeological sites
  final List<String> specialFeatures;

  Significance({
    required this.religious,
    required this.architectural,
    required this.cultural,
    this.historical,
    this.archaeological,
    required this.specialFeatures,
  });

  factory Significance.fromJson(Map<String, dynamic> json) {
    return Significance(
      religious: json['religious'] ?? '',
      architectural: json['architectural'] ?? '',
      cultural: json['cultural'] ?? '',
      historical: json['historical'],
      archaeological: json['archaeological'],
      specialFeatures: json['special_features'] != null
          ? List<String>.from(json['special_features'])
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    final map = {
      'religious': religious,
      'architectural': architectural,
      'cultural': cultural,
      'special_features': specialFeatures,
    };

    if (historical != null) map['historical'] = historical as Object;
    if (archaeological != null) map['archaeological'] = archaeological as Object;

    return map;
  }
}

class Festival {
  final String name;
  final String timing;
  final String duration;
  final String description;
  final String significance;

  Festival({
    required this.name,
    required this.timing,
    required this.duration,
    required this.description,
    required this.significance,
  });

  factory Festival.fromJson(Map<String, dynamic> json) {
    return Festival(
      name: json['name'],
      timing: json['timing'],
      duration: json['duration'],
      description: json['description'],
      significance: json['significance'],
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'timing': timing,
    'duration': duration,
    'description': description,
    'significance': significance,
  };
}


class CommonQuery {
  final String question;
  final String answer;
  final String category;

  CommonQuery({
    required this.question,
    required this.answer,
    required this.category,
  });

  factory CommonQuery.fromJson(Map<String, dynamic> json) {
    return CommonQuery(
      question: json['question'],
      answer: json['answer'],
      category: json['category'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'question': question,
    'answer': answer,
    'category': category,
  };
}

