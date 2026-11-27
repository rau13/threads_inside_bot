import fs from 'node:fs';
import path from 'node:path';
import { DatabaseSync } from 'node:sqlite';

import type {
  NotificationFrequency,
  OnboardingStep,
  OpportunityRecord,
  OpportunityStatus,
  PostIntent,
  PostLanguage,
  SearchMode,
  SubscriptionPlan,
  SubscriptionStatus,
  UserProfile,
} from '../types/domain.js';
import type { BotRepository, UpsertOpportunityInput } from './repository.js';

interface UserRow {
  telegram_id: number;
  username: string | null;
  first_name: string | null;
  offer: string;
  skills_json: string;
  mode: string;
  locations_json: string;
  remote_allowed: number;
  languages_json: string;
  project_types_json: string;
  include_keywords_json: string;
  exclude_keywords_json: string;
  notification_frequency: string;
  is_paused: number;
  onboarding_step: string;
  subscription_plan: string;
  subscription_status: string;
  subscription_expires_at: string | null;
  subscription_granted_by: number | null;
  created_at: string;
  updated_at: string;
}

interface OpportunityJoinRow {
  id: number;
  user_telegram_id: number;
  post_id: number;
  external_id: string;
  permalink: string | null;
  author_handle: string | null;
  post_text: string;
  published_at: string;
  intent: string;
  language: string;
  location: string | null;
  budget: string | null;
  timeline: string | null;
  match_score: number;
  match_reason: string;
  reply_draft: string;
  status: string;
  is_demo: number;
  source: string;
  created_at: string;
  updated_at: string;
}

export class SqliteRepository implements BotRepository {
  private readonly db: DatabaseSync;

  constructor(dbPath: string) {
    if (dbPath !== ':memory:') {
      const dir = path.dirname(dbPath);
      fs.mkdirSync(dir, { recursive: true });
    }
    this.db = new DatabaseSync(dbPath);
    this.db.exec('PRAGMA journal_mode = WAL;');
    this.db.exec('PRAGMA foreign_keys = ON;');
    this.initSchema();
  }

  private initSchema(): void {
    this.db.exec(`
      CREATE TABLE IF NOT EXISTS users (
        telegram_id INTEGER PRIMARY KEY,
        username TEXT,
        first_name TEXT,
        offer TEXT NOT NULL DEFAULT '',
        skills_json TEXT NOT NULL DEFAULT '[]',
        mode TEXT NOT NULL DEFAULT 'both',
        locations_json TEXT NOT NULL DEFAULT '[]',
        remote_allowed INTEGER NOT NULL DEFAULT 1,
        languages_json TEXT NOT NULL DEFAULT '["ru","kk","en"]',
        project_types_json TEXT NOT NULL DEFAULT '[]',
        include_keywords_json TEXT NOT NULL DEFAULT '[]',
        exclude_keywords_json TEXT NOT NULL DEFAULT '[]',
        notification_frequency TEXT NOT NULL DEFAULT 'instant',
        is_paused INTEGER NOT NULL DEFAULT 0,
        onboarding_step TEXT NOT NULL DEFAULT 'idle',
        subscription_plan TEXT NOT NULL DEFAULT 'free',
        subscription_status TEXT NOT NULL DEFAULT 'inactive',
        subscription_expires_at TEXT,
        subscription_granted_by INTEGER,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );

      CREATE TABLE IF NOT EXISTS posts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        external_id TEXT NOT NULL UNIQUE,
        permalink TEXT UNIQUE,
        author_handle TEXT,
        post_text TEXT NOT NULL,
        published_at TEXT NOT NULL,
        intent TEXT NOT NULL,
        language TEXT NOT NULL,
        location TEXT,
        budget TEXT,
        timeline TEXT,
        is_demo INTEGER NOT NULL DEFAULT 1,
        source TEXT NOT NULL DEFAULT 'demo',
        created_at TEXT NOT NULL
      );

      CREATE TABLE IF NOT EXISTS user_opportunities (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_telegram_id INTEGER NOT NULL,
        post_id INTEGER NOT NULL,
        match_score INTEGER NOT NULL,
        match_reason TEXT NOT NULL,
        reply_draft TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'new',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        UNIQUE(user_telegram_id, post_id),
        FOREIGN KEY (user_telegram_id) REFERENCES users(telegram_id) ON DELETE CASCADE,
        FOREIGN KEY (post_id) REFERENCES posts(id) ON DELETE CASCADE
      );

      CREATE INDEX IF NOT EXISTS idx_user_opportunities_user_status
        ON user_opportunities(user_telegram_id, status);
    `);
  }

