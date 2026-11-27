import { loadConfig } from '../config.js';
import {
  OfficialThreadsPostsProvider,
  buildThreadsAuthorizeUrl,
  exchangeCodeForLongLivedToken,
  refreshThreadsLongLivedToken,
} from '../providers/officialThreadsPostsProvider.js';

async function main(): Promise<void> {
  const command = process.argv[2] ?? 'check';
  const config = loadConfig({ requireTelegramToken: false });

  if (command === 'auth-url') {
    if (!config.threadsAppId || !config.threadsRedirectUri) {
      throw new Error(
        'Заполните THREADS_APP_ID и THREADS_REDIRECT_URI в файле .env',
      );
    }
    const url = buildThreadsAuthorizeUrl({
      appId: config.threadsAppId,
      redirectUri: config.threadsRedirectUri,
    });
    console.log('\nОткройте эту ссылку в браузере и подтвердите доступ:\n');
    console.log(url);
    console.log(
      '\nПосле редиректа скопируйте параметр ?code=... из адресной строки и выполните:\n  npm run threads:exchange -- <CODE>\n',
    );
    return;
  }

  if (command === 'exchange') {
    const code = process.argv[3]?.trim();
    if (!code) {
      throw new Error('Укажите authorization code: npm run threads:exchange -- <CODE>');
    }
    if (!config.threadsAppId || !config.threadsAppSecret || !config.threadsRedirectUri) {
      throw new Error(
        'Заполните THREADS_APP_ID, THREADS_APP_SECRET и THREADS_REDIRECT_URI в файле .env',
      );
    }

    const result = await exchangeCodeForLongLivedToken({
      appId: config.threadsAppId,
      appSecret: config.threadsAppSecret,
      redirectUri: config.threadsRedirectUri,
      code,
    });

    const days = Math.round(result.expiresInSeconds / 86_400);
    console.log(`\n✅ Long-lived токен получен (срок действия ~${days} дней).\n`);
    console.log('Добавьте в telegram-bot/.env:');
    console.log('THREADS_DATA_MODE=official');
    console.log(`THREADS_API_ACCESS_TOKEN=${result.accessToken}\n`);
    return;
  }

  if (command === 'refresh') {
    if (!config.threadsApiAccessToken) {
      throw new Error('Заполните THREADS_API_ACCESS_TOKEN в файле .env');
    }
    const result = await refreshThreadsLongLivedToken({
      accessToken: config.threadsApiAccessToken,
    });
    const days = Math.round(result.expiresInSeconds / 86_400);
    console.log(`\n✅ Токен обновлён (срок действия ~${days} дней).\n`);
    console.log(`THREADS_API_ACCESS_TOKEN=${result.accessToken}\n`);
    return;
  }

  if (command === 'check') {
    if (!config.threadsApiAccessToken) {
      throw new Error(
        'THREADS_API_ACCESS_TOKEN не задан в .env. Сначала получите токен через npm run threads:auth-url и npm run threads:exchange.',
      );
    }
    const provider = new OfficialThreadsPostsProvider(
      config.threadsApiAccessToken,
      config.threadsApiBaseUrl,
    );
    const status = await provider.verifyConnection();
    console.log('\nСтатус подключения к официальному Threads API:');
    console.log(`• Токен валиден: ${status.ok ? 'Да' : 'Нет'}`);
    console.log(`• Аккаунт: ${status.username ? `@${status.username}` : 'Не определено'} (ID: ${status.userId ?? '—'})`);
    console.log(`• keyword_search доступен: ${status.keywordSearchWorks ? 'Да' : 'Нет'}`);
    if (status.keywordSearchWorks) {
      console.log(`• Тестовый поиск по "flutter": найдено постов — ${status.sampleResultsCount}`);
    }
    if (status.errorMessage) {
      console.log(`• Ошибка: ${status.errorMessage}`);
    }
    console.log('');
    return;
  }

  throw new Error(`Неизвестная команда: ${command}`);
}

main().catch((err) => {
  console.error('[Threads Auth Error]', err instanceof Error ? err.message : err);
  process.exit(1);
});
