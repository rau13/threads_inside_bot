enum OpportunityIntentType {
  lookingForService,
  lookingForSpecialist,
  projectOrder;

  String toStorageValue() => name;

  static OpportunityIntentType fromStorageValue(String? value) {
    return OpportunityIntentType.values.firstWhere(
      (type) => type.name == value,
      orElse: () => OpportunityIntentType.lookingForService,
    );
  }
}

enum OpportunityStatus {
  newItem,
  saved,
  replied,
  dismissed;

  String toStorageValue() {
    switch (this) {
      case OpportunityStatus.newItem:
        return 'new';
      case OpportunityStatus.saved:
        return 'saved';
      case OpportunityStatus.replied:
        return 'replied';
      case OpportunityStatus.dismissed:
        return 'dismissed';
    }
  }

  static OpportunityStatus fromStorageValue(String? value) {
    switch (value) {
      case 'saved':
        return OpportunityStatus.saved;
      case 'replied':
        return OpportunityStatus.replied;
      case 'dismissed':
        return OpportunityStatus.dismissed;
      case 'new':
      default:
        return OpportunityStatus.newItem;
    }
  }
}

class Opportunity {
  const Opportunity({
    required this.id,
    required this.postText,
    required this.authorHandle,
    required this.permalink,
    required this.publishedAt,
    required this.intentType,
    required this.matchedProfileId,
    required this.matchScore,
    required this.matchReason,
    required this.location,
    required this.budget,
    required this.timeline,
    required this.language,
    required this.replyDraft,
    required this.status,
    required this.isDemo,
  });

  final String id;
  final String postText;
  final String authorHandle;
  final String permalink;
  final DateTime publishedAt;
  final OpportunityIntentType intentType;
  final String matchedProfileId;
  final int matchScore;
  final String matchReason;
  final String? location;
  final String? budget;
  final String? timeline;
  final String language;
  final String replyDraft;
  final OpportunityStatus status;
  final bool isDemo;

  Opportunity copyWith({
    String? id,
    String? postText,
    String? authorHandle,
    String? permalink,
    DateTime? publishedAt,
    OpportunityIntentType? intentType,
    String? matchedProfileId,
    int? matchScore,
    String? matchReason,
    String? location,
    String? budget,
    String? timeline,
    String? language,
    String? replyDraft,
    OpportunityStatus? status,
    bool? isDemo,
  }) {
    return Opportunity(
      id: id ?? this.id,
      postText: postText ?? this.postText,
      authorHandle: authorHandle ?? this.authorHandle,
      permalink: permalink ?? this.permalink,
      publishedAt: publishedAt ?? this.publishedAt,
      intentType: intentType ?? this.intentType,
      matchedProfileId: matchedProfileId ?? this.matchedProfileId,
      matchScore: matchScore ?? this.matchScore,
      matchReason: matchReason ?? this.matchReason,
      location: location ?? this.location,
      budget: budget ?? this.budget,
      timeline: timeline ?? this.timeline,
      language: language ?? this.language,
      replyDraft: replyDraft ?? this.replyDraft,
      status: status ?? this.status,
      isDemo: isDemo ?? this.isDemo,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'postText': postText,
      'authorHandle': authorHandle,
      'permalink': permalink,
      'publishedAt': publishedAt.toIso8601String(),
      'intentType': intentType.toStorageValue(),
      'matchedProfileId': matchedProfileId,
      'matchScore': matchScore,
      'matchReason': matchReason,
      'location': location,
      'budget': budget,
      'timeline': timeline,
      'language': language,
      'replyDraft': replyDraft,
      'status': status.toStorageValue(),
      'isDemo': isDemo,
    };
  }

  factory Opportunity.fromJson(Map<String, dynamic> json) {
    return Opportunity(
      id: json['id'] as String,
      postText: json['postText'] as String,
      authorHandle: json['authorHandle'] as String,
      permalink: json['permalink'] as String,
      publishedAt: DateTime.parse(json['publishedAt'] as String),
      intentType: OpportunityIntentType.fromStorageValue(
        json['intentType'] as String?,
      ),
      matchedProfileId: json['matchedProfileId'] as String? ?? '',
      matchScore: json['matchScore'] as int? ?? 0,
      matchReason: json['matchReason'] as String? ?? '',
      location: json['location'] as String?,
      budget: json['budget'] as String?,
      timeline: json['timeline'] as String?,
      language: json['language'] as String? ?? 'ru',
      replyDraft: json['replyDraft'] as String? ?? '',
      status: OpportunityStatus.fromStorageValue(json['status'] as String?),
      isDemo: json['isDemo'] as bool? ?? true,
    );
  }
}