  getOrCreateUser(params: {
    telegramId: number;
    username: string | null;
    firstName: string | null;
  }): UserProfile {
    const existing = this.getUser(params.telegramId);
    if (existing) {
      if (
        existing.username !== params.username ||
        existing.firstName !== params.firstName
      ) {
        return this.updateUser(params.telegramId, {
          username: params.username,
          firstName: params.firstName,
        });
      }
      return existing;
    }

    const now = new Date().toISOString();
    this.db
      .prepare(
        `
        INSERT INTO users (
          telegram_id, username, first_name, created_at, updated_at
        ) VALUES (?, ?, ?, ?, ?)
      `,
      )
      .run(params.telegramId, params.username, params.firstName, now, now);

    return this.getUser(params.telegramId)!;
  }

  getUser(telegramId: number): UserProfile | null {
    const row = this.db
      .prepare('SELECT * FROM users WHERE telegram_id = ?')
      .get(telegramId) as UserRow | undefined;
    return row ? this.mapUserRow(row) : null;
  }

  listActiveUsers(): UserProfile[] {
    const rows = this.db
      .prepare('SELECT * FROM users WHERE is_paused = 0 AND offer != \'\'')
      .all() as unknown as UserRow[];
    return rows.map((row) => this.mapUserRow(row));
  }

  updateUser(
    telegramId: number,
    patch: Partial<Omit<UserProfile, 'telegramId' | 'createdAt' | 'updatedAt'>>,
  ): UserProfile {
    const current = this.getUser(telegramId);
    if (!current) {
      throw new Error(`Пользователь ${telegramId} не найден`);
    }

    const merged: UserProfile = {
      ...current,
      ...patch,
      updatedAt: new Date().toISOString(),
    };

    this.db
      .prepare(
        `
        UPDATE users SET
          username = ?,
          first_name = ?,
          offer = ?,
          skills_json = ?,
          mode = ?,
          locations_json = ?,
          remote_allowed = ?,
          languages_json = ?,
          project_types_json = ?,
          include_keywords_json = ?,
          exclude_keywords_json = ?,
          notification_frequency = ?,
          is_paused = ?,
          onboarding_step = ?,
          subscription_plan = ?,
          subscription_status = ?,
          subscription_expires_at = ?,
          subscription_granted_by = ?,
          updated_at = ?
        WHERE telegram_id = ?
      `,
      )
      .run(
        merged.username,
        merged.firstName,
        merged.offer,
        JSON.stringify(merged.skills),
        merged.mode,
        JSON.stringify(merged.locations),
        merged.remoteAllowed ? 1 : 0,
        JSON.stringify(merged.languages),
        JSON.stringify(merged.projectTypes),
        JSON.stringify(merged.includeKeywords),
        JSON.stringify(merged.excludeKeywords),
        merged.notificationFrequency,
        merged.isPaused ? 1 : 0,
        merged.onboardingStep,
        merged.subscriptionPlan,
        merged.subscriptionStatus,
        merged.subscriptionExpiresAt,
        merged.subscriptionGrantedBy,
        merged.updatedAt,
        telegramId,
      );

    return this.getUser(telegramId)!;
  }

  setSubscription(params: {
    telegramId: number;
    plan: SubscriptionPlan;
    status: SubscriptionStatus;
    expiresAt: string | null;
    grantedBy: number | null;
  }): UserProfile | null {
    const user = this.getUser(params.telegramId);
    if (!user) return null;
    return this.updateUser(params.telegramId, {
      subscriptionPlan: params.plan,
      subscriptionStatus: params.status,
      subscriptionExpiresAt: params.expiresAt,
      subscriptionGrantedBy: params.grantedBy,
    });
  }

