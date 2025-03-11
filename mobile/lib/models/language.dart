class Language {
  final String code;
  final String name;
  final String nativeName;
  final bool isActive;

  Language({
    required this.code,
    required this.name,
    required this.nativeName,
    this.isActive = true,
  });

  // Convert to Map for database operations
  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'name': name,
      'native_name': nativeName,
      'is_active': isActive ? 1 : 0,
    };
  }

  // Create Language from Map
  factory Language.fromMap(Map<String, dynamic> map) {
    return Language(
      code: map['code'],
      name: map['name'],
      nativeName: map['native_name'],
      isActive: map['is_active'] == 1,
    );
  }

  // Create a copy with modified fields
  Language copyWith({
    String? code,
    String? name,
    String? nativeName,
    bool? isActive,
  }) {
    return Language(
      code: code ?? this.code,
      name: name ?? this.name,
      nativeName: nativeName ?? this.nativeName,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  String toString() => '$name ($nativeName)';

  // Pre-defined language codes
  static const String english = 'eng_Latn';
  static const String hindi = 'hin_Deva';
  static const String tamil = 'tam_Taml';
  static const String telugu = 'tel_Telu';
  static const String kannada = 'kan_Knda';
  static const String malayalam = 'mal_Mlym';

  // All officially supported language codes (all 22 official Indian languages)
  static const List<String> allCodes = [
    'eng_Latn', // English
    'hin_Deva', // Hindi
    'kan_Knda', // Kannada
    'mal_Mlym', // Malayalam
    'tam_Taml', // Tamil
    'tel_Telu', // Telugu
  ];

  // South Indian language codes are now removed as all languages are equal
  // Languages shouldn't be grouped or separated based on region

  // Get native language name from code
  static String getNativeName(String code) {
    switch (code) {
      case 'eng_Latn': return 'English';
      case 'hin_Deva': return 'हिन्दी';
      case 'kan_Knda': return 'ಕನ್ನಡ';
      case 'mal_Mlym': return 'മലയാളം';
      case 'tam_Taml': return 'தமிழ்';
      case 'tel_Telu': return 'తెలుగు';
      default: return code;
    }
  }

  // Get language name from code
  static String getName(String code) {
    switch (code) {
      case 'eng_Latn': return 'English';
      case 'hin_Deva': return 'Hindi';
      case 'kan_Knda': return 'Kannada';
      case 'mal_Mlym': return 'Malayalam';
      case 'tam_Taml': return 'Tamil';
      case 'tel_Telu': return 'Telugu';
      default: return code;
    }
  }

  // Get a native script character for display
  static String getNativeChar(String code) {
    switch (code) {
      case 'eng_Latn': return 'A';
      case 'hin_Deva': return 'अ';
      case 'tam_Taml': return 'அ';
      case 'tel_Telu': return 'అ';
      case 'kan_Knda': return 'ಕ';
      case 'mal_Mlym': return 'മ';
      default: return code.substring(0, 1).toUpperCase();
    }
  }
}