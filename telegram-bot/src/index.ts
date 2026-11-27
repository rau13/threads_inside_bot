import { createBot } from './bot/createBot.js';
import { formatOpportunityCard } from './bot/formatters.js';
import { buildOpportunityKeyboard } from './bot/keyboards.js';
import { loadConfig } from './config.js';
import { SqliteRepository } from './db/sqliteRepository.js';
import { OpportunityService } from './processing/opportunityService.js';
import { DemoThreadsPostsProvider } from './providers/demoThreadsPostsProvider.js';
import { OfficialThreadsPostsProvider } from './providers/officialThreadsPostsProvider.js';
import type { ThreadsPostsProvider } from './providers/threadsPostsProvider.js';

async function main(): Promise<void> {
  const config = loadConfig();

  if (config.dbDriver === 'postgres') {
    throw new Error(
      'DB_DRIVER=postgres подготовлен схемой src/db/schema.postgres.sql. Для локального MVP используйте DB_DRIVER=sqlite или подключите PostgresRepository (pg) на сервере.',
    );
  }

  const repo = new SqliteRepository(config.sqliteDbPath);

  let provider: ThreadsPostsProvider;
  if (config.threadsDataMode === 'official' && config.threadsApiAccessToken) {
    provider = new OfficialThreadsPostsProvider(
      config.threadsApiAccessToken,
      config.threadsApiBaseUrl,
    );
  } else {
    if (config.threadsDataMode === 'official' && !config.threadsApiAccessToken) {
      console.warn(
        '[ThreadRadar] THREADS_DATA_MODE=official, но THREADS_API_ACCESS_TOKEN не задан. Переключаюсь в безопасный демо-режим.',
      );
    }
    provider = new DemoThreadsPostsProvider();
  }

  const opportunityService = new OpportunityService(provider, repo);
  const bot = createBot({ config, repo, opportunityService });

  await bot.api.setMyCommands([
    { command: 'start', description: 'Начало работы и настройка профиля' },
    { command: 'profile', description: 'Навыки, услуги, ключевые слова' },
    { command: 'mode', description: 'Выбор режима: клиенты / заказы / оба' },
    { command: 'saved', description: 'Сохранённые возможности' },
    { command: 'settings', description: 'Языки, города, уведомления и пауза' },
    { command: 'demo', description: 'Показать возможности из ленты' },
    { command: 'help', description: 'Помощь и ручной анализ постов' },
  ]);

  let pollTimer: NodeJS.Timeout | null = null;
  if (config.pollIntervalMinutes > 0) {
    const intervalMs = config.pollIntervalMinutes * 60_000;
    pollTimer = setInterval(async () => {
      const users = repo.listActiveUsers();
      for (const user of users) {
        try {
          const scan = await opportunityService.scanForUser(user, 3);
          const fresh = scan.matched.filter((item) => item.status === 'new');
          for (const opp of fresh) {
            await bot.api.sendMessage(
              user.telegramId,
              formatOpportunityCard(opp),
              {
                parse_mode: 'HTML',
                reply_markup: buildOpportunityKeyboard(opp, false),
                link_preview_options: { is_disabled: true },
              },
            );
          }
        } catch (error) {
          console.error(
            `[ThreadRadar Poller] Ошибка для пользователя ${user.telegramId}:`,
            error,
          );
        }
      }
    }, intervalMs);
  }

  const shutdown = (signal: string) => {
    console.log(`[ThreadRadar] Получен ${signal}, завершаю работу…`);
    if (pollTimer) clearInterval(pollTimer);
    bot.stop();
    repo.close();
    process.exit(0);
  };

  process.once('SIGINT', () => shutdown('SIGINT'));
  process.once('SIGTERM', () => shutdown('SIGTERM'));

  console.log(
    `[ThreadRadar] Запуск бота (${config.nodeEnv}) | Источник: ${provider.sourceLabel} | БД: ${config.sqliteDbPath}`,
  );
  await bot.start();
}

main().catch((err) => {
  console.error('[ThreadRadar Fatal]', err);
  process.exit(1);
});
