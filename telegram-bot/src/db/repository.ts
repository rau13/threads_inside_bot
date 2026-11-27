import type {
  ClassifiedPost,
  OpportunityRecord,
  OpportunityStatus,
  SubscriptionPlan,
  SubscriptionStatus,
  UserProfile,
} from '../types/domain.js';

export interface UpsertOpportunityInput {
  userTelegramId: number;
  classifiedPost: ClassifiedPost;
  matchScore: number;
  matchReason: string;
  replyDraft: string;
}

export interface BotRepository {
  getOrCreateUser(params: {
    telegramId: number;
    username: string | null;
    firstName: string | null;
  }): UserProfile;

  getUser(telegramId: number): UserProfile | null;

  listActiveUsers(): UserProfile[];

  updateUser(
    telegramId: number,
    patch: Partial<Omit<UserProfile, 'telegramId' | 'createdAt' | 'updatedAt'>>,
  ): UserProfile;

  setSubscription(params: {
    telegramId: number;
    plan: SubscriptionPlan;
    status: SubscriptionStatus;
    expiresAt: string | null;
    grantedBy: number | null;
  }): UserProfile | null;

  /**
   * Сохраняет пост с дедупликацией по externalId или permalink,
   * а также привязку (оценку совпадения, причину и черновик) для пользователя.
   * Если карточка для пользователя уже существует, сохраняет её текущий статус.
   */
  upsertOpportunity(input: UpsertOpportunityInput): OpportunityRecord;

  getOpportunityById(
    opportunityId: number,
    userTelegramId: number,
  ): OpportunityRecord | null;

  listUserOpportunities(params: {
    userTelegramId: number;
    status?: OpportunityStatus;
    limit?: number;
  }): OpportunityRecord[];

  updateOpportunityStatus(
    opportunityId: number,
    userTelegramId: number,
    status: OpportunityStatus,
  ): OpportunityRecord | null;

  close(): void;
}
