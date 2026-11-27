import type { ThreadsPost } from '../types/domain.js';
import type { FetchPostsQuery, ThreadsPostsProvider } from './threadsPostsProvider.js';

/**
 * Локальный демонстрационный источник постов Threads.
 * Все записи явно помечены `isDemo: true` и `source: 'demo'`.
 */
export class DemoThreadsPostsProvider implements ThreadsPostsProvider {
  readonly isDemo = true;
  readonly sourceLabel = 'Демо-режим (тестовые примеры)';

  async fetchRecentPosts(query: FetchPostsQuery): Promise<ThreadsPost[]> {
    const now = Date.now();
    const minutesAgo = (m: number) => new Date(now - m * 60_000).toISOString();

    const posts: ThreadsPost[] = [
      {
        externalId: 'demo_tg_1',
        permalink: 'https://www.threads.net',
        authorHandle: '@demo_arman_dev',
        postText:
          'Ребят, посоветуйте толкового ментора по Flutter! Хочу собрать своё первое мобильное приложение с нуля, готов заниматься 2 раза в неделю онлайн.',
        publishedAt: minutesAgo(18),
        isDemo: true,
        source: 'demo',
      },
      {
        externalId: 'demo_tg_2',
        permalink: 'https://www.threads.net',
        authorHandle: '@demo_nomad_product',
        postText:
          'Ищем Flutter-разработчика на проект: нужно доработать мобильное приложение доставки (iOS + Android). Удалённо, бюджет 850 000 ₸, старт в течение 2 недель.',
        publishedAt: minutesAgo(65),
        isDemo: true,
        source: 'demo',
      },
      {
        externalId: 'demo_tg_3',
        permalink: 'https://www.threads.net',
        authorHandle: '@demo_dina_founder',
        postText:
          'Кто шарит во Flutter и публикации в App Store / Google Play? Приложение почти готово, нужен подрядчик довести до релиза. Алматы или удалённо.',
        publishedAt: minutesAgo(130),
        isDemo: true,
        source: 'demo',
      },
      {
        externalId: 'demo_tg_4',
        permalink: 'https://www.threads.net',
        authorHandle: '@demo_nurbol_kz',
        postText:
          'Flutter бойынша тәлімгер іздеймін. Өзімнің алғашқы мобильді қосымшамды жасап шығарғым келеді, онлайн сабақ алуға дайынмын.',
        publishedAt: minutesAgo(195),
        isDemo: true,
        source: 'demo',
      },
      {
        externalId: 'demo_tg_5',
        permalink: 'https://www.threads.net',
        authorHandle: '@demo_alatau_lab',
        postText:
          'Алматыдағы стартапқа мобильді қосымша жасайтын Flutter-әзірлеуші керек. Жоба 2 айға, қашықтан жұмыс істеуге болады.',
        publishedAt: minutesAgo(260),
        isDemo: true,
        source: 'demo',
      },
      {
        externalId: 'demo_tg_6',
        permalink: 'https://www.threads.net',
        authorHandle: '@demo_alex_ventures',
        postText:
          'Looking for a Flutter contractor to build an MVP for our fintech app. Remote, 6 weeks timeline, $4,000 fixed budget.',
        publishedAt: minutesAgo(310),
        isDemo: true,
        source: 'demo',
      },
      {
        externalId: 'demo_tg_7',
        permalink: 'https://www.threads.net',
        authorHandle: '@demo_coffee_astana',
        postText:
          'Ищу SMM-специалиста и дизайнера для упаковки Instagram и Threads кофейни в Астане. Бюджет обсудим лично.',
        publishedAt: minutesAgo(360),
        isDemo: true,
        source: 'demo',
      },
      // Пост «ищет работу» — должен отсеиваться этапом 1
      {
        externalId: 'demo_tg_seeking_job',
        permalink: 'https://www.threads.net',
        authorHandle: '@demo_junior_kz',
        postText:
          'Ищу работу Flutter-разработчиком (Junior/Middle), открыт к предложениям, могу скинуть резюме и портфолио.',
        publishedAt: minutesAgo(90),
        isDemo: true,
        source: 'demo',
      },
      // Пост «реклама своих услуг» — должен отсеиваться этапом 1
      {
        externalId: 'demo_tg_self_promo',
        permalink: 'https://www.threads.net',
        authorHandle: '@demo_studio_promo',
        postText:
          'Делаю мобильные приложения на Flutter на заказ под ключ! Беру 2 проекта на следующий месяц, пишите в личку за прайсом.',
        publishedAt: minutesAgo(110),
        isDemo: true,
        source: 'demo',
      },
      // Нерелевантный пост — должен отсеиваться этапом 1
      {
        externalId: 'demo_tg_irrelevant',
        permalink: 'https://www.threads.net',
        authorHandle: '@demo_almaty_walks',
        postText:
          'Сегодня попробовал новый матча-латте в кофейне на Абая — лучший кофе за неделю! Кто ещё любит гулять по центру Алматы?',
        publishedAt: minutesAgo(75),
        isDemo: true,
        source: 'demo',
      },
    ];

    const limit = query.limit ?? posts.length;
    return posts.slice(0, limit);
  }
}
