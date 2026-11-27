import '../models/opportunity.dart';
import '../models/search_profile.dart';
import 'threads_opportunity_provider.dart';

/// Локальный демонстрационный источник данных.
///
/// Используется до подключения официального Threads API
/// (`GET /v1.0/keyword_search` с подтверждённым разрешением
/// `threads_keyword_search`). Все карточки явно помечены `isDemo: true`.
class DemoThreadsOpportunityProvider implements ThreadsOpportunityProvider {
  DemoThreadsOpportunityProvider({this.simulateDelay = true});

  final bool simulateDelay;
  bool shouldFailNextFetch = false;

  @override
  bool get isDemoSource => true;

  @override
  String get sourceName => 'Локальные демо-данные';

  @override
  Future<List<Opportunity>> fetchOpportunities({
    required List<SearchProfile> profiles,
  }) async {
    if (simulateDelay) {
      await Future<void>.delayed(const Duration(milliseconds: 350));
    }

    if (shouldFailNextFetch) {
      shouldFailNextFetch = false;
      throw Exception(
        'Не удалось загрузить ленту возможностей. Проверьте подключение и попробуйте снова.',
      );
    }

    final now = DateTime.now();
    final rawPosts = <RawThreadsPost>[
      RawThreadsPost(
        id: 'demo_opp_1',
        postText:
            'Ищу наставника по Flutter, хочу собрать своё первое приложение. Опыт в коде небольшой, готов заниматься 2 раза в неделю онлайн. Буду рад рекомендациям!',
        authorHandle: '@demo_arman_dev',
        permalink: 'https://www.threads.net',
        publishedAt: now.subtract(const Duration(minutes: 24)),
        intentType: OpportunityIntentType.lookingForService,
        language: 'ru',
        isDemo: true,
        location: 'Удалённо',
        budget: null,
        timeline: null,
        tags: const ['flutter', 'менторство', 'наставник', 'приложение'],
      ),
      RawThreadsPost(
        id: 'demo_opp_2',
        postText:
            'Ищем Flutter-разработчика на проект: нужно доработать мобильное приложение для сервиса доставки (iOS и Android). Формат удалённый, бюджет 800 000 ₸, старт в течение 2 недель.',
        authorHandle: '@demo_nomad_product',
        permalink: 'https://www.threads.net',
        publishedAt: now.subtract(const Duration(hours: 1, minutes: 15)),
        intentType: OpportunityIntentType.lookingForSpecialist,
        language: 'ru',
        isDemo: true,
        location: 'Удалённо',
        budget: '800 000 ₸',
        timeline: 'Старт в течение 2 недель',
        tags: const ['flutter', 'разработка', 'мобильное приложение', 'ios', 'android'],
      ),
      RawThreadsPost(
        id: 'demo_opp_3',
        postText:
            'Нужен специалист, который поможет запустить мобильное приложение в App Store и Google Play. Почти всё уже собрано на Flutter, но застряли на ревью и пуш-уведомлениях. Алматы или удалённо.',
        authorHandle: '@demo_dina_founder',
        permalink: 'https://www.threads.net',
        publishedAt: now.subtract(const Duration(hours: 2, minutes: 40)),
        intentType: OpportunityIntentType.projectOrder,
        language: 'ru',
        isDemo: true,
        location: 'Алматы / Удалённо',
        budget: null,
        timeline: null,
        tags: const ['flutter', 'мобильное приложение', 'разработка', 'app store'],
      ),
      RawThreadsPost(
        id: 'demo_opp_4',
        postText:
            'Flutter бойынша тәлімгер іздеймін. Өзімнің алғашқы мобильді қосымшамды жасап шығарғым келеді, аптасына 2 рет онлайн сабақ алуға дайынмын.',
        authorHandle: '@demo_nurbol_kz',
        permalink: 'https://www.threads.net',
        publishedAt: now.subtract(const Duration(hours: 3, minutes: 10)),
        intentType: OpportunityIntentType.lookingForService,
        language: 'kk',
        isDemo: true,
        location: 'Удалённо',
        budget: null,
        timeline: null,
        tags: const ['flutter', 'менторство', 'тәлімгер', 'қосымша'],
      ),
      RawThreadsPost(
        id: 'demo_opp_5',
        postText:
            'Алматыдағы стартапқа мобильді қосымша жасайтын Flutter-әзірлеуші керек. Жоба 2 айға, қашықтан жұмыс істеуге болады.',
        authorHandle: '@demo_alatau_lab',
        permalink: 'https://www.threads.net',
        publishedAt: now.subtract(const Duration(hours: 5)),
        intentType: OpportunityIntentType.projectOrder,
        language: 'kk',
        isDemo: true,
        location: 'Алматы / Удалённо',
        budget: null,
        timeline: '2 месяца',
        tags: const ['flutter', 'мобильное приложение', 'әзірлеуші', 'разработка'],
      ),
      RawThreadsPost(
        id: 'demo_opp_6',
        postText:
            'Looking for a Flutter contractor to build an MVP for a personal finance app. Remote, 6-week timeline, \$4,000 fixed budget.',
        authorHandle: '@demo_alex_ventures',
        permalink: 'https://www.threads.net',
        publishedAt: now.subtract(const Duration(hours: 6, minutes: 30)),
        intentType: OpportunityIntentType.projectOrder,
        language: 'en',
        isDemo: true,
        location: 'Удалённо',
        budget: '\$4,000',
        timeline: '6 недель',
        tags: const ['flutter', 'mobile', 'mvp', 'разработка'],
      ),
      RawThreadsPost(
        id: 'demo_opp_7',
        postText:
            'Ищу SMM-специалиста и дизайнера для упаковки Instagram и Threads кофейни в Астане. Хотим обновить визуал и контент-план со следующего месяца.',
        authorHandle: '@demo_coffee_astana',
        permalink: 'https://www.threads.net',
        publishedAt: now.subtract(const Duration(hours: 8)),
        intentType: OpportunityIntentType.lookingForService,
        language: 'ru',
        isDemo: true,
        location: 'Астана',
        budget: null,
        timeline: 'Со следующего месяца',
        tags: const ['smm', 'дизайн', 'контент', 'визуал'],
      ),
      // Нерелевантный пост для демонстрации фильтрации и низкой оценки совпадения
      RawThreadsPost(
        id: 'demo_opp_irrelevant',
        postText:
            'Сегодня наконец-то попробовал новый матча-латте в кофейне на Абая — лучший кофе за эту неделю! Кто ещё любит гулять по центру Алматы в субботу?',
        authorHandle: '@demo_almaty_walks',
        permalink: 'https://www.threads.net',
        publishedAt: now.subtract(const Duration(hours: 1, minutes: 50)),
        intentType: OpportunityIntentType.lookingForService,
        language: 'ru',
        isDemo: true,
        location: 'Алматы',
        budget: null,
        timeline: null,
        tags: const ['кофе', 'прогулка'],
      ),
    ];

    final evaluated = rawPosts
        .map(
          (post) => OpportunityMatchEngine.evaluate(
            post: post,
            profiles: profiles,
          ),
        )
        .toList();

    evaluated.sort((a, b) => b.matchScore.compareTo(a.matchScore));
    return evaluated;
  }
}
