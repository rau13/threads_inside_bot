import assert from 'node:assert/strict';
import test from 'node:test';

import { SqliteRepository } from '../src/db/sqliteRepository.js';
import { classifyPost } from '../src/processing/intentClassifier.js';
import { OpportunityService } from '../src/processing/opportunityService.js';
import { matchPostToProfile } from '../src/processing/profileMatcher.js';
import { DemoThreadsPostsProvider } from '../src/providers/demoThreadsPostsProvider.js';
import {
  OfficialThreadsPostsProvider,
  buildThreadsAuthorizeUrl,
  exchangeCodeForLongLivedToken,
  refreshThreadsLongLivedToken,
} from '../src/providers/officialThreadsPostsProvider.js';
import type { ThreadsPost } from '../src/types/domain.js';

function makePost(overrides: Partial<ThreadsPost>): ThreadsPost {
  return {
    externalId: 'post_1',
    permalink: 'https://www.threads.net/@user/post/1',
    authorHandle: '@demo_user',
    postText: '',
    publishedAt: new Date().toISOString(),
    isDemo: true,
    source: 'demo',
    ...overrides,
  };
}

test('Stage 1: classifies RU/KK/EN intents and filters seeking_job, self_promotion, irrelevant', () => {
  const mentorRu = classifyPost(
    makePost({
      postText: 'Ребят, посоветуйте ментора по Flutter, хочу собрать своё первое приложение онлайн',
    }),
  );
  assert.equal(mentorRu.intent, 'looking_for_service');
  assert.equal(mentorRu.language, 'ru');
  assert.equal(mentorRu.budget, null);
  assert.equal(mentorRu.location, 'Удалённо');

  const orderKk = classifyPost(
    makePost({
      postText: 'Алматыдағы стартапқа Flutter-әзірлеуші керек. Жоба 2 айға, қашықтан жұмыс істеуге болады.',
    }),
  );
  assert.equal(orderKk.intent, 'project_order');
  assert.equal(orderKk.language, 'kk');
  assert.equal(orderKk.location, 'Алматы / Удалённо');

  const jobSeeker = classifyPost(
    makePost({
      postText: 'Ищу работу Flutter-разработчиком, открыт к предложениям, скину резюме.',
    }),
  );
  assert.equal(jobSeeker.intent, 'seeking_job');

  const promo = classifyPost(
    makePost({
      postText: 'Делаю мобильные приложения на заказ под ключ! Пишите в личку за прайсом.',
    }),
  );
  assert.equal(promo.intent, 'self_promotion');

  const irrelevant = classifyPost(
    makePost({
      postText: 'Сегодня попробовал лучший матча-латте в центре Алматы!',
    }),
  );
  assert.equal(irrelevant.intent, 'irrelevant');
});

test('Stage 2 + SQLite deduplication, status persistence, and subscription admin controls', async () => {
  const repo = new SqliteRepository(':memory:');
  try {
    const user = repo.getOrCreateUser({
      telegramId: 1001,
      username: 'flutter_dev',
      firstName: 'Алибек',
    });

    // Новый пользователь всегда бесплатный
    assert.equal(user.subscriptionPlan, 'free');
    assert.equal(user.subscriptionStatus, 'inactive');

    const configured = repo.updateUser(user.telegramId, {
      offer: 'Менторство и разработка на Flutter',
      skills: ['Flutter', 'Dart', 'Менторство'],
      mode: 'both',
      locations: ['Алматы'],
      remoteAllowed: true,
      languages: ['ru', 'kk', 'en'],
      includeKeywords: ['flutter', 'приложение'],
      excludeKeywords: ['бесплатно'],
    });

    const provider = new DemoThreadsPostsProvider();
    const service = new OpportunityService(provider, repo);

    const firstScan = await service.scanForUser(configured, 10);
    assert.ok(firstScan.matched.length >= 4);
    assert.ok(firstScan.filteredOutCount >= 3); // seeking_job + self_promo + irrelevant

    // Сохранение статуса карточки
    const firstOpp = firstScan.matched[0];
    const saved = repo.updateOpportunityStatus(firstOpp.id, user.telegramId, 'saved');
    assert.equal(saved?.status, 'saved');

    // Повторный скан не создаёт дублей и сохраняет статус 'saved'
    const secondScan = await service.scanForUser(configured, 10);
    const sameOpp = secondScan.matched.find((item) => item.externalId === firstOpp.externalId);
    assert.ok(sameOpp);
    assert.equal(sameOpp.id, firstOpp.id);
    assert.equal(sameOpp.status, 'saved');

    // Ручной анализ поста с исключением отсеивается
    const excluded = service.analyzeManualText({
      user: configured,
      rawInput: 'Ищу наставника по Flutter бесплатно за отзыв',
    });
    assert.equal(excluded.isActionable, false);

    // Выдача раннего доступа администратором
    const granted = repo.setSubscription({
      telegramId: user.telegramId,
      plan: 'early_access',
      status: 'active',
      expiresAt: new Date(Date.now() + 30 * 86_400_000).toISOString(),
      grantedBy: 9999,
    });
    assert.equal(granted?.subscriptionPlan, 'early_access');
    assert.equal(granted?.subscriptionStatus, 'active');

    // Проверка прямого матчинга бюджета
    const orderClassified = classifyPost(
      makePost({
        postText:
          'Ищем Flutter-разработчика на проект. Удалённо, бюджет 850 000 ₸, старт в течение 2 недель.',
      }),
    );
    const evaluation = matchPostToProfile(orderClassified, configured);
    assert.equal(evaluation.isActionable, true);
    assert.equal(orderClassified.budget, '850 000 ₸');
    assert.ok(evaluation.matchScore >= 70);
  } finally {
    repo.close();
  }
});

