import 'dotenv/config';

export interface AppConfig {
  telegramBotToken: string;
  threadsDataMode: 'demo' | 'official';
  threadsAppId: string | null;
  threadsAppSecret: string | null;
  threadsRedirectUri: string | null;
  threadsApiAccessToken: string | null;
  threadsApiBaseUrl: string;
  dbDriver: 'sqlite' | 'postgres';
  sqliteDbPath: string;
  databaseUrl: string | null;
  adminTelegramIds: Set<number>;
  pollIntervalMinutes: number;
  nodeEnv: string;
}

export function loadConfig(options?: { requireTelegramToken?: boolean }): AppConfig {
  const requireTelegramToken = options?.requireTelegramToken ?? true;
  const telegramBotToken = (process.env.TELEGRAM_BOT_TOKEN ?? '').trim();
  if (requireTelegramToken && !telegramBotToken) {
    throw new Error(
      'Не задана переменная окружения TELEGRAM_BOT_TOKEN. Скопируйте .env.example в .env и добавьте токен от @BotFather.',
    );
  }

  const rawMode = (process.env.THREADS_DATA_MODE ?? 'demo').trim().toLowerCase();
  const threadsDataMode: 'demo' | 'official' =
    rawMode === 'official' ? 'official' : 'demo';

  const threadsAppId = (process.env.THREADS_APP_ID ?? '').trim() || null;
  const threadsAppSecret = (process.env.THREADS_APP_SECRET ?? '').trim() || null;
  const threadsRedirectUri =
    (process.env.THREADS_REDIRECT_URI ?? '').trim() || null;
  const threadsApiAccessToken =
    (process.env.THREADS_API_ACCESS_TOKEN ?? '').trim() || null;

  const rawDbDriver = (process.env.DB_DRIVER ?? 'sqlite').trim().toLowerCase();
  const dbDriver: 'sqlite' | 'postgres' =
    rawDbDriver === 'postgres' ? 'postgres' : 'sqlite';

  const adminIdsRaw = (process.env.ADMIN_TELEGRAM_IDS ?? '').trim();
  const adminTelegramIds = new Set<number>(
    adminIdsRaw
      .split(',')
      .map((item) => Number(item.trim()))
      .filter((num) => Number.isInteger(num) && num > 0),
  );

  const pollIntervalMinutes = Math.max(
    0,
    Number.parseInt(process.env.POLL_INTERVAL_MINUTES ?? '0', 10) || 0,
  );

  return {
    telegramBotToken,
    threadsDataMode,
    threadsAppId,
    threadsAppSecret,
    threadsRedirectUri,
    threadsApiAccessToken,
    threadsApiBaseUrl:
      (process.env.THREADS_API_BASE_URL ?? 'https://graph.threads.net/v1.0').trim(),
    dbDriver,
    sqliteDbPath: (process.env.SQLITE_DB_PATH ?? './data/threadradar.sqlite').trim(),
    databaseUrl: (process.env.DATABASE_URL ?? '').trim() || null,
    adminTelegramIds,
    pollIntervalMinutes,
    nodeEnv: (process.env.NODE_ENV ?? 'development').trim(),
  };
}
