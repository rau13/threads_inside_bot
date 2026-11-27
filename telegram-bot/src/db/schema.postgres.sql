-- Схема PostgreSQL для переноса ThreadRadar Telegram Bot на сервер.
-- Совместима по структуре с локальной SQLite-схемой в SqliteRepository.

CREATE TABLE IF NOT EXISTS users (
  telegram_id BIGINT PRIMARY KEY,
  username TEXT,
  first_name TEXT,
  offer TEXT NOT NULL DEFAULT '',
  skills_json JSONB NOT NULL DEFAULT '[]'::jsonb,
  mode TEXT NOT NULL DEFAULT 'both' CHECK (mode IN ('clients', 'orders', 'both')),
  locations_json JSONB NOT NULL DEFAULT '[]'::jsonb,
  remote_allowed BOOLEAN NOT NULL DEFAULT TRUE,
  languages_json JSONB NOT NULL DEFAULT '["ru","kk","en"]'::jsonb,
  project_types_json JSONB NOT NULL DEFAULT '[]'::jsonb,
  include_keywords_json JSONB NOT NULL DEFAULT '[]'::jsonb,
  exclude_keywords_json JSONB NOT NULL DEFAULT '[]'::jsonb,
  notification_frequency TEXT NOT NULL DEFAULT 'instant'
    CHECK (notification_frequency IN ('instant', 'hourly', 'daily')),
  is_paused BOOLEAN NOT NULL DEFAULT FALSE,
  onboarding_step TEXT NOT NULL DEFAULT 'idle',
  subscription_plan TEXT NOT NULL DEFAULT 'free'
    CHECK (subscription_plan IN ('free', 'early_access', 'pro')),
  subscription_status TEXT NOT NULL DEFAULT 'inactive'
    CHECK (subscription_status IN ('inactive', 'active', 'expired')),
  subscription_expires_at TIMESTAMPTZ,
  subscription_granted_by BIGINT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS posts (
  id BIGSERIAL PRIMARY KEY,
  external_id TEXT NOT NULL UNIQUE,
  permalink TEXT UNIQUE,
  author_handle TEXT,
  post_text TEXT NOT NULL,
  published_at TIMESTAMPTZ NOT NULL,
  intent TEXT NOT NULL,
  language TEXT NOT NULL,
  location TEXT,
  budget TEXT,
  timeline TEXT,
  is_demo BOOLEAN NOT NULL DEFAULT TRUE,
  source TEXT NOT NULL DEFAULT 'demo',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS user_opportunities (
  id BIGSERIAL PRIMARY KEY,
  user_telegram_id BIGINT NOT NULL REFERENCES users(telegram_id) ON DELETE CASCADE,
  post_id BIGINT NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
  match_score INTEGER NOT NULL CHECK (match_score BETWEEN 0 AND 100),
  match_reason TEXT NOT NULL,
  reply_draft TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'new'
    CHECK (status IN ('new', 'saved', 'replied', 'dismissed')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(user_telegram_id, post_id)
);

CREATE INDEX IF NOT EXISTS idx_user_opportunities_user_status
  ON user_opportunities(user_telegram_id, status);
