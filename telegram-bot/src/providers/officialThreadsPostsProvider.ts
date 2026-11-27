import type { ThreadsPost } from '../types/domain.js';
import type { FetchPostsQuery, ThreadsPostsProvider } from './threadsPostsProvider.js';

interface OfficialThreadsSearchResponse {
  data?: Array<{
    id: string;
    text?: string;
    username?: string;
    permalink?: string;
    timestamp?: string;
  }>;
  error?: {
    message?: string;
    code?: number;
  };
}

interface ThreadsMeResponse {
  id?: string;
  username?: string;
  error?: {
    message?: string;
    code?: number;
  };
}

interface ThreadsTokenResponse {
  access_token?: string;
  token_type?: string;
  expires_in?: number;
  user_id?: string | number;
  error?: {
    message?: string;
    code?: number;
  };
  error_message?: string;
}

export interface ThreadsConnectionStatus {
  ok: boolean;
  username: string | null;
  userId: string | null;
  keywordSearchWorks: boolean;
  sampleResultsCount: number;
  errorMessage: string | null;
}

export interface LongLivedTokenResult {
  accessToken: string;
  expiresInSeconds: number;
}

export const THREADS_REQUIRED_SCOPES = [
  'threads_basic',
  'threads_keyword_search',
] as const;

export function buildThreadsAuthorizeUrl(params: {
  appId: string;
  redirectUri: string;
  state?: string;
}): string {
  const url = new URL('https://threads.net/oauth/authorize');
  url.searchParams.set('client_id', params.appId);
  url.searchParams.set('redirect_uri', params.redirectUri);
  url.searchParams.set('scope', THREADS_REQUIRED_SCOPES.join(','));
  url.searchParams.set('response_type', 'code');
  if (params.state) {
    url.searchParams.set('state', params.state);
  }
  return url.toString();
}

