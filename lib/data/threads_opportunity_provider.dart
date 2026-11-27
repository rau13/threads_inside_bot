import '../models/opportunity.dart';
import '../models/search_profile.dart';

/// Контракт источника данных возможностей из Threads.
///
/// Сейчас в MVP подключён [DemoThreadsOpportunityProvider].
/// После прохождения Meta App Review и получения разрешения
/// `threads_keyword_search` сюда можно подключить официальную реализацию
/// `GET https://graph.threads.com/v1.0/keyword_search` или backend-прокси
/// (например, Supabase Edge Functions) без переписывания UI.
abstract class ThreadsOpportunityProvider {
  bool get isDemoSource;

  String get sourceName;

  Future<List<Opportunity>> fetchOpportunities({
    required List<SearchProfile> profiles,
  });
}

class RawThreadsPost {
  const RawThreadsPost({
    required this.id,
    required this.postText,
    required this.authorHandle,
    required this.permalink,
    required this.publishedAt,
    required this.intentType,
    required this.language,
    required this.isDemo,
    this.location,
    this.budget,
    this.timeline,
    this.tags = const [],
  });

  final String id;
  final String postText;
  final String authorHandle;
  final String permalink;
  final DateTime publishedAt;
  final OpportunityIntentType intentType;
  final String language;
  final bool isDemo;
  final String? location;
  final String? budget;
  final String? timeline;
  final List<String> tags;
}

class OpportunityMatchEngine {
  static const int minRelevantScore = 40;

  static Opportunity evaluate({
    required RawThreadsPost post,
    required List<SearchProfile> profiles,
  }) {
    if (profiles.isEmpty) {
      return Opportunity(
        id: post.id,
        postText: post.postText,
        authorHandle: post.authorHandle,
        permalink: post.permalink,
        publishedAt: post.publishedAt,
        intentType: post.intentType,
        matchedProfileId: '',
        matchScore: 0,
        matchReason: 'Не настроен профиль поиска',
        location: post.location,
        budget: post.budget,
        timeline: post.timeline,
        language: post.language,
        replyDraft: _buildDraft(post, null),
        status: OpportunityStatus.newItem,
        isDemo: post.isDemo,
      );
    }

    SearchProfile bestProfile = profiles.first;
    int bestScore = -1;
    String bestReason = 'Низкое совпадение с вашими профилями поиска';

    for (final profile in profiles) {
      final result = _scoreAgainstProfile(post, profile);
      if (result.score > bestScore) {
        bestScore = result.score;
        bestProfile = profile;
        bestReason = result.reason;
      }
    }

    return Opportunity(
      id: post.id,
      postText: post.postText,
      authorHandle: post.authorHandle,
      permalink: post.permalink,
      publishedAt: post.publishedAt,
      intentType: post.intentType,
      matchedProfileId: bestProfile.id,
      matchScore: bestScore.clamp(0, 100),
      matchReason: bestReason,
      location: post.location,
      budget: post.budget,
      timeline: post.timeline,
      language: post.language,
      replyDraft: _buildDraft(post, bestProfile),
      status: OpportunityStatus.newItem,
      isDemo: post.isDemo,
    );
  }

  static ({int score, String reason}) _scoreAgainstProfile(
    RawThreadsPost post,
    SearchProfile profile,
  ) {
    final normalizedText =
        '${post.postText} ${post.tags.join(' ')} ${post.location ?? ''}'
            .toLowerCase();

    // Исключения сразу снижают рейтинг
    for (final excluded in profile.excludeKeywords) {
      final clean = excluded.trim().toLowerCase();
      if (clean.isNotEmpty && normalizedText.contains(clean)) {
        return (
          score: 8,
          reason: 'Содержит исключение «$excluded»',
        );
      }
    }

    final reasons = <String>[];
    var score = 0;

    // 1. Совпадение по языку
    final languageMatched =
        profile.languages.isEmpty || profile.languages.contains(post.language);
    if (languageMatched) {
      score += 10;
    }

    // 2. Совпадение по навыкам, предложению и ключевым словам
    final candidateTokens = <String>{
      ..._tokenize(profile.offer),
      ...profile.skills.expand(_tokenize),
      ...profile.includeKeywords.expand(_tokenize),
    }.where((t) => t.length >= 2).toList();

    final matchedTerms = <String>[];
    for (final token in candidateTokens) {
      if (normalizedText.contains(token)) {
        matchedTerms.add(token);
      }
    }

    // Проверяем также полные фразы из навыков и ключевых слов
    for (final phrase in [...profile.skills, ...profile.includeKeywords]) {
      final clean = phrase.trim().toLowerCase();
      if (clean.length >= 2 && normalizedText.contains(clean)) {
        if (!matchedTerms.contains(clean)) {
          matchedTerms.add(clean);
        }
      }
    }

    if (matchedTerms.isNotEmpty) {
      final keywordPoints = (matchedTerms.length * 24).clamp(24, 58);
      score += keywordPoints;
      final preview = matchedTerms.take(3).join(', ');
      reasons.add('совпали темы: $preview');
    } else {
      // Нет тематического совпадения — пост нерелевантен
      return (
        score: languageMatched ? 14 : 6,
        reason: 'Нет совпадений по вашим навыкам и ключевым словам',
      );
    }

    // 3. Совпадение по режиму поиска
    final modeMatches = _matchesMode(profile.mode, post.intentType);
    if (modeMatches) {
      score += 20;
      reasons.add(_modeReasonLabel(post.intentType));
    } else {
      score -= 10;
    }

    // 4. Совпадение по локации / удалённому формату
    if (post.location != null && profile.locations.isNotEmpty) {
      final postLoc = post.location!.toLowerCase();
      final locMatch = profile.locations.any((loc) {
        final l = loc.trim().toLowerCase();
        if (l.isEmpty) return false;
        if ((l.contains('удалён') || l.contains('удален') || l.contains('remote')) &&
            (postLoc.contains('удалён') ||
                postLoc.contains('удален') ||
                postLoc.contains('remote') ||
                postLoc.contains('онлайн') ||
                postLoc.contains('қашық'))) {
          return true;
        }
        return postLoc.contains(l);
      });
      if (locMatch) {
        score += 12;
        reasons.add('подходит формат/город (${post.location})');
      }
    }

    if (!languageMatched) {
      score = (score * 0.65).round();
    }

    final reasonText = reasons.isEmpty
        ? 'Частичное совпадение с профилем «${profile.offer}»'
        : '${reasons[0][0].toUpperCase()}${reasons[0].substring(1)}${reasons.length > 1 ? '; ${reasons.skip(1).join('; ')}' : ''}.';

    return (score: score.clamp(0, 99), reason: reasonText);
  }