  upsertOpportunity(input: UpsertOpportunityInput): OpportunityRecord {
    const now = new Date().toISOString();
    const { post, intent, language, location, budget, timeline } =
      input.classifiedPost;

    // Дедупликация по external_id или permalink
    let existingPost = this.db
      .prepare('SELECT id FROM posts WHERE external_id = ?')
      .get(post.externalId) as { id: number } | undefined;

    if (!existingPost && post.permalink) {
      existingPost = this.db
        .prepare('SELECT id FROM posts WHERE permalink = ?')
        .get(post.permalink) as { id: number } | undefined;
    }

    let postId: number;
    if (existingPost) {
      postId = existingPost.id;
      this.db
        .prepare(
          `
          UPDATE posts SET
            post_text = ?,
            intent = ?,
            language = ?,
            location = ?,
            budget = ?,
            timeline = ?
          WHERE id = ?
        `,
        )
        .run(
          post.postText,
          intent,
          language,
          location,
          budget,
          timeline,
          postId,
        );
    } else {
      const insertResult = this.db
        .prepare(
          `
          INSERT INTO posts (
            external_id, permalink, author_handle, post_text, published_at,
            intent, language, location, budget, timeline, is_demo, source, created_at
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        `,
        )
        .run(
          post.externalId,
          post.permalink,
          post.authorHandle,
          post.postText,
          post.publishedAt,
          intent,
          language,
          location,
          budget,
          timeline,
          post.isDemo ? 1 : 0,
          post.source,
          now,
        );
      postId = Number(insertResult.lastInsertRowid);
    }

    const existingOpp = this.db
      .prepare(
        'SELECT id FROM user_opportunities WHERE user_telegram_id = ? AND post_id = ?',
      )
      .get(input.userTelegramId, postId) as { id: number } | undefined;

    let oppId: number;
    if (existingOpp) {
      oppId = existingOpp.id;
      this.db
        .prepare(
          `
          UPDATE user_opportunities SET
            match_score = ?,
            match_reason = ?,
            reply_draft = ?,
            updated_at = ?
          WHERE id = ?
        `,
        )
        .run(
          input.matchScore,
          input.matchReason,
          input.replyDraft,
          now,
          oppId,
        );
    } else {
      const res = this.db
        .prepare(
          `
          INSERT INTO user_opportunities (
            user_telegram_id, post_id, match_score, match_reason, reply_draft,
            status, created_at, updated_at
          ) VALUES (?, ?, ?, ?, ?, 'new', ?, ?)
        `,
        )
        .run(
          input.userTelegramId,
          postId,
          input.matchScore,
          input.matchReason,
          input.replyDraft,
          now,
          now,
        );
      oppId = Number(res.lastInsertRowid);
    }

    return this.getOpportunityById(oppId, input.userTelegramId)!;
  }

  getOpportunityById(
    opportunityId: number,
    userTelegramId: number,
  ): OpportunityRecord | null {
    const row = this.db
      .prepare(
        `
        SELECT
          uo.id, uo.user_telegram_id, uo.post_id,
          p.external_id, p.permalink, p.author_handle, p.post_text, p.published_at,
          p.intent, p.language, p.location, p.budget, p.timeline,
          uo.match_score, uo.match_reason, uo.reply_draft, uo.status,
          p.is_demo, p.source, uo.created_at, uo.updated_at
        FROM user_opportunities uo
        JOIN posts p ON p.id = uo.post_id
        WHERE uo.id = ? AND uo.user_telegram_id = ?
      `,
      )
      .get(opportunityId, userTelegramId) as OpportunityJoinRow | undefined;

    return row ? this.mapOpportunityRow(row) : null;
  }