export async function exchangeCodeForLongLivedToken(params: {
  appId: string;
  appSecret: string;
  redirectUri: string;
  code: string;
  fetchImpl?: typeof fetch;
}): Promise<LongLivedTokenResult> {
  const fetcher = params.fetchImpl ?? fetch;

  // Шаг 1: обмен authorization code на short-lived token (1 час)
  const form = new URLSearchParams();
  form.set('client_id', params.appId);
  form.set('client_secret', params.appSecret);
  form.set('grant_type', 'authorization_code');
  form.set('redirect_uri', params.redirectUri);
  form.set('code', params.code.replace(/#_$/, ''));

  const shortRes = await fetcher('https://graph.threads.net/oauth/access_token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: form.toString(),
  });
  const shortPayload = (await shortRes.json()) as ThreadsTokenResponse;
  if (!shortRes.ok || !shortPayload.access_token) {
    throw new Error(
      `Ошибка получения short-lived токена: ${shortPayload.error?.message ?? shortPayload.error_message ?? shortRes.statusText}`,
    );
  }

  // Шаг 2: обмен short-lived token на long-lived token (60 дней)
  const longUrl = new URL('https://graph.threads.net/access_token');
  longUrl.searchParams.set('grant_type', 'th_exchange_token');
  longUrl.searchParams.set('client_secret', params.appSecret);
  longUrl.searchParams.set('access_token', shortPayload.access_token);

  const longRes = await fetcher(longUrl);
  const longPayload = (await longRes.json()) as ThreadsTokenResponse;
  if (!longRes.ok || !longPayload.access_token) {
    throw new Error(
      `Ошибка обмена на long-lived токен: ${longPayload.error?.message ?? longPayload.error_message ?? longRes.statusText}`,
    );
  }

  return {
    accessToken: longPayload.access_token,
    expiresInSeconds: longPayload.expires_in ?? 5_184_000,
  };
}

export async function refreshThreadsLongLivedToken(params: {
  accessToken: string;
  fetchImpl?: typeof fetch;
}): Promise<LongLivedTokenResult> {
  const fetcher = params.fetchImpl ?? fetch;
  const url = new URL('https://graph.threads.net/refresh_access_token');
  url.searchParams.set('grant_type', 'th_refresh_token');
  url.searchParams.set('access_token', params.accessToken);

  const res = await fetcher(url);
  const payload = (await res.json()) as ThreadsTokenResponse;
  if (!res.ok || !payload.access_token) {
    throw new Error(
      `Ошибка обновления токена: ${payload.error?.message ?? payload.error_message ?? res.statusText}`,
    );
  }

  return {
    accessToken: payload.access_token,
    expiresInSeconds: payload.expires_in ?? 5_184_000,
  };
}

/**
 * Официальный провайдер Meta Threads API (`GET /v1.0/keyword_search`).
 *
 * Требования Meta for Developers:
 * - Зарегистрированное приложение Meta App с включённым Threads Use Case;
 * - Разрешения `threads_basic` и `threads_keyword_search`;
 * - Прохождение Meta App Review для поиска по публичным постам
 *   (до одобрения API ищет только собственные посты авторизованного аккаунта).
 */
export class OfficialThreadsPostsProvider implements ThreadsPostsProvider {
  readonly isDemo = false;
  readonly sourceLabel = 'Официальный Threads API';

  constructor(
    private readonly accessToken: string,
    private readonly baseUrl = 'https://graph.threads.net/v1.0',
    private readonly fetchImpl: typeof fetch = fetch,
  ) {}

  async verifyConnection(): Promise<ThreadsConnectionStatus> {
    const cleanBase = this.baseUrl.replace(/\/$/, '');

    try {
      const meUrl = new URL(`${cleanBase}/me`);
      meUrl.searchParams.set('fields', 'id,username');
      meUrl.searchParams.set('access_token', this.accessToken);

      const meRes = await this.fetchImpl(meUrl);
      const mePayload = (await meRes.json()) as ThreadsMeResponse;
      if (!meRes.ok || mePayload.error || !mePayload.id) {
        return {
          ok: false,
          username: null,
          userId: null,
          keywordSearchWorks: false,
          sampleResultsCount: 0,
          errorMessage:
            mePayload.error?.message ?? `HTTP ${meRes.status}: неверный токен`,
        };
      }

      const searchUrl = new URL(`${cleanBase}/keyword_search`);
      searchUrl.searchParams.set('q', 'flutter');
      searchUrl.searchParams.set('search_type', 'RECENT');
      searchUrl.searchParams.set('fields', 'id,text,username,permalink,timestamp');
      searchUrl.searchParams.set('access_token', this.accessToken);

      const searchRes = await this.fetchImpl(searchUrl);
      const searchPayload =
        (await searchRes.json()) as OfficialThreadsSearchResponse;
      if (!searchRes.ok || searchPayload.error) {
        return {
          ok: true,
          username: mePayload.username ?? null,
          userId: mePayload.id,
          keywordSearchWorks: false,
          sampleResultsCount: 0,
          errorMessage:
            searchPayload.error?.message ??
            `keyword_search вернул HTTP ${searchRes.status}`,
        };
      }

      return {
        ok: true,
        username: mePayload.username ?? null,
        userId: mePayload.id,
        keywordSearchWorks: true,
        sampleResultsCount: searchPayload.data?.length ?? 0,
        errorMessage: null,
      };
    } catch (error) {
      return {
        ok: false,
        username: null,
        userId: null,
        keywordSearchWorks: false,
        sampleResultsCount: 0,
        errorMessage: error instanceof Error ? error.message : String(error),
      };
    }
  }

  async fetchRecentPosts(query: FetchPostsQuery): Promise<ThreadsPost[]> {
    const cleanKeywords = Array.from(
      new Set(
        query.keywords
          .map((k) => k.trim().toLowerCase())
          .filter((k) => k.length >= 2),
      ),
    ).slice(0, 5);

    if (cleanKeywords.length === 0) {
      return [];
    }

    const byId = new Map<string, ThreadsPost>();
    const cleanBase = this.baseUrl.replace(/\/$/, '');

    for (const keyword of cleanKeywords) {
      const url = new URL(`${cleanBase}/keyword_search`);
      url.searchParams.set('q', keyword);
      url.searchParams.set('search_type', 'RECENT');
      url.searchParams.set('limit', '100');
      url.searchParams.set('fields', 'id,text,username,permalink,timestamp');
      url.searchParams.set('access_token', this.accessToken);

      const response = await this.fetchImpl(url);
      const payload = (await response.json()) as OfficialThreadsSearchResponse;

      if (!response.ok || payload.error) {
        throw new Error(
          `Threads API error (${response.status}): ${payload.error?.message ?? 'Unknown error'}`,
        );
      }

      for (const item of payload.data ?? []) {
        if (!item.id || !item.text) continue;
        byId.set(item.id, {
          externalId: item.id,
          permalink: item.permalink ?? null,
          authorHandle: item.username
            ? `@${item.username.replace(/^@/, '')}`
            : null,
          postText: item.text,
          publishedAt: item.timestamp ?? new Date().toISOString(),
          isDemo: false,
          source: 'official',
        });
      }
    }

    const posts = Array.from(byId.values());
    return query.limit ? posts.slice(0, query.limit) : posts;
  }
}
