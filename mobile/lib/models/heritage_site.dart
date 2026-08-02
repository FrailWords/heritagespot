import '../utils/strings.dart';

class HeritageSite {
  final String id;
  final String name;
  final String type; // "temple", "mosque", "gurdwara", "fort", etc. — granular
  final String tradition; // "hindu", "islamic", "sikh", "buddhist", etc.
  final String typeGroup; // small stable set the chip bar renders, e.g. "forts_palaces"
  final Location location;
  final History history;
  final Architecture architecture;
  final List<Deity> deities;
  final List<Saint> saints;
  final List<HistoricalFigure> historicalFigures;
  final VisitingInfo visitingInfo;
  final Significance significance;
  final List<Festival> festivals;
  final List<CommonQuery> commonQueries;

  HeritageSite({
    required this.id,
    required this.name,
    required this.type,
    this.tradition = '',
    this.typeGroup = 'monuments_heritage',
    required this.location,
    required this.history,
    required this.architecture,
    this.deities = const [],
    this.saints = const [],
    this.historicalFigures = const [],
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
      tradition: json['tradition'] ?? '',
      typeGroup: json['type_group'] ?? 'monuments_heritage',
      location: Location.fromJson(json['location'] ?? {}),
      history: History.fromJson(json['history'] ?? {}),
      architecture: Architecture.fromJson(json['architecture'] ?? {}),
      deities:
          json['deities'] != null
              ? (json['deities'] as List).map((d) => Deity.fromJson(d)).toList()
              : [],
      saints:
          json['saints'] != null
              ? (json['saints'] as List).map((s) => Saint.fromJson(s)).toList()
              : [],
      historicalFigures:
          json['historical_figures'] != null
              ? (json['historical_figures'] as List)
                  .map((h) => HistoricalFigure.fromJson(h))
                  .toList()
              : [],
      visitingInfo: VisitingInfo.fromJson(json['visiting_info'] ?? {}),
      significance: Significance.fromJson(json['significance'] ?? {}),
      festivals:
          json['festivals'] != null
              ? (json['festivals'] as List)
                  .map((f) => Festival.fromJson(f))
                  .toList()
              : [],
      commonQueries:
          json['common_queries'] != null
              ? (json['common_queries'] as List)
                  .map((q) => CommonQuery.fromJson(q))
                  .toList()
              : [],
    );
  }

  // Brief description for site card
  String get brief {
    // If religious significance is available, use it
    if (significance.religious.isNotEmpty) {
      return significance.religious;
    }
    // Otherwise, try other significance fields in order of priority
    else if (significance.historical != null &&
        significance.historical!.isNotEmpty) {
      return significance.historical!;
    } else if (significance.architectural.isNotEmpty) {
      return significance.architectural;
    } else if (significance.cultural.isNotEmpty) {
      return significance.cultural;
    } else if (significance.archaeological != null &&
        significance.archaeological!.isNotEmpty) {
      return significance.archaeological!;
    } else if (significance.educational != null &&
        significance.educational!.isNotEmpty) {
      return significance.educational!;
    } else {
      return ''; // Return empty string if no significance data is available
    }
  }

  Map<String, String> get allSignificanceFields {
    final Map<String, String> fields = {
      'religious': significance.religious,
      'architectural': significance.architectural,
      'cultural': significance.cultural,
    };

    if (significance.historical != null &&
        significance.historical!.isNotEmpty) {
      fields['historical'] = significance.historical!;
    }

    if (significance.archaeological != null &&
        significance.archaeological!.isNotEmpty) {
      fields['archaeological'] = significance.archaeological!;
    }

    if (significance.educational != null &&
        significance.educational!.isNotEmpty) {
      fields['educational'] = significance.educational!;
    }

    return fields;
  }

  // Helper method to check if site is a temple
  bool get isTemple => type == 'temple';

  // Helper method to check if site is a mosque
  bool get isMosque => type == 'mosque';

  // Helper method to check if site is a church
  bool get isChurch => type == 'church';

  // Helper method to check if site is a monument (includes forts, palaces, etc.)
  bool get isMonument => type == 'monument';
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
  final List<HistoricalKeyEvent> keyEvents;
  final List<String> mythology;

  History({
    required this.origin,
    required this.keyEvents,
    required this.mythology,
  });

  factory History.fromJson(Map<String, dynamic> json) {
    return History(
      origin: json['origin'] ?? '',
      keyEvents:
          json['key_events'] != null
              ? (json['key_events'] as List)
                  .map((e) => HistoricalKeyEvent.fromJson(e))
                  .toList()
              : [],
      mythology:
          json['mythology'] != null ? List<String>.from(json['mythology']) : [],
    );
  }