  static bool _matchesMode(SearchMode mode, OpportunityIntentType intent) {
    switch (mode) {
      case SearchMode.both:
        return true;
      case SearchMode.clients:
        return intent == OpportunityIntentType.lookingForService;
      case SearchMode.orders:
        return intent == OpportunityIntentType.lookingForSpecialist ||
            intent == OpportunityIntentType.projectOrder;
    }
  }

  static String _modeReasonLabel(OpportunityIntentType intent) {
    switch (intent) {
      case OpportunityIntentType.lookingForService:
        return 'запрос подходит для поиска клиентов';
      case OpportunityIntentType.lookingForSpecialist:
        return 'компания или команда ищет специалиста';
      case OpportunityIntentType.projectOrder:
        return 'запрос на проект / подряд';
    }
  }

  static List<String> _tokenize(String input) {
    final cleaned = input
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s+#-]', unicode: true), ' ');
    return cleaned
        .split(RegExp(r'\s+'))
        .where((word) => word.length >= 3 && !_stopWords.contains(word))
        .toList();
  }

  static const Set<String> _stopWords = {
    'ищу',
    'нужен',
    'для',
    'или',
    'как',
    'что',
    'это',
    'при',
    'без',
    'про',
    'наш',
    'ваш',
    'the',
    'and',
    'for',
    'with',
  };

  static String _buildDraft(RawThreadsPost post, SearchProfile? profile) {
    final offer = (profile?.offer.trim().isNotEmpty ?? false)
        ? profile!.offer.trim()
        : 'мобильной разработкой';

    if (post.language == 'kk') {
      if (post.intentType == OpportunityIntentType.lookingForService) {
        return 'Сәлеметсіз бе! Жазбаңызды көрдім — $offer бағыты бойынша көмектесе аламын. Егер ыңғайлы болса, мақсатыңызды және аптасына қанша уақыт бөле алатыныңызды қысқаша жазып жіберіңіз, жоспар құрып берейін.';
      }
      return 'Сәлеметсіз бе! Жобаңыз қызық екен. Мен $offer бағыты бойынша жұмыс істеймін. Қысқаша тапсырма мен мерзімдерді бөліссеңіз, тәжірибемді және қалай көмектесе алатынымды жіберейін.';
    }

    if (post.language == 'en') {
      return 'Hi! Saw your post — I work on $offer and would be glad to help. Feel free to share a few details on scope and timeline, and I can send over relevant examples.';
    }

    switch (post.intentType) {
      case OpportunityIntentType.lookingForService:
        return 'Привет! Увидел ваш пост — как раз занимаюсь направлением «$offer». Могу подсказать, с чего лучше начать и как выстроить план. Напишите, какая у вас сейчас точка А, обсудим формат.';
      case OpportunityIntentType.lookingForSpecialist:
        return 'Здравствуйте! Заинтересовал ваш запрос — специализируюсь на направлении «$offer». Могу поделиться релевантными кейсами и обсудить задачи проекта. Куда удобнее написать?';
      case OpportunityIntentType.projectOrder:
        return 'Здравствуйте! Увидел задачу в Threads — работаю в направлении «$offer». Готов посмотреть текущее состояние проекта и подсказать план запуска. Если актуально, давайте обсудим детали.';
    }
  }
}
