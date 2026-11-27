import 'package:flutter_test/flutter_test.dart';

import 'package:thread_radar/data/demo_threads_opportunity_provider.dart';
import 'package:thread_radar/data/local_storage_repository.dart';
import 'package:thread_radar/data/threads_opportunity_provider.dart';
import 'package:thread_radar/main.dart';
import 'package:thread_radar/models/opportunity.dart';
import 'package:thread_radar/models/search_profile.dart';
import 'package:thread_radar/state/app_controller.dart';

class _InMemoryStorageRepository implements AppStorageRepository {
  bool _onboardingCompleted = false;
  List<SearchProfile> _profiles = [];
  Map<String, OpportunityStatus> _statuses = {};
  Map<String, String> _drafts = {};
  String _localeCode = 'ru';
  bool _notifications = true;

  @override
  Future<void> clearOpportunityState() async {
    _statuses.clear();
    _drafts.clear();
  }

  @override
  Future<bool> isOnboardingCompleted() async => _onboardingCompleted;

  @override
  Future<Map<String, String>> loadCustomReplyDrafts() async =>
      Map<String, String>.from(_drafts);

  @override
  Future<String> loadLocaleCode() async => _localeCode;

  @override
  Future<bool> loadNotificationsEnabled() async => _notifications;

  @override
  Future<Map<String, OpportunityStatus>> loadOpportunityStatuses() async =>
      Map<String, OpportunityStatus>.from(_statuses);

  @override
  Future<List<SearchProfile>> loadProfiles() async =>
      List<SearchProfile>.from(_profiles);

  @override
  Future<void> saveCustomReplyDrafts(Map<String, String> drafts) async {
    _drafts = Map<String, String>.from(drafts);
  }

  @override
  Future<void> saveLocaleCode(String localeCode) async {
    _localeCode = localeCode;
  }

  @override
  Future<void> saveNotificationsEnabled(bool enabled) async {
    _notifications = enabled;
  }

  @override
  Future<void> saveOpportunityStatuses(
    Map<String, OpportunityStatus> statuses,
  ) async {
    _statuses = Map<String, OpportunityStatus>.from(statuses);
  }

  @override
  Future<void> saveProfiles(List<SearchProfile> profiles) async {
    _profiles = List<SearchProfile>.from(profiles);
  }

  @override
  Future<void> setOnboardingCompleted(bool completed) async {
    _onboardingCompleted = completed;
  }
}

void main() {
  test('OpportunityMatchEngine scores relevant Flutter post high and irrelevant post low', () async {
    final provider = DemoThreadsOpportunityProvider(simulateDelay: false);
    const profile = SearchProfile(
      id: 'p1',
      mode: SearchMode.both,
      offer: 'Менторство и разработка на Flutter',
      skills: ['Flutter', 'Менторство'],
      languages: ['ru', 'kk'],
      locations: ['Удалённо', 'Алматы'],
      includeKeywords: ['flutter', 'наставник'],
      excludeKeywords: ['бесплатно'],
    );

    final opportunities = await provider.fetchOpportunities(profiles: [profile]);
    final mentorPost =
        opportunities.firstWhere((o) => o.id == 'demo_opp_1');
    final irrelevantPost =
        opportunities.firstWhere((o) => o.id == 'demo_opp_irrelevant');

    expect(mentorPost.isDemo, isTrue);
    expect(mentorPost.matchScore, greaterThanOrEqualTo(OpportunityMatchEngine.minRelevantScore));
    expect(irrelevantPost.matchScore, lessThan(OpportunityMatchEngine.minRelevantScore));
    expect(mentorPost.budget, isNull);
  });

  testWidgets('Onboarding flow leads to Demo opportunities feed', (tester) async {
    final controller = AppController(
      provider: DemoThreadsOpportunityProvider(simulateDelay: false),
      storage: _InMemoryStorageRepository(),
    );
    await controller.initialize();

    await tester.pumpWidget(ThreadRadarApp(controller: controller));
    await tester.pumpAndSettle();

    // Step 1 -> Step 2 -> Step 3 -> Feed
    expect(find.text('Что вы ищете в Threads?'), findsOneWidget);
    await tester.tap(find.text('Далее'));
    await tester.pumpAndSettle();

    expect(find.text('Ваша услуга и навыки'), findsOneWidget);
    await tester.tap(find.text('Далее'));
    await tester.pumpAndSettle();

    expect(find.text('Языки, формат и ключевые слова'), findsOneWidget);
    await tester.tap(find.text('Перейти к возможностям'));
    await tester.pumpAndSettle();

    // Feed shows Demo banner and relevant demo cards
    expect(find.text('Демо-режим: показаны тестовые посты'), findsOneWidget);
    expect(find.textContaining('Ищу наставника по Flutter'), findsOneWidget);
  });
}