  Map<String, dynamic> toJson() => {
    'origin': origin,
    'key_events': keyEvents.map((e) => e.toJson()).toList(),
    'mythology': mythology,
  };
}

class HistoricalKeyEvent {
  final String date;
  final String event;
  final String significance;

  HistoricalKeyEvent({
    required this.date,
    required this.event,
    required this.significance,
  });

  factory HistoricalKeyEvent.fromJson(Map<String, dynamic> json) {
    return HistoricalKeyEvent(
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
      mainStructures:
          json['main_structures'] != null
              ? (json['main_structures'] as List)
                  .map((s) => Structure.fromJson(s))
                  .toList()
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
      significance:
          json['significance'] ?? json['historical_significance'] ?? '',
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
  final Map<String, dynamic> timings;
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
    // Create a processed timings map that can handle various structures
    Map<String, dynamic> processedTimings = {};

    if (json['timings'] != null) {
      final timingsData = json['timings'];

      // Process each key in the timings object
      timingsData.forEach((key, value) {
        // Just store the value as-is, we'll handle it in the accessor methods
        processedTimings[key] = value;
      });
    }

    return VisitingInfo(
      timings: processedTimings,
      dressCode:
          json['dress_code'] != null
              ? (json['dress_code'] as Map<String, dynamic>).map(
                (k, v) => MapEntry(k, List<String>.from(v)),
              )
              : {},
      guidelines:
          json['guidelines'] != null
              ? List<String>.from(json['guidelines'])
              : [],
      accessibility:
          json['accessibility'] != null
              ? (json['accessibility'] as Map<String, dynamic>).map(
                (k, v) => MapEntry(k, List<String>.from(v)),
              )
              : {},
    );
  }

  Map<String, dynamic> toJson() => {
    'timings': timings,
    'dress_code': dressCode,
    'guidelines': guidelines,
    'accessibility': accessibility,
  };

  // Get opening time for a specific period
  String getOpeningTime(String period) {
    // First check if period exists
    if (!timings.containsKey(period)) {
      return AppStrings.get('not_specified', 'eng_Latn');
    }

    final periodData = timings[period];
    if (periodData is Map) {
      // Check for 'open' property
      if (periodData.containsKey('open')) {
        return periodData['open']?.toString() ??
            AppStrings.get('not_specified', 'eng_Latn');
      }

      // Check for 'service' property (for some church formats)
      if (periodData.containsKey('service')) {
        final serviceTime = periodData['service']?.toString() ?? '';
        if (serviceTime.contains('to')) {
          return serviceTime.split('to')[0].trim();
        }
        return serviceTime;
      }
    }

    return AppStrings.get('not_specified', 'eng_Latn');
  }

  // Get closing time for a specific period
  String getClosingTime(String period) {
    // First check if period exists
    if (!timings.containsKey(period)) {
      return AppStrings.get('not_specified', 'eng_Latn');
    }

    final periodData = timings[period];
    if (periodData is Map) {
      // Check for 'close' property
      if (periodData.containsKey('close')) {
        return periodData['close']?.toString() ??
            AppStrings.get('not_specified', 'eng_Latn');
      }

      // Check for 'service' property (for some church formats)
      if (periodData.containsKey('service')) {
        final serviceTime = periodData['service']?.toString() ?? '';
        if (serviceTime.contains('to')) {
          return serviceTime.split('to')[1].trim();
        }
        return AppStrings.get('not_specified', 'eng_Latn');
      }
    }

    return AppStrings.get('not_specified', 'eng_Latn');
  }

  // Get all services for a specific period - combines special_rituals, masses, etc.
  List<String> getAllServices(String period) {
    List<String> allServices = [];

    // Check if period exists
    if (!timings.containsKey(period)) {
      return allServices;
    }

    // Try to get special rituals/services
    final periodData = timings[period];
    if (periodData is Map) {
      // Check various possible keys for services
      if (periodData['special_rituals'] is List) {
        allServices.addAll(List<String>.from(periodData['special_rituals']));
      }
      if (periodData['special_services'] is List) {
        allServices.addAll(List<String>.from(periodData['special_services']));
      }
      if (periodData['services'] is List) {
        allServices.addAll(List<String>.from(periodData['services']));
      }

      // For church-specific data
      if (periodData['masses'] is List) {
        allServices.addAll(List<String>.from(periodData['masses']));
      }
      if (periodData['novena_services'] is List) {
        allServices.addAll(List<String>.from(periodData['novena_services']));
      }

      // Check for service timing
      if (periodData.containsKey('service') &&
          periodData['service'] is String) {
        allServices.add(
          '${AppStrings.get('service', 'eng_Latn')}: ${periodData['service']}',
        );
      }
    }

    // For daily_masses in case of morning period
    if ((period == 'morning' || period == 'weekdays' || period == 'daily') &&
        timings.containsKey('daily_masses')) {
      final dailyMasses = timings['daily_masses'];
      if (dailyMasses is List) {
        allServices.addAll(List<String>.from(dailyMasses));
      }
    }

    return allServices;
  }

  // Get available timing periods
  List<String> getAvailablePeriods() {
    List<String> periods = [];

    // Standard periods for temples/forts
    if (timings.containsKey('morning')) {
      periods.add('morning');
    }
    if (timings.containsKey('evening')) {
      periods.add('evening');
    }

    // Church-specific periods
    if (timings.containsKey('weekdays')) {
      periods.add('weekdays');
    }
    if (timings.containsKey('sunday')) {
      periods.add('sunday');
    }

    // If no standard periods, add 'daily' if daily_masses exists
    if (periods.isEmpty && timings.containsKey('daily_masses')) {
      periods.add('daily');
    }

    return periods;
  }

  // Helper method for HeritageSiteCard
  String getFormattedOpeningTime() {
    // Try common periods in order of preference
    final periodsToCheck = ['morning', 'weekdays', 'sunday', 'daily'];

    for (final period in periodsToCheck) {
      if (timings.containsKey(period)) {
        return getOpeningTime(period);
      }
    }

    // If we have daily_masses, extract time from first mass
    if (timings.containsKey('daily_masses') &&
        timings['daily_masses'] is List) {
      final masses = List<String>.from(timings['daily_masses']);
      if (masses.isNotEmpty) {
        // Try to extract time using regex
        final timePattern = RegExp(r'\d{1,2}:\d{2}');
        final match = timePattern.firstMatch(masses[0]);
        if (match != null) {
          return match.group(0) ?? AppStrings.get('not_specified', 'eng_Latn');
        }
      }
    }

    // No standard opening time found
    return AppStrings.get('not_specified', 'eng_Latn');
  }
}

class Timing {
  final String? open;
  final String? close;
  final List<String> specialRituals;
  final List<String> masses; // Added for church-specific data
  final List<String> novenaServices; // Added for specific religious services
  final List<String> specialServices; // Added for special services