  listUserOpportunities(params: {
    userTelegramId: number;
    status?: OpportunityStatus;
    limit?: number;
  }): OpportunityRecord[] {
    const limit = params.limit ?? 20;
    const rows = params.status
      ? (this.db
          .prepare(
            `
            SELECT
              uo.id, uo.user_telegram_id, uo.post_id,
              p.external_id, p.permalink, p.author_handle, p.post_text, p.published_at,
              p.intent, p.language, p.location, p.budget, p.timeline,
              uo.match_score, uo.match_reason, uo.reply_draft, uo.status,
              p.is_demo, p.source, uo.created_at, uo.updated_at
            FROM user_opportunities uo
            JOIN posts p ON p.id = uo.post_id
            WHERE uo.user_telegram_id = ? AND uo.status = ?
            ORDER BY uo.updated_at DESC
            LIMIT ?
          `,
          )
          .all(params.userTelegramId, params.status, limit) as unknown as OpportunityJoinRow[])
      : (this.db
          .prepare(
            `
            SELECT
              uo.id, uo.user_telegram_id, uo.post_id,
              p.external_id, p.permalink, p.author_handle, p.post_text, p.published_at,
              p.intent, p.language, p.location, p.budget, p.timeline,
              uo.match_score, uo.match_reason, uo.reply_draft, uo.status,
              p.is_demo, p.source, uo.created_at, uo.updated_at
            FROM user_opportunities uo
            JOIN posts p ON p.id = uo.post_id
            WHERE uo.user_telegram_id = ?
            ORDER BY uo.match_score DESC, uo.updated_at DESC
            LIMIT ?
          `,
          )
          .all(params.userTelegramId, limit) as unknown as OpportunityJoinRow[]);

    return rows.map((row) => this.mapOpportunityRow(row));
  }

  updateOpportunityStatus(
    opportunityId: number,
    userTelegramId: number,
    status: OpportunityStatus,
  ): OpportunityRecord | null {
    const existing = this.getOpportunityById(opportunityId, userTelegramId);
    if (!existing) return null;

    this.db
      .prepare(
        `
        UPDATE user_opportunities
        SET status = ?, updated_at = ?
        WHERE id = ? AND user_telegram_id = ?
      `,
      )
      .run(status, new Date().toISOString(), opportunityId, userTelegramId);

    return this.getOpportunityById(opportunityId, userTelegramId);
  }

  close(): void {
    this.db.close();
  }

  private mapUserRow(row: UserRow): UserProfile {
    return {
      telegramId: row.telegram_id,
      username: row.username,
      firstName: row.first_name,
      offer: row.offer,
      skills: this.parseJsonArray<string>(row.skills_json, []),
      mode: (row.mode as SearchMode) || 'both',
      locations: this.parseJsonArray<string>(row.locations_json, []),
      remoteAllowed: row.remote_allowed === 1,
      languages: this.parseJsonArray<PostLanguage>(row.languages_json, [
        'ru',
        'kk',
        'en',
      ]),
      projectTypes: this.parseJsonArray<string>(row.project_types_json, []),
      includeKeywords: this.parseJsonArray<string>(row.include_keywords_json, []),
      excludeKeywords: this.parseJsonArray<string>(row.exclude_keywords_json, []),
      notificationFrequency:
        (row.notification_frequency as NotificationFrequency) || 'instant',
      isPaused: row.is_paused === 1,
      onboardingStep: (row.onboarding_step as OnboardingStep) || 'idle',
      subscriptionPlan: (row.subscription_plan as SubscriptionPlan) || 'free',
      subscriptionStatus:
        (row.subscription_status as SubscriptionStatus) || 'inactive',
      subscriptionExpiresAt: row.subscription_expires_at,
      subscriptionGrantedBy: row.subscription_granted_by,
      createdAt: row.created_at,
      updatedAt: row.updated_at,
    };
  }

  private mapOpportunityRow(row: OpportunityJoinRow): OpportunityRecord {
    return {
      id: row.id,
      userTelegramId: row.user_telegram_id,
      postId: row.post_id,
      externalId: row.external_id,
      permalink: row.permalink,
      authorHandle: row.author_handle,
      postText: row.post_text,
      publishedAt: row.published_at,
      intent: row.intent as PostIntent,
      language: row.language as PostLanguage,
      location: row.location,
      budget: row.budget,
      timeline: row.timeline,
      matchScore: row.match_score,
      matchReason: row.match_reason,
      replyDraft: row.reply_draft,
      status: row.status as OpportunityStatus,
      isDemo: row.is_demo === 1,
      source: row.source as 'demo' | 'official' | 'manual',
      createdAt: row.created_at,
      updatedAt: row.updated_at,
    };
  }

  private parseJsonArray<T>(raw: string, fallback: T[]): T[] {
    try {
      const parsed = JSON.parse(raw);
      return Array.isArray(parsed) ? (parsed as T[]) : fallback;
    } catch {
      return fallback;
    }
  }
}
