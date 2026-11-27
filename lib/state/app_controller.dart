import 'package:flutter/material.dart';

import '../data/demo_threads_opportunity_provider.dart';
import '../data/local_storage_repository.dart';
import '../data/threads_opportunity_provider.dart';
import '../models/feed_filter.dart';
import '../models/opportunity.dart';
import '../models/search_profile.dart';

class AppController extends ChangeNotifier {
  AppController({
    required this.provider,
    required this.storage,
  });

  final ThreadsOpportunityProvider provider;
  final AppStorageRepository storage;

  bool _isInitialized = false;
  bool _onboardingCompleted = false;
  bool _isLoading = false;
  String? _errorMessage;
  Locale _locale = const Locale('ru');
  bool _notificationsEnabled = true;

  List<SearchProfile> _profiles = [];
  List<Opportunity> _allOpportunities = [];
  Map<String, OpportunityStatus> _savedStatuses = {};
  Map<String, String> _customDrafts = {};
  FeedFilter _filter = const FeedFilter();

  bool get isInitialized => _isInitialized;
  bool get onboardingCompleted => _onboardingCompleted;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Locale get locale => _locale;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get isDemoMode => provider.isDemoSource;

  List<SearchProfile> get profiles => List.unmodifiable(_profiles);
  FeedFilter get filter => _filter;

  int get hiddenLowRelevanceCount => _allOpportunities
      .where((o) => o.matchScore < OpportunityMatchEngine.minRelevantScore)
      .length;

  List<Opportunity> get savedOpportunities => _allOpportunities
      .where((o) => o.status == OpportunityStatus.saved)
      .toList();

  List<Opportunity> get filteredOpportunities {
    return _allOpportunities.where((opp) {
      // 1. Порог релевантности
      if (!_filter.includeLowRelevance &&
          opp.matchScore < OpportunityMatchEngine.minRelevantScore) {
        return false;
      }

      // 2. Статус
      switch (_filter.statusFilter) {
        case StatusFilter.allActive:
          if (opp.status == OpportunityStatus.dismissed) return false;
          break;
        case StatusFilter.newOnly:
          if (opp.status != OpportunityStatus.newItem) return false;
          break;
        case StatusFilter.saved:
          if (opp.status != OpportunityStatus.saved) return false;
          break;
        case StatusFilter.processed:
          if (opp.status != OpportunityStatus.replied &&
              opp.status != OpportunityStatus.dismissed) {
            return false;
          }
          break;
      }

      // 3. Режим поиска
      if (_filter.mode != null && _filter.mode != SearchMode.both) {
        if (_filter.mode == SearchMode.clients &&
            opp.intentType != OpportunityIntentType.lookingForService) {
          return false;
        }
        if (_filter.mode == SearchMode.orders &&
            opp.intentType == OpportunityIntentType.lookingForService) {
          return false;
        }
      }

      // 4. Язык
      if (_filter.language != null && opp.language != _filter.language) {
        return false;
      }

      // 5. Тип возможности
      if (_filter.intentType != null && opp.intentType != _filter.intentType) {
        return false;
      }

      // 6. Город / удалённо
      if (_filter.remoteOnly) {
        final loc = (opp.location ?? '').toLowerCase();
        final isRemote = loc.contains('удалён') ||
            loc.contains('удален') ||
            loc.contains('remote') ||
            loc.contains('онлайн');
        if (!isRemote) return false;
      }

      final locQuery = _filter.locationQuery?.trim().toLowerCase() ?? '';
      if (locQuery.isNotEmpty) {
        final loc = (opp.location ?? '').toLowerCase();
        if (!loc.contains(locQuery)) return false;
      }

      return true;
    }).toList();
  }

  Future<void> initialize() async {
    _onboardingCompleted = await storage.isOnboardingCompleted();
    _profiles = await storage.loadProfiles();
    _savedStatuses = await storage.loadOpportunityStatuses();
    _customDrafts = await storage.loadCustomReplyDrafts();
    _locale = Locale(await storage.loadLocaleCode());
    _notificationsEnabled = await storage.loadNotificationsEnabled();
    _isInitialized = true;
    notifyListeners();

    if (_onboardingCompleted) {
      await refreshOpportunities();
    }
  }

  Future<void> completeOnboarding(SearchProfile initialProfile) async {
    _profiles = [initialProfile];
    _onboardingCompleted = true;
    await storage.saveProfiles(_profiles);
    await storage.setOnboardingCompleted(true);
    notifyListeners();
    await refreshOpportunities();
  }

  Future<void> refreshOpportunities() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await provider.fetchOpportunities(profiles: _profiles);
      _allOpportunities = fetched.map((opp) {
        final savedStatus = _savedStatuses[opp.id];
        final customDraft = _customDrafts[opp.id];
        return opp.copyWith(
          status: savedStatus ?? opp.status,
          replyDraft: customDraft ?? opp.replyDraft,
        );
      }).toList();
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> simulateLoadError() async {
    if (provider is DemoThreadsOpportunityProvider) {
      (provider as DemoThreadsOpportunityProvider).shouldFailNextFetch = true;
      await refreshOpportunities();
    }
  }

  void updateFilter(FeedFilter nextFilter) {
    _filter = nextFilter;
    notifyListeners();
  }

  void resetFilters() {
    _filter = const FeedFilter();
    notifyListeners();
  }

  Future<void> updateOpportunityStatus(
    String opportunityId,
    OpportunityStatus nextStatus,
  ) async {
    _savedStatuses[opportunityId] = nextStatus;
    _allOpportunities = _allOpportunities
        .map(
          (opp) => opp.id == opportunityId
              ? opp.copyWith(status: nextStatus)
              : opp,
        )
        .toList();
    notifyListeners();
    await storage.saveOpportunityStatuses(_savedStatuses);
  }

  Future<void> updateReplyDraft(String opportunityId, String nextDraft) async {
    _customDrafts[opportunityId] = nextDraft;
    _allOpportunities = _allOpportunities
        .map(
          (opp) => opp.id == opportunityId
              ? opp.copyWith(replyDraft: nextDraft)
              : opp,
        )
        .toList();
    notifyListeners();
    await storage.saveCustomReplyDrafts(_customDrafts);
  }

  Future<void> saveProfile(SearchProfile profile) async {
    final index = _profiles.indexWhere((p) => p.id == profile.id);
    if (index >= 0) {
      _profiles[index] = profile;
    } else {
      _profiles = [..._profiles, profile];
    }
    await storage.saveProfiles(_profiles);
    notifyListeners();
    await refreshOpportunities();
  }

  Future<void> deleteProfile(String profileId) async {
    if (_profiles.length <= 1) return;
    _profiles = _profiles.where((p) => p.id != profileId).toList();
    await storage.saveProfiles(_profiles);
    notifyListeners();
    await refreshOpportunities();
  }

  Future<void> setLocaleCode(String code) async {
    _locale = Locale(code);
    notifyListeners();
    await storage.saveLocaleCode(code);
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    _notificationsEnabled = enabled;
    notifyListeners();
    await storage.saveNotificationsEnabled(enabled);
  }

  Future<void> resetDemoData() async {
    _savedStatuses.clear();
    _customDrafts.clear();
    _filter = const FeedFilter();
    await storage.clearOpportunityState();
    await refreshOpportunities();
  }

  Future<void> restartOnboarding() async {
    _onboardingCompleted = false;
    await storage.setOnboardingCompleted(false);
    notifyListeners();
  }
}
