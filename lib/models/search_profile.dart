enum SearchMode {
  clients,
  orders,
  both;

  String toStorageValue() => name;

  static SearchMode fromStorageValue(String? value) {
    return SearchMode.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => SearchMode.both,
    );
  }
}

class SearchProfile {
  const SearchProfile({
    required this.id,
    required this.mode,
    required this.offer,
    required this.skills,
    required this.languages,
    required this.locations,
    required this.includeKeywords,
    required this.excludeKeywords,
  });

  final String id;
  final SearchMode mode;
  final String offer;
  final List<String> skills;
  final List<String> languages;
  final List<String> locations;
  final List<String> includeKeywords;
  final List<String> excludeKeywords;

  SearchProfile copyWith({
    String? id,
    SearchMode? mode,
    String? offer,
    List<String>? skills,
    List<String>? languages,
    List<String>? locations,
    List<String>? includeKeywords,
    List<String>? excludeKeywords,
  }) {
    return SearchProfile(
      id: id ?? this.id,
      mode: mode ?? this.mode,
      offer: offer ?? this.offer,
      skills: skills ?? this.skills,
      languages: languages ?? this.languages,
      locations: locations ?? this.locations,
      includeKeywords: includeKeywords ?? this.includeKeywords,
      excludeKeywords: excludeKeywords ?? this.excludeKeywords,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'mode': mode.toStorageValue(),
      'offer': offer,
      'skills': skills,
      'languages': languages,
      'locations': locations,
      'includeKeywords': includeKeywords,
      'excludeKeywords': excludeKeywords,
    };
  }

  factory SearchProfile.fromJson(Map<String, dynamic> json) {
    return SearchProfile(
      id: json['id'] as String? ?? 'profile_default',
      mode: SearchMode.fromStorageValue(json['mode'] as String?),
      offer: json['offer'] as String? ?? '',
      skills: (json['skills'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      languages: (json['languages'] as List<dynamic>? ?? const ['ru'])
          .map((e) => e.toString())
          .toList(),
      locations: (json['locations'] as List<dynamic>? ?? const ['Удалённо'])
          .map((e) => e.toString())
          .toList(),
      includeKeywords: (json['includeKeywords'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      excludeKeywords: (json['excludeKeywords'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}