  Timing({
    this.open,
    this.close,
    this.specialRituals = const [],
    this.masses = const [],
    this.novenaServices = const [],
    this.specialServices = const [],
  });

  factory Timing.fromJson(Map<String, dynamic> json) {
    // Handle case where json is a simple object with open/close
    if (json is Map && json.containsKey('open') && json.containsKey('close')) {
      return Timing(
        open: json['open']?.toString(),
        close: json['close']?.toString(),
        specialRituals:
            json['special_rituals'] != null
                ? List<String>.from(json['special_rituals'])
                : [],
        masses: json['masses'] != null ? List<String>.from(json['masses']) : [],
        novenaServices:
            json['novena_services'] != null
                ? List<String>.from(json['novena_services'])
                : [],
        specialServices:
            json['special_services'] != null
                ? List<String>.from(json['special_services'])
                : [],
      );
    }

    // Default empty timing if structure doesn't match expected format
    return Timing();
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (open != null) map['open'] = open;
    if (close != null) map['close'] = close;
    if (specialRituals.isNotEmpty) map['special_rituals'] = specialRituals;
    if (masses.isNotEmpty) map['masses'] = masses;
    if (novenaServices.isNotEmpty) map['novena_services'] = novenaServices;
    if (specialServices.isNotEmpty) map['special_services'] = specialServices;
    return map;
  }
}

class Significance {
  final String religious;
  final String architectural;
  final String cultural;
  final String? historical; // New field for historical sites
  final String? archaeological; // New field for archaeological sites
  final String? educational; // New field for archaeological sites
  final List<String> specialFeatures;

  Significance({
    required this.religious,
    required this.architectural,
    required this.cultural,
    this.historical,
    this.archaeological,
    this.educational,
    required this.specialFeatures,
  });

  factory Significance.fromJson(Map<String, dynamic> json) {
    return Significance(
      religious: json['religious'] ?? '',
      architectural: json['architectural'] ?? '',
      cultural: json['cultural'] ?? '',
      historical: json['historical'] ?? '',
      archaeological: json['archaeological'] ?? '',
      educational: json['educational'] ?? '',
      specialFeatures:
          json['special_features'] != null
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
    if (archaeological != null) {
      map['archaeological'] = archaeological as Object;
    }
    if (educational != null) {
      map['educational'] = educational as Object;
    }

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