test('OfficialThreadsPostsProvider OAuth helpers, verifyConnection, and keyword_search mapping', async () => {
  const authUrl = buildThreadsAuthorizeUrl({
    appId: '123456',
    redirectUri: 'https://example.com/callback',
  });
  assert.ok(authUrl.startsWith('https://threads.net/oauth/authorize'));
  assert.ok(authUrl.includes('threads_basic%2Cthreads_keyword_search'));

  const mockFetch: typeof fetch = async (input) => {
    const url = typeof input === 'string' ? input : input.toString();
    if (url.includes('/oauth/access_token')) {
      return new Response(JSON.stringify({ access_token: 'short_tok' }), {
        status: 200,
      });
    }
    if (url.includes('/access_token')) {
      return new Response(
        JSON.stringify({ access_token: 'long_tok_60d', expires_in: 5184000 }),
        { status: 200 },
      );
    }
    if (url.includes('/refresh_access_token')) {
      return new Response(
        JSON.stringify({ access_token: 'refreshed_tok', expires_in: 5184000 }),
        { status: 200 },
      );
    }
    if (url.includes('/me')) {
      return new Response(
        JSON.stringify({ id: '999', username: 'rauan_dev' }),
        { status: 200 },
      );
    }
    if (url.includes('/keyword_search')) {
      return new Response(
        JSON.stringify({
          data: [
            {
              id: 'th_101',
              text: 'Ищу ментора по Flutter онлайн',
              username: 'client_real',
              permalink: 'https://www.threads.net/@client_real/post/th_101',
              timestamp: '2026-11-22T10:00:00.000Z',
            },
          ],
        }),
        { status: 200 },
      );
    }
    return new Response(JSON.stringify({ error: { message: 'Not found' } }), {
      status: 404,
    });
  };

  const exchanged = await exchangeCodeForLongLivedToken({
    appId: '123456',
    appSecret: 'secret',
    redirectUri: 'https://example.com/callback',
    code: 'auth_code_123#_',
    fetchImpl: mockFetch,
  });
  assert.equal(exchanged.accessToken, 'long_tok_60d');

  const refreshed = await refreshThreadsLongLivedToken({
    accessToken: exchanged.accessToken,
    fetchImpl: mockFetch,
  });
  assert.equal(refreshed.accessToken, 'refreshed_tok');

  const provider = new OfficialThreadsPostsProvider(
    refreshed.accessToken,
    'https://graph.threads.net/v1.0',
    mockFetch,
  );
  const status = await provider.verifyConnection();
  assert.equal(status.ok, true);
  assert.equal(status.username, 'rauan_dev');
  assert.equal(status.keywordSearchWorks, true);
  assert.equal(status.sampleResultsCount, 1);

  const posts = await provider.fetchRecentPosts({ keywords: ['flutter'] });
  assert.equal(posts.length, 1);
  assert.equal(posts[0].isDemo, false);
  assert.equal(posts[0].source, 'official');
  assert.equal(posts[0].authorHandle, '@client_real');
});
