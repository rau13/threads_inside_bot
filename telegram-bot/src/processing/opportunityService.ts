import crypto from 'node:crypto';

import type { BotRepository } from '../db/repository.js';
import type { ThreadsPostsProvider } from '../providers/threadsPostsProvider.js';
import type {
  ClassifiedPost,
  OpportunityRecord,
  ThreadsPost,
  UserProfile,
} from '../types/domain.js';
import { classifyPost } from './intentClassifier.js';
import { matchPostToProfile } from './profileMatcher.js';

export interface FeedScanResult {
  matched: OpportunityRecord[];
  filteredOutCount: number;
  totalScanned: number;
}

export interface ManualAnalysisResult {
  classified: ClassifiedPost;
  opportunity: OpportunityRecord | null;
  matchScore: number;
  matchReason: string;
  replyDraft: string;
  isActionable: boolean;
}

export class OpportunityService {
  constructor(
    private readonly provider: ThreadsPostsProvider,
    private readonly repo: BotRepository,
  ) {}

  get isDemoMode(): boolean {
    return this.provider.isDemo;
  }

  get sourceLabel(): string {
    return this.provider.sourceLabel;
  }

  async scanForUser(user: UserProfile, limit = 10): Promise<FeedScanResult> {
    const keywords = [
      ...user.includeKeywords,
      ...user.skills,
      ...(user.offer ? [user.offer] : []),
    ];

    const posts = await this.provider.fetchRecentPosts({ keywords, limit: 100 });
    const matched: OpportunityRecord[] = [];
    let filteredOutCount = 0;

    for (const post of posts) {
      const classified = classifyPost(post);
      const evaluation = matchPostToProfile(classified, user);

      if (!evaluation.isActionable) {
        filteredOutCount++;
        continue;
      }

      const record = this.repo.upsertOpportunity({
        userTelegramId: user.telegramId,
        classifiedPost: classified,
        matchScore: evaluation.matchScore,
        matchReason: evaluation.matchReason,
        replyDraft: evaluation.replyDraft,
      });

      if (record.status !== 'dismissed') {
        matched.push(record);
      }
    }

    matched.sort((a, b) => b.matchScore - a.matchScore);
    return {
      matched: matched.slice(0, limit),
      filteredOutCount,
      totalScanned: posts.length,
    };
  }

  /**
   * Ручной анализ поста, который пользователь прислал боту текстом
   * (или текстом вместе со ссылкой на Threads).
   * Бот никогда не скрейпит ссылку.
   */
  analyzeManualText(params: {
    user: UserProfile;
    rawInput: string;
  }): ManualAnalysisResult {
    const urlMatch = params.rawInput.match(/https?:\/\/\S+/i);
    const permalink = urlMatch ? urlMatch[0] : null;
    const cleanedText = params.rawInput.replace(/https?:\/\/\S+/gi, '').trim();

    const hash = crypto
      .createHash('sha256')
      .update(permalink ?? cleanedText)
      .digest('hex')
      .slice(0, 16);

    const post: ThreadsPost = {
      externalId: `manual_${hash}`,
      permalink,
      authorHandle: null,
      postText: cleanedText || params.rawInput.trim(),
      publishedAt: new Date().toISOString(),
      isDemo: false,
      source: 'manual',
    };

    const classified = classifyPost(post);
    const evaluation = matchPostToProfile(classified, params.user);

    let opportunity: OpportunityRecord | null = null;
    if (evaluation.isActionable) {
      opportunity = this.repo.upsertOpportunity({
        userTelegramId: params.user.telegramId,
        classifiedPost: classified,
        matchScore: evaluation.matchScore,
        matchReason: evaluation.matchReason,
        replyDraft: evaluation.replyDraft,
      });
    }

    return {
      classified,
      opportunity,
      matchScore: evaluation.matchScore,
      matchReason: evaluation.matchReason,
      replyDraft: evaluation.replyDraft,
      isActionable: evaluation.isActionable,
    };
  }
}
