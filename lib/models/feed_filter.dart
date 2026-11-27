import 'opportunity.dart';
import 'search_profile.dart';

enum StatusFilter {
  allActive,
  newOnly,
  saved,
  processed,
}

class FeedFilter {
  const FeedFilter({
    this.mode,
    this.locationQuery,
    this.remoteOnly = false,
    this.language,
    this.intentType,
    this.statusFilter = StatusFilter.allActive,
    this.includeLowRelevance = false,
  });

  final SearchMode? mode;
  final String? locationQuery;
  final bool remoteOnly;
  final String? language;
  final OpportunityIntentType? intentType;
  final StatusFilter statusFilter;
  final bool includeLowRelevance;

  bool get hasActiveFilters =>
      mode != null ||
      (locationQuery != null && locationQuery!.trim().isNotEmpty) ||
      remoteOnly ||
      language != null ||
      intentType != null ||
      statusFilter != StatusFilter.allActive ||
      includeLowRelevance;

  int get activeFilterCount {
    var count = 0;
    if (mode != null) count++;
    if (remoteOnly || (locationQuery != null && locationQuery!.trim().isNotEmpty)) {
      count++;
    }
    if (language != null) count++;
    if (intentType != null) count++;
    if (statusFilter != StatusFilter.allActive) count++;
    if (includeLowRelevance) count++;
    return count;
  }

  FeedFilter copyWith({
    SearchMode? mode,
    bool clearMode = false,
    String? locationQuery,
    bool clearLocationQuery = false,
    bool? remoteOnly,
    String? language,
    bool clearLanguage = false,
    OpportunityIntentType? intentType,
    bool clearIntentType = false,
    StatusFilter? statusFilter,
    bool? includeLowRelevance,
  }) {
    return FeedFilter(
      mode: clearMode ? null : (mode ?? this.mode),
      locationQuery:
          clearLocationQuery ? null : (locationQuery ?? this.locationQuery),
      remoteOnly: remoteOnly ?? this.remoteOnly,
      language: clearLanguage ? null : (language ?? this.language),
      intentType: clearIntentType ? null : (intentType ?? this.intentType),
      statusFilter: statusFilter ?? this.statusFilter,
      includeLowRelevance: includeLowRelevance ?? this.includeLowRelevance,
    );
  }
}
