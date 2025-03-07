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
    'asm_Beng', // Assamese
    'ben_Beng', // Bengali
    'brx_Deva', // Bodo
    'doi_Deva', // Dogri
    'eng_Latn', // English
    'gom_Deva', // Konkani
    'guj_Gujr', // Gujarati
    'hin_Deva', // Hindi
    'kan_Knda', // Kannada
    'kas_Arab', // Kashmiri (Arabic script)
    'kas_Deva', // Kashmiri (Devanagari script)
    'mai_Deva', // Maithili
    'mal_Mlym', // Malayalam
    'mar_Deva', // Marathi
    'mni_Beng', // Manipuri (Bengali script)
    'mni_Mtei', // Manipuri (Meitei script)
    'npi_Deva', // Nepali
    'ory_Orya', // Odia
    'pan_Guru', // Punjabi
    'san_Deva', // Sanskrit
    'sat_Olck', // Santali
    'snd_Arab', // Sindhi (Arabic script)
    'snd_Deva', // Sindhi (Devanagari script)
    'tam_Taml', // Tamil
    'tel_Telu', // Telugu
    'urd_Arab'  // Urdu
  ];

  // South Indian language codes are now removed as all languages are equal
  // Languages shouldn't be grouped or separated based on region

  // Get native language name from code
  static String getNativeName(String code) {
    switch (code) {
      case 'asm_Beng': return 'অসমীয়া';
      case 'ben_Beng': return 'বাংলা';
      case 'brx_Deva': return 'बड़ो';
      case 'doi_Deva': return 'डोगरी';
      case 'eng_Latn': return 'English';
      case 'gom_Deva': return 'कोंकणी';
      case 'guj_Gujr': return 'ગુજરાતી';
      case 'hin_Deva': return 'हिन्दी';
      case 'kan_Knda': return 'ಕನ್ನಡ';
      case 'kas_Arab': return 'كٲشُر';
      case 'kas_Deva': return 'कॉशुर';
      case 'mai_Deva': return 'मैथिली';
      case 'mal_Mlym': return 'മലയാളം';
      case 'mar_Deva': return 'मराठी';
      case 'mni_Beng': return 'মণিপুরী';
      case 'mni_Mtei': return 'ꯃꯤꯇꯩ ꯃꯌꯦꯛ';
      case 'npi_Deva': return 'नेपाली';
      case 'ory_Orya': return 'ଓଡ଼ିଆ';
      case 'pan_Guru': return 'ਪੰਜਾਬੀ';
      case 'san_Deva': return 'संस्कृतम्';
      case 'sat_Olck': return 'ᱥᱟᱱᱛᱟᱲᱤ';
      case 'snd_Arab': return 'سنڌي';
      case 'snd_Deva': return 'सिन्धी';
      case 'tam_Taml': return 'தமிழ்';
      case 'tel_Telu': return 'తెలుగు';
      case 'urd_Arab': return 'اردو';
      default: return code;
    }
  }

  // Get language name from code
  static String getName(String code) {
    switch (code) {
      case 'asm_Beng': return 'Assamese';
      case 'ben_Beng': return 'Bengali';
      case 'brx_Deva': return 'Bodo';
      case 'doi_Deva': return 'Dogri';
      case 'eng_Latn': return 'English';
      case 'gom_Deva': return 'Konkani';
      case 'guj_Gujr': return 'Gujarati';
      case 'hin_Deva': return 'Hindi';
      case 'kan_Knda': return 'Kannada';
      case 'kas_Arab': return 'Kashmiri (Arabic)';
      case 'kas_Deva': return 'Kashmiri (Devanagari)';
      case 'mai_Deva': return 'Maithili';
      case 'mal_Mlym': return 'Malayalam';
      case 'mar_Deva': return 'Marathi';
      case 'mni_Beng': return 'Manipuri (Bengali)';
      case 'mni_Mtei': return 'Manipuri (Meitei)';
      case 'npi_Deva': return 'Nepali';
      case 'ory_Orya': return 'Odia';
      case 'pan_Guru': return 'Punjabi';
      case 'san_Deva': return 'Sanskrit';
      case 'sat_Olck': return 'Santali';
      case 'snd_Arab': return 'Sindhi (Arabic)';
      case 'snd_Deva': return 'Sindhi (Devanagari)';
      case 'tam_Taml': return 'Tamil';
      case 'tel_Telu': return 'Telugu';
      case 'urd_Arab': return 'Urdu';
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
      case 'ben_Beng': return 'ব';
      case 'mar_Deva': return 'म';
      case 'guj_Gujr': return 'ગ';
      case 'ory_Orya': return 'ଓ';
      case 'pan_Guru': return 'ਪ';
      case 'asm_Beng': return 'অ';
      case 'urd_Arab': return 'ا';
      case 'brx_Deva': return 'ब';
      case 'doi_Deva': return 'द';
      case 'gom_Deva': return 'क';
      case 'kas_Arab': return 'ك';
      case 'kas_Deva': return 'क';
      case 'mai_Deva': return 'म';
      case 'mni_Beng': return 'ম';
      case 'mni_Mtei': return 'ꯃ';
      case 'npi_Deva': return 'न';
      case 'san_Deva': return 'स';
      case 'sat_Olck': return 'ᱥ';
      case 'snd_Arab': return 'س';
      case 'snd_Deva': return 'स';
      default: return code.substring(0, 1).toUpperCase();
    }
  }
}