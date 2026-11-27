import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/opportunity.dart';
import '../models/search_profile.dart';

/// Абстракция хранилища приложения.
///
/// В MVP используется локальное хранилище [SharedPreferencesStorageRepository].
/// Интерфейс позволяет позже подключить Supabase или другой backend,
/// не изменяя UI и бизнес-логику экранов.
abstract class AppStorageRepository {
  Future<bool> isOnboardingCompleted();
  Future<void> setOnboardingCompleted(bool completed);

  Future<List<SearchProfile>> loadProfiles();
  Future<void> saveProfiles(List<SearchProfile> profiles);

  Future<Map<String, OpportunityStatus>> loadOpportunityStatuses();
  Future<void> saveOpportunityStatuses(Map<String, OpportunityStatus> statuses);

  Future<Map<String, String>> loadCustomReplyDrafts();
  Future<void> saveCustomReplyDrafts(Map<String, String> drafts);

  Future<String> loadLocaleCode();
  Future<void> saveLocaleCode(String localeCode);

  Future<bool> loadNotificationsEnabled();
  Future<void> saveNotificationsEnabled(bool enabled);

  Future<void> clearOpportunityState();
}

class SharedPreferencesStorageRepository implements AppStorageRepository {
  static const _kOnboardingCompleted = 'tr_onboarding_completed';
  static const _kProfiles = 'tr_search_profiles';
  static const _kStatuses = 'tr_opportunity_statuses';
  static const _kDrafts = 'tr_custom_reply_drafts';
  static const _kLocaleCode = 'tr_locale_code';
  static const _kNotificationsEnabled = 'tr_notifications_enabled';

  Future<SharedPreferences> get _prefs async => SharedPreferences.getInstance();

  @override
  Future<bool> isOnboardingCompleted() async {
    final prefs = await _prefs;
    return prefs.getBool(_kOnboardingCompleted) ?? false;
  }

  @override
  Future<void> setOnboardingCompleted(bool completed) async {
    final prefs = await _prefs;
    await prefs.setBool(_kOnboardingCompleted, completed);
  }

  @override
  Future<List<SearchProfile>> loadProfiles() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_kProfiles);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => SearchProfile.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> saveProfiles(List<SearchProfile> profiles) async {
    final prefs = await _prefs;
    final encoded = jsonEncode(profiles.map((p) => p.toJson()).toList());
    await prefs.setString(_kProfiles, encoded);
  }

  @override
  Future<Map<String, OpportunityStatus>> loadOpportunityStatuses() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_kStatuses);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (key, value) => MapEntry(
        key,
        OpportunityStatus.fromStorageValue(value as String?),
      ),
    );
  }

  @override
  Future<void> saveOpportunityStatuses(
    Map<String, OpportunityStatus> statuses,
  ) async {
    final prefs = await _prefs;
    final encoded = jsonEncode(
      statuses.map((key, value) => MapEntry(key, value.toStorageValue())),
    );
    await prefs.setString(_kStatuses, encoded);
  }

  @override
  Future<Map<String, String>> loadCustomReplyDrafts() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_kDrafts);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map((key, value) => MapEntry(key, value.toString()));
  }

  @override
  Future<void> saveCustomReplyDrafts(Map<String, String> drafts) async {
    final prefs = await _prefs;
    await prefs.setString(_kDrafts, jsonEncode(drafts));
  }

  @override
  Future<String> loadLocaleCode() async {
    final prefs = await _prefs;
    return prefs.getString(_kLocaleCode) ?? 'ru';
  }

  @override
  Future<void> saveLocaleCode(String localeCode) async {
    final prefs = await _prefs;
    await prefs.setString(_kLocaleCode, localeCode);
  }

  @override
  Future<bool> loadNotificationsEnabled() async {
    final prefs = await _prefs;
    return prefs.getBool(_kNotificationsEnabled) ?? true;
  }

  @override
  Future<void> saveNotificationsEnabled(bool enabled) async {
    final prefs = await _prefs;
    await prefs.setBool(_kNotificationsEnabled, enabled);
  }

  @override
  Future<void> clearOpportunityState() async {
    final prefs = await _prefs;
    await prefs.remove(_kStatuses);
    await prefs.remove(_kDrafts);
  }
}
