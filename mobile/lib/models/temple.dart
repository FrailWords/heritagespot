class Temple {
  final String id;
  final String name;
  final TempleLocation location;
  final History history;
  final Architecture architecture;
  final List<Deity> deities;
  final VisitingInfo visitingInfo;
  final Significance significance;
  final List<Festival> festivals;
  final List<CommonQuery> commonQueries;

  Temple({
    required this.id,
    required this.name,
    required this.location,
    required this.history,
    required this.architecture,
    required this.deities,
    required this.visitingInfo,
    required this.significance,
    required this.festivals,
    required this.commonQueries,
  });

  factory Temple.fromJson(Map<String, dynamic> json) {
    return Temple(
      id: json['id'],
      name: json['name'],
      location: TempleLocation.fromJson(json['location']),
      history: History.fromJson(json['history']),
      architecture: Architecture.fromJson(json['architecture']),
      deities: (json['deities'] as List).map((d) => Deity.fromJson(d)).toList(),
      visitingInfo: VisitingInfo.fromJson(json['visiting_info']),
      significance: Significance.fromJson(json['significance']),
      festivals:
          (json['festivals'] as List).map((f) => Festival.fromJson(f)).toList(),
      commonQueries:
          (json['common_queries'] as List)
              .map((q) => CommonQuery.fromJson(q))
              .toList(),
    );
  }

  // Brief description for temple card
  String get brief => significance.religious;
}

class TempleLocation {
  final double latitude;
  final double longitude;
  final int elevation;
  final String address;
  final Map<String, String> directionalSignificance;
  final List<String> nearbyLandmarks;

  TempleLocation({
    required this.latitude,
    required this.longitude,
    required this.elevation,
    required this.address,
    required this.directionalSignificance,
    required this.nearbyLandmarks,
  });

  factory TempleLocation.fromJson(Map<String, dynamic> json) {
    return TempleLocation(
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
      origin: json['origin'],
      keyEvents:
          (json['key_events'] as List)
              .map((e) => KeyEvent.fromJson(e))
              .toList(),
      mythology: List<String>.from(json['mythology']),
    );
  }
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
      style: json['style'],
      mainStructures:
          (json['main_structures'] as List)
              .map((s) => Structure.fromJson(s))
              .toList(),
      conservationStatus: json['conservation_status'],
    );
  }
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
    // Check the type of special_days and handle accordingly
    String specialDaysString;

    if (json['special_days'] is Map) {
      // Convert the map to the string format your code expects
      final Map<String, dynamic> specialDaysMap = json['special_days'];
      specialDaysString = specialDaysMap.entries
          .map((entry) => '${entry.key}:${entry.value}')
          .join('|');
    } else {
      specialDaysString = json['special_days'] as String;
    }

    return Deity(
      name: json['name'],
      description: json['description'],
      significance: json['significance'],
      forms: List<String>.from(json['forms']),
      specialDays: parseSpecialDays(specialDaysString),
    );
  }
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
      timings: (json['timings'] as Map<String, dynamic>).map(
        (k, v) => MapEntry(k, Timing.fromJson(v)),
      ),
      dressCode: (json['dress_code'] as Map<String, dynamic>).map(
        (k, v) => MapEntry(k, List<String>.from(v)),
      ),
      guidelines: List<String>.from(json['guidelines']),
      accessibility: (json['accessibility'] as Map<String, dynamic>).map(
        (k, v) => MapEntry(k, List<String>.from(v)),
      ),
    );
  }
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
      open: json['open'],
      close: json['close'],
      specialRituals: List<String>.from(json['special_rituals']),
    );
  }
}

class Significance {
  final String religious;
  final String architectural;
  final String cultural;
  final List<String> specialFeatures;

  Significance({
    required this.religious,
    required this.architectural,
    required this.cultural,
    required this.specialFeatures,
  });

  factory Significance.fromJson(Map<String, dynamic> json) {
    return Significance(
      religious: json['religious'],
      architectural: json['architectural'],
      cultural: json['cultural'],
      specialFeatures: List<String>.from(json['special_features']),
    );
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
      category: json['category'],
    );
  }
}

extension TempleJson on Temple {
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'location': location.toJson(),
    'history': history.toJson(),
    'architecture': architecture.toJson(),
    'deities': deities.map((d) => d.toJson()).toList(),
    'visiting_info': visitingInfo.toJson(),
    'significance': significance.toJson(),
    'festivals': festivals.map((f) => f.toJson()).toList(),
    'common_queries': commonQueries.map((q) => q.toJson()).toList(),
  };
}

extension TempleLocationJson on TempleLocation {
  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'elevation': elevation,
    'address': address,
    'directional_significance': directionalSignificance,
    'nearby_landmarks': nearbyLandmarks,
  };
}

// Add these extensions to your temple.dart file

extension HistoryJson on History {
  Map<String, dynamic> toJson() => {
    'origin': origin,
    'key_events': keyEvents.map((e) => e.toJson()).toList(),
    'mythology': mythology,
  };
}

extension KeyEventJson on KeyEvent {
  Map<String, dynamic> toJson() => {
    'date': date,
    'event': event,
    'significance': significance,
  };
}

extension ArchitectureJson on Architecture {
  Map<String, dynamic> toJson() => {
    'style': style,
    'main_structures': mainStructures.map((s) => s.toJson()).toList(),
    'conservation_status': conservationStatus,
  };
}

extension StructureJson on Structure {
  Map<String, dynamic> toJson() => {
    'name': name,
    'description': description,
    'significance': significance,
    'features': features,
  };
}

extension DeityJson on Deity {
  Map<String, dynamic> toJson() => {
    'name': name,
    'description': description,
    'significance': significance,
    'forms': forms,
    'special_days': specialDays,
  };
}

extension VisitingInfoJson on VisitingInfo {
  Map<String, dynamic> toJson() => {
    'timings': timings.map((key, value) => MapEntry(key, value.toJson())),
    'dress_code': dressCode,
    'guidelines': guidelines,
    'accessibility': accessibility,
  };
}

extension TimingJson on Timing {
  Map<String, dynamic> toJson() => {
    'open': open,
    'close': close,
    'special_rituals': specialRituals,
  };
}

extension SignificanceJson on Significance {
  Map<String, dynamic> toJson() => {
    'religious': religious,
    'architectural': architectural,
    'cultural': cultural,
    'special_features': specialFeatures,
  };
}

extension FestivalJson on Festival {
  Map<String, dynamic> toJson() => {
    'name': name,
    'timing': timing,
    'duration': duration,
    'description': description,
    'significance': significance,
  };
}

extension CommonQueryJson on CommonQuery {
  Map<String, dynamic> toJson() => {
    'question': question,
    'answer': answer,
    'category': category,
  };
}
