export type SearchMode = 'clients' | 'orders' | 'both';

export type PostLanguage = 'ru' | 'kk' | 'en';

export type PostIntent =
  | 'looking_for_service'
  | 'looking_for_specialist'
  | 'project_order'
  | 'seeking_job'
  | 'self_promotion'
  | 'irrelevant';

export type OpportunityIntent =
  | 'looking_for_service'
  | 'looking_for_specialist'
  | 'project_order';

export type OpportunityStatus = 'new' | 'saved' | 'replied' | 'dismissed';

export type NotificationFrequency = 'instant' | 'hourly' | 'daily';

export type SubscriptionPlan = 'free' | 'early_access' | 'pro';

export type SubscriptionStatus = 'inactive' | 'active' | 'expired';

export type OnboardingStep =
  | 'idle'
  | 'awaiting_offer'
  | 'awaiting_mode'
  | 'awaiting_locations'
  | 'awaiting_languages'
  | 'awaiting_project_types'
  | 'awaiting_include_keywords'
  | 'awaiting_exclude_keywords';

export interface UserProfile {
  telegramId: number;
  username: string | null;
  firstName: string | null;
  offer: string;
  skills: string[];
  mode: SearchMode;
  locations: string[];
  remoteAllowed: boolean;
  languages: PostLanguage[];
  projectTypes: string[];
  includeKeywords: string[];
  excludeKeywords: string[];
  notificationFrequency: NotificationFrequency;
  isPaused: boolean;
  onboardingStep: OnboardingStep;
  subscriptionPlan: SubscriptionPlan;
  subscriptionStatus: SubscriptionStatus;
  subscriptionExpiresAt: string | null;
  subscriptionGrantedBy: number | null;
  createdAt: string;
  updatedAt: string;
}

export interface ThreadsPost {
  externalId: string;
  permalink: string | null;
  authorHandle: string | null;
  postText: string;
  publishedAt: string;
  isDemo: boolean;
  source: 'demo' | 'official' | 'manual';
}

export interface ClassifiedPost {
  post: ThreadsPost;
  intent: PostIntent;
  intentConfidence: number;
  intentReason: string;
  language: PostLanguage;
  location: string | null;
  budget: string | null;
  timeline: string | null;
}

export interface OpportunityRecord {
  id: number;
  userTelegramId: number;
  postId: number;
  externalId: string;
  permalink: string | null;
  authorHandle: string | null;
  postText: string;
  publishedAt: string;
  intent: PostIntent;
  language: PostLanguage;
  location: string | null;
  budget: string | null;
  timeline: string | null;
  matchScore: number;
  matchReason: string;
  replyDraft: string;
  status: OpportunityStatus;
  isDemo: boolean;
  source: 'demo' | 'official' | 'manual';
  createdAt: string;
  updatedAt: string;
}

export interface SubscriptionPlanDefinition {
  code: SubscriptionPlan;
  title: string;
  description: string;
  maxKeywords: number;
  instantNotifications: boolean;
}

export const SUBSCRIPTION_PLANS: Record<SubscriptionPlan, SubscriptionPlanDefinition> = {
  free: {
    code: 'free',
    title: 'Бесплатный (Free)',
    description: 'Базовый профиль поиска, демо-лента и ручной анализ постов.',
    maxKeywords: 10,
    instantNotifications: false,
  },
  early_access: {
    code: 'early_access',
    title: 'Ранний доступ (Early Access)',
    description: 'Расширенные фильтры и приоритетный доступ к официальному источнику Threads.',
    maxKeywords: 30,
    instantNotifications: true,
  },
  pro: {
    code: 'pro',
    title: 'Pro (скоро)',
    description: 'Полный доступ после подключения платёжного провайдера.',
    maxKeywords: 50,
    instantNotifications: true,
  },
};
