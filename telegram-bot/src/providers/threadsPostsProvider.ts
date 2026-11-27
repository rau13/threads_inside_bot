import type { ThreadsPost } from '../types/domain.js';

export interface FetchPostsQuery {
  keywords: string[];
  limit?: number;
}

/**
 * Единый интерфейс источника публикаций Threads.
 *
 * Позволяет использовать DemoThreadsPostsProvider в MVP и подключить
 * OfficialThreadsPostsProvider после прохождения Meta App Review
 * (разрешение `threads_keyword_search`) без переписывания логики бота.
 */
export interface ThreadsPostsProvider {
  readonly isDemo: boolean;
  readonly sourceLabel: string;
  fetchRecentPosts(query: FetchPostsQuery): Promise<ThreadsPost[]>;
}
