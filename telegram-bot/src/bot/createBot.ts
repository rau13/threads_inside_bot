import { Bot, type Context } from 'grammy';

import type { AppConfig } from '../config.js';
import type { BotRepository } from '../db/repository.js';
import type { OpportunityService } from '../processing/opportunityService.js';
import { OfficialThreadsPostsProvider } from '../providers/officialThreadsPostsProvider.js';
import type {
  NotificationFrequency,
  PostLanguage,
  SearchMode,
  UserProfile,
} from '../types/domain.js';
import {
  escapeHtml,
  formatIntent,
  formatOpportunityCard,
  formatProfileSummary,
  formatSearchMode,
  formatSettingsSummary,
  formatSubscriptionSummary,
} from './formatters.js';
import {
  BTN_FIND_DEMO,
  BTN_PAUSE,
  BTN_PROFILE,
  BTN_RESUME,
  BTN_SAVED,
  buildMainKeyboard,
  buildModeKeyboard,
  buildOnboardingSkipKeyboard,
  buildOpportunityKeyboard,
  buildProfileActionsKeyboard,
  buildSettingsKeyboard,
} from './keyboards.js';

function splitCsv(raw: string): string[] {
  return raw
    .split(/[,;\n]+/)
    .map((item) => item.trim())
    .filter((item) => item.length > 0);
}

function ensureUser(ctx: Context, repo: BotRepository): UserProfile {
  const from = ctx.from;
  if (!from) {
    throw new Error('Не удалось определить пользователя Telegram');
  }
  return repo.getOrCreateUser({
    telegramId: from.id,
    username: from.username ?? null,
    firstName: from.first_name ?? null,
  });
}

export function createBot(params: {
  config: AppConfig;
  repo: BotRepository;
  opportunityService: OpportunityService;
}): Bot {
  const { config, repo, opportunityService } = params;
  const bot = new Bot(config.telegramBotToken);

  async function sendFeedOpportunities(ctx: Context, user: UserProfile): Promise<void> {
    if (user.isPaused) {
      await ctx.reply(
        '⏸ Поиск сейчас на паузе. Нажмите «▶️ Возобновить поиск», чтобы снова получать карточки.',
        { reply_markup: buildMainKeyboard(true) },
      );
      return;
    }

    if (!user.offer.trim()) {
      await ctx.reply(
        'Сначала укажите вашу услугу или навыки через /profile, чтобы я мог оценивать совпадения.',
        { reply_markup: buildMainKeyboard(user.isPaused) },
      );
      return;
    }

    const result = await opportunityService.scanForUser(user, 5);
    const demoNotice = opportunityService.isDemoMode
      ? '🧪 <b>Демо-режим активен:</b> официальный доступ Threads API (<code>threads_keyword_search</code>) ещё не подключён, поэтому показаны тестовые примеры.\n\n'
      : '';

    if (result.matched.length === 0) {
      await ctx.reply(
        `${demoNotice}Подходящих постов не найдено (проверено: ${result.totalScanned}, отфильтровано: ${result.filteredOutCount}).\n\nВы можете расширить навыки/ключевые слова в /profile или отправить мне текст любого поста из Threads для ручного анализа.`,
        {
          parse_mode: 'HTML',
          reply_markup: buildMainKeyboard(user.isPaused),
        },
      );
      return;
    }

    await ctx.reply(
      `${demoNotice}Найдено подходящих возможностей: <b>${result.matched.length}</b> (отфильтровано нерелевантных/рекламы/резюме: ${result.filteredOutCount}).`,
      {
        parse_mode: 'HTML',
        reply_markup: buildMainKeyboard(user.isPaused),
      },
    );

    for (const opp of result.matched) {
      await ctx.reply(formatOpportunityCard(opp), {
        parse_mode: 'HTML',
        reply_markup: buildOpportunityKeyboard(opp, false),
        link_preview_options: { is_disabled: true },
      });
    }
  }

  // ==================== Команды меню ====================

  bot.command('start', async (ctx) => {
    const user = ensureUser(ctx, repo);
    const updated = repo.updateUser(user.telegramId, {
      onboardingStep: user.offer ? 'idle' : 'awaiting_offer',
    });

    const intro = [
      '👋 <b>Добро пожаловать в ThreadRadar!</b>',
      '',
      'Я помогаю специалистам находить в публичных постах Threads потенциальных <b>клиентов</b> (менторство, консультации, услуги) и <b>заказы</b> (проекты, подряд, разработка).',
      '',
      '• Понимаю русский, казахский и английский (включая разговорные формулировки).',
      '• Подготавливаю персональный черновик ответа, но <b>вы всегда отвечаете сами</b>.',
      opportunityService.isDemoMode
        ? '• 🧪 Сейчас включён <b>демо-режим</b> (тестовые примеры) + работает <b>ручной анализ</b> любого поста, который вы пришлёте в чат.'
        : '• Подключён официальный источник Threads API.',
    ].join('\n');

    await ctx.reply(intro, {
      parse_mode: 'HTML',
      reply_markup: buildMainKeyboard(updated.isPaused),
    });

    if (!updated.offer) {
      await ctx.reply(
        'Шаг 1 из 3 (обязательный): напишите, <b>что вы предлагаете или умеете</b>.\n\n<i>Например: Менторство и разработка мобильных приложений на Flutter, Dart, iOS, Android</i>',
        { parse_mode: 'HTML' },
      );
    } else {
      await ctx.reply(formatProfileSummary(updated), {
        parse_mode: 'HTML',
        reply_markup: buildProfileActionsKeyboard(),
      });
    }
  });

  bot.command('profile', async (ctx) => {
    const user = ensureUser(ctx, repo);
    repo.updateUser(user.telegramId, { onboardingStep: 'idle' });
    await ctx.reply(formatProfileSummary(user), {
      parse_mode: 'HTML',
      reply_markup: buildProfileActionsKeyboard(),
    });
  });

  bot.command('mode', async (ctx) => {
    const user = ensureUser(ctx, repo);
    await ctx.reply(
      `🎯 <b>Режим поиска</b>\nТекущий: <b>${escapeHtml(formatSearchMode(user.mode))}</b>\n\nВыберите, какие посты показывать:`,
      {
        parse_mode: 'HTML',
        reply_markup: buildModeKeyboard(user.mode),
      },
    );
  });

  bot.command('saved', async (ctx) => {
    const user = ensureUser(ctx, repo);
    const saved = repo.listUserOpportunities({
      userTelegramId: user.telegramId,
      status: 'saved',
      limit: 10,
    });

    if (saved.length === 0) {
      await ctx.reply(
        '🔖 У вас пока нет сохранённых возможностей. Нажмите «Сохранить» под интересной карточкой.',
        { reply_markup: buildMainKeyboard(user.isPaused) },
      );
      return;
    }

    await ctx.reply(`🔖 <b>Сохранённые возможности (${saved.length}):</b>`, {
      parse_mode: 'HTML',
    });

    for (const opp of saved) {
      await ctx.reply(formatOpportunityCard(opp), {
        parse_mode: 'HTML',
        reply_markup: buildOpportunityKeyboard(opp, false),
        link_preview_options: { is_disabled: true },
      });
    }
  });

  bot.command('settings', async (ctx) => {
    const user = ensureUser(ctx, repo);
    await ctx.reply(formatSettingsSummary(user, opportunityService.sourceLabel), {
      parse_mode: 'HTML',
      reply_markup: buildSettingsKeyboard(user),
    });
  });

  bot.command('demo', async (ctx) => {
    const user = ensureUser(ctx, repo);
    await sendFeedOpportunities(ctx, user);
  });

  bot.command('help', async (ctx) => {
    const user = ensureUser(ctx, repo);
    const text = [
      'ℹ️ <b>Помощь по ThreadRadar</b>',
      '',
      '<b>Команды:</b>',
      '/start — запуск и быстрая настройка',
      '/profile — навыки, услуги, ключевые слова и исключения',
      '/mode — режим поиска (клиенты / заказы / оба)',
      '/saved — сохранённые карточки',
      '/settings — языки, города, частота уведомлений и пауза',
      '/demo — показать подходящие возможности из текущего источника',
      '',
      '<b>Ручной анализ постов:</b>',
      'Просто отправьте в чат текст поста из Threads (можно вместе со ссылкой) — я определю намерение автора, оценю совпадение с вашим профилем и подготовлю черновик ответа.',
      '',
      '<b>О данных и правилах:</b>',
      '• ThreadRadar не использует scraping, cookies или скрытые API.',
      '• Бот никогда не отправляет ответы, сообщения, лайки или подписки за вас.',
      `• Текущий источник: <b>${escapeHtml(opportunityService.sourceLabel)}</b>.`,
    ].join('\n');

    await ctx.reply(text, {
      parse_mode: 'HTML',
      reply_markup: buildMainKeyboard(user.isPaused),
    });
  });

  // ==================== Админ-команды для раннего доступа ====================

  function isAdmin(ctx: Context): boolean {
    const id = ctx.from?.id;
    return id !== undefined && config.adminTelegramIds.has(id);
  }

  bot.command('admin_grant', async (ctx) => {
    if (!isAdmin(ctx)) {
      await ctx.reply('Недостаточно прав для выполнения команды.');
      return;
    }

    const args = (ctx.match ?? '').trim().split(/\s+/).filter(Boolean);
    const targetId = Number(args[0]);
    const days = args[1] ? Number(args[1]) : 30;

    if (!Number.isInteger(targetId) || targetId <= 0 || !Number.isFinite(days) || days <= 0) {
      await ctx.reply('Использование: /admin_grant <telegram_id> [дней=30]');
      return;
    }

    const existing = repo.getUser(targetId);
    if (!existing) {
      await ctx.reply(
        `Пользователь ${targetId} ещё не запускал бота. Попросите его нажать /start.`,
      );
      return;
    }

    const baseDate =
      existing.subscriptionExpiresAt &&
      new Date(existing.subscriptionExpiresAt).getTime() > Date.now()
        ? new Date(existing.subscriptionExpiresAt)
        : new Date();
    const expiresAt = new Date(baseDate.getTime() + days * 86_400_000).toISOString();

    const updated = repo.setSubscription({
      telegramId: targetId,
      plan: 'early_access',
      status: 'active',
      expiresAt,
      grantedBy: ctx.from!.id,
    });

    await ctx.reply(
      `✅ Ранний доступ выдан/продлён пользователю <code>${targetId}</code>.\nТекущий статус: ${escapeHtml(formatSubscriptionSummary(updated!))}`,
      { parse_mode: 'HTML' },
    );
  });

  bot.command('admin_revoke', async (ctx) => {
    if (!isAdmin(ctx)) {
      await ctx.reply('Недостаточно прав для выполнения команды.');
      return;
    }

    const targetId = Number((ctx.match ?? '').trim());
    if (!Number.isInteger(targetId) || targetId <= 0) {
      await ctx.reply('Использование: /admin_revoke <telegram_id>');
      return;
    }

    const updated = repo.setSubscription({
      telegramId: targetId,
      plan: 'free',
      status: 'inactive',
      expiresAt: null,
      grantedBy: ctx.from!.id,
    });

    if (!updated) {
      await ctx.reply(`Пользователь ${targetId} не найден.`);
      return;
    }

    await ctx.reply(
      `🚫 Ранний доступ отключён для <code>${targetId}</code>. Тариф возвращён на Free.`,
      { parse_mode: 'HTML' },
    );
  });

  bot.command('admin_status', async (ctx) => {
    if (!isAdmin(ctx)) {
      await ctx.reply('Недостаточно прав для выполнения команды.');
      return;
    }

    const targetId = Number((ctx.match ?? '').trim());
    if (!Number.isInteger(targetId) || targetId <= 0) {
      await ctx.reply('Использование: /admin_status <telegram_id>');
      return;
    }

    const user = repo.getUser(targetId);
    if (!user) {
      await ctx.reply(`Пользователь ${targetId} не найден.`);
      return;
    }

    await ctx.reply(
      `Пользователь <code>${targetId}</code> (${escapeHtml(user.username ? `@${user.username}` : 'без username')}):\nПодписка: <b>${escapeHtml(formatSubscriptionSummary(user))}</b>`,
      { parse_mode: 'HTML' },
    );
  });

  bot.command('admin_threads_status', async (ctx) => {
    if (!isAdmin(ctx)) {
      await ctx.reply('Недостаточно прав для выполнения команды.');
      return;
    }

    if (!config.threadsApiAccessToken) {
      await ctx.reply(
        `Источник: <b>${escapeHtml(opportunityService.sourceLabel)}</b>\nTHREADS_API_ACCESS_TOKEN не задан в .env.`,
        { parse_mode: 'HTML' },
      );
      return;
    }

    const official = new OfficialThreadsPostsProvider(
      config.threadsApiAccessToken,
      config.threadsApiBaseUrl,
    );
    const status = await official.verifyConnection();
    await ctx.reply(
      [
        '🔌 <b>Статус официального Threads API</b>',
        `• Режим бота: <b>${escapeHtml(config.threadsDataMode)}</b>`,
        `• Токен валиден: <b>${status.ok ? 'Да' : 'Нет'}</b>`,
        `• Аккаунт: ${status.username ? `@${escapeHtml(status.username)}` : 'Не определено'}`,
        `• keyword_search: <b>${status.keywordSearchWorks ? `Работает (найдено: ${status.sampleResultsCount})` : 'Недоступен'}</b>`,
        ...(status.errorMessage
          ? [`• Детали: <code>${escapeHtml(status.errorMessage)}</code>`]
          : []),
      ].join('\n'),
      { parse_mode: 'HTML' },
    );
  });

  // ==================== Callback-кнопки ====================

  bot.callbackQuery(/^mode:(clients|orders|both)$/, async (ctx) => {
    const user = ensureUser(ctx, repo);
    const mode = ctx.match[1] as SearchMode;
    const wasOnboarding = user.onboardingStep === 'awaiting_mode';

    const updated = repo.updateUser(user.telegramId, {
      mode,
      onboardingStep: wasOnboarding ? 'awaiting_locations' : 'idle',
    });

    await ctx.answerCallbackQuery({
      text: `Режим: ${formatSearchMode(mode)}`,
    });

    await ctx.editMessageText(
      `🎯 Режим поиска обновлён: <b>${escapeHtml(formatSearchMode(updated.mode))}</b>`,
      { parse_mode: 'HTML' },
    );

    if (wasOnboarding) {
      await ctx.reply(
        'Шаг 3 из 3 (можно пропустить): укажите <b>города</b> через запятую (удалённый формат уже включён по умолчанию).\n\n<i>Например: Алматы, Астана</i>',
        {
          parse_mode: 'HTML',
          reply_markup: buildOnboardingSkipKeyboard('awaiting_locations'),
        },
      );
    }
  });

  bot.callbackQuery(/^skip:(.+)$/, async (ctx) => {
    const user = ensureUser(ctx, repo);
    const step = ctx.match[1];
    await ctx.answerCallbackQuery({ text: 'Шаг пропущен' });

    if (step === 'awaiting_locations') {
      const updated = repo.updateUser(user.telegramId, {
        onboardingStep: 'idle',
      });
      await ctx.reply(
        '✅ Базовая настройка завершена! Остальные фильтры (типы проектов, ключевые слова, исключения) можно настроить в /profile.\n\nПоказываю подходящие возможности:',
        { reply_markup: buildMainKeyboard(updated.isPaused) },
      );
      await sendFeedOpportunities(ctx, updated);
      return;
    }

    repo.updateUser(user.telegramId, { onboardingStep: 'idle' });
    await ctx.reply('Изменение отменено. Используйте /profile для просмотра профиля.');
  });

  bot.callbackQuery(/^edit:(.+)$/, async (ctx) => {
    const user = ensureUser(ctx, repo);
    const field = ctx.match[1];
    await ctx.answerCallbackQuery();

    if (field === 'mode') {
      await ctx.reply('Выберите режим поиска:', {
        reply_markup: buildModeKeyboard(user.mode),
      });
      return;
    }

    if (field === 'languages') {
      await ctx.reply(
        formatSettingsSummary(user, opportunityService.sourceLabel),
        {
          parse_mode: 'HTML',
          reply_markup: buildSettingsKeyboard(user),
        },
      );
      return;
    }

    const prompts: Record<string, { step: UserProfile['onboardingStep']; text: string }> = {
      offer: {
        step: 'awaiting_offer',
        text: 'Напишите вашу услугу и навыки (можно через запятую).\n<i>Например: Менторство и разработка на Flutter, Dart, iOS, Android</i>',
      },
      locations: {
        step: 'awaiting_locations',
        text: 'Укажите города через запятую (или напишите «Удалённо»).\n<i>Например: Алматы, Астана</i>',
      },
      project_types: {
        step: 'awaiting_project_types',
        text: 'Укажите желаемые типы проектов и условия через запятую.\n<i>Например: MVP, фикс-прайс, менторство 1-на-1, доработка приложения</i>',
      },
      include_keywords: {
        step: 'awaiting_include_keywords',
        text: 'Укажите ключевые слова через запятую.\n<i>Например: flutter, наставник, мобильное приложение, подрядчик</i>',
      },
      exclude_keywords: {
        step: 'awaiting_exclude_keywords',
        text: 'Укажите слова-исключения через запятую (или отправьте «-», чтобы очистить).\n<i>Например: бесплатно, бартер, стажёр</i>',
      },
    };

    const configStep = prompts[field];
    if (!configStep) return;

    repo.updateUser(user.telegramId, { onboardingStep: configStep.step });
    await ctx.reply(configStep.text, {
      parse_mode: 'HTML',
      reply_markup: buildOnboardingSkipKeyboard(configStep.step),
    });
  });

  bot.callbackQuery(/^toggle_lang:(ru|kk|en)$/, async (ctx) => {
    const user = ensureUser(ctx, repo);
    const lang = ctx.match[1] as PostLanguage;
    const set = new Set<PostLanguage>(user.languages);

    if (set.has(lang)) {
      if (set.size > 1) set.delete(lang);
    } else {
      set.add(lang);
    }

    const updated = repo.updateUser(user.telegramId, {
      languages: Array.from(set),
    });

    await ctx.answerCallbackQuery({ text: 'Языки обновлены' });
    await ctx.editMessageText(
      formatSettingsSummary(updated, opportunityService.sourceLabel),
      {
        parse_mode: 'HTML',
        reply_markup: buildSettingsKeyboard(updated),
      },
    );
  });

  bot.callbackQuery('toggle_remote', async (ctx) => {
    const user = ensureUser(ctx, repo);
    const updated = repo.updateUser(user.telegramId, {
      remoteAllowed: !user.remoteAllowed,
    });
    await ctx.answerCallbackQuery({
      text: updated.remoteAllowed ? 'Удалённо включено' : 'Удалённо выключено',
    });
    await ctx.editMessageText(
      formatSettingsSummary(updated, opportunityService.sourceLabel),
      {
        parse_mode: 'HTML',
        reply_markup: buildSettingsKeyboard(updated),
      },
    );
  });

  bot.callbackQuery(/^freq:(instant|hourly|daily)$/, async (ctx) => {
    const user = ensureUser(ctx, repo);
    const frequency = ctx.match[1] as NotificationFrequency;
    const updated = repo.updateUser(user.telegramId, {
      notificationFrequency: frequency,
    });
    await ctx.answerCallbackQuery({ text: 'Частота обновлена' });
    await ctx.editMessageText(
      formatSettingsSummary(updated, opportunityService.sourceLabel),
      {
        parse_mode: 'HTML',
        reply_markup: buildSettingsKeyboard(updated),
      },
    );
  });

  bot.callbackQuery(/^search:(pause|resume)$/, async (ctx) => {
    const user = ensureUser(ctx, repo);
    const isPaused = ctx.match[1] === 'pause';
    const updated = repo.updateUser(user.telegramId, { isPaused });
    await ctx.answerCallbackQuery({
      text: isPaused ? 'Поиск поставлен на паузу' : 'Поиск возобновлён',
    });
    await ctx.editMessageText(
      formatSettingsSummary(updated, opportunityService.sourceLabel),
      {
        parse_mode: 'HTML',
        reply_markup: buildSettingsKeyboard(updated),
      },
    );
  });

  bot.callbackQuery(/^opp:(\d+):(draft|hide_draft|save|replied|dismiss)$/, async (ctx) => {
    const user = ensureUser(ctx, repo);
    const oppId = Number(ctx.match[1]);
    const action = ctx.match[2];

    const current = repo.getOpportunityById(oppId, user.telegramId);
    if (!current) {
      await ctx.answerCallbackQuery({ text: 'Карточка не найдена' });
      return;
    }

    if (action === 'draft' || action === 'hide_draft') {
      const showDraft = action === 'draft';
      await ctx.answerCallbackQuery();
      await ctx.editMessageText(
        formatOpportunityCard(current, { includeDraft: showDraft }),
        {
          parse_mode: 'HTML',
          reply_markup: buildOpportunityKeyboard(current, showDraft),
          link_preview_options: { is_disabled: true },
        },
      );
      return;
    }

    const nextStatus =
      action === 'save'
        ? current.status === 'saved'
          ? 'new'
          : 'saved'
        : action === 'replied'
          ? 'replied'
          : 'dismissed';

    const updated = repo.updateOpportunityStatus(
      oppId,
      user.telegramId,
      nextStatus,
    );
    if (!updated) return;

    const feedback =
      nextStatus === 'saved'
        ? 'Сохранено в /saved'
        : nextStatus === 'replied'
          ? 'Отмечено как «Я ответил»'
          : nextStatus === 'dismissed'
            ? 'Отмечено как «Не подходит»'
            : 'Убрано из сохранённых';

    await ctx.answerCallbackQuery({ text: feedback });
    await ctx.editMessageText(formatOpportunityCard(updated), {
      parse_mode: 'HTML',
      reply_markup: buildOpportunityKeyboard(updated, false),
      link_preview_options: { is_disabled: true },
    });
  });

  // ==================== Текстовые сообщения (кнопки, онбординг, ручной анализ) ====================

  bot.on('message:text', async (ctx) => {
    const text = ctx.message.text.trim();
    if (text.startsWith('/')) return;

    const user = ensureUser(ctx, repo);

    // Обработка кнопок основной клавиатуры
    if (text === BTN_FIND_DEMO) {
      await sendFeedOpportunities(ctx, user);
      return;
    }
    if (text === BTN_SAVED) {
      const saved = repo.listUserOpportunities({
        userTelegramId: user.telegramId,
        status: 'saved',
        limit: 10,
      });
      if (saved.length === 0) {
        await ctx.reply('🔖 Сохранённых карточек пока нет.');
        return;
      }
      for (const opp of saved) {
        await ctx.reply(formatOpportunityCard(opp), {
          parse_mode: 'HTML',
          reply_markup: buildOpportunityKeyboard(opp, false),
          link_preview_options: { is_disabled: true },
        });
      }
      return;
    }
    if (text === BTN_PROFILE) {
      await ctx.reply(formatProfileSummary(user), {
        parse_mode: 'HTML',
        reply_markup: buildProfileActionsKeyboard(),
      });
      return;
    }
    if (text === BTN_PAUSE) {
      repo.updateUser(user.telegramId, { isPaused: true });
      await ctx.reply(
        '⏸ Поиск поставлен на паузу. Уведомления приходить не будут, пока вы не нажмёте «▶️ Возобновить поиск».',
        { reply_markup: buildMainKeyboard(true) },
      );
      return;
    }
    if (text === BTN_RESUME) {
      repo.updateUser(user.telegramId, { isPaused: false });
      await ctx.reply('▶️ Поиск возобновлён!', {
        reply_markup: buildMainKeyboard(false),
      });
      return;
    }

    // Обработка шагов онбординга / редактирования профиля
    if (user.onboardingStep !== 'idle') {
      const step = user.onboardingStep;
      const items = splitCsv(text);

      if (step === 'awaiting_offer') {
        const isFirstSetup = !user.offer;
        const updated = repo.updateUser(user.telegramId, {
          offer: items[0] ?? text,
          skills: items.length > 1 ? items : user.skills.length > 0 ? user.skills : [text],
          onboardingStep: isFirstSetup ? 'awaiting_mode' : 'idle',
        });

        if (isFirstSetup) {
          await ctx.reply(
            'Шаг 2 из 3: выберите <b>режим поиска</b>:',
            {
              parse_mode: 'HTML',
              reply_markup: buildModeKeyboard(updated.mode),
            },
          );
        } else {
          await ctx.reply(formatProfileSummary(updated), {
            parse_mode: 'HTML',
            reply_markup: buildProfileActionsKeyboard(),
          });
        }
        return;
      }

      if (step === 'awaiting_locations') {
        const hasRemote = items.some((l) => /удалён|удален|remote/i.test(l));
        const cities = items.filter((l) => !/удалён|удален|remote/i.test(l));
        const updated = repo.updateUser(user.telegramId, {
          locations: cities,
          remoteAllowed: hasRemote ? true : user.remoteAllowed,
          onboardingStep: 'idle',
        });

        await ctx.reply(
          '✅ Профиль сохранён!\n\nТеперь вы можете нажать «🔎 Найти возможности» или просто прислать текст любого поста из Threads для ручного анализа.',
          { reply_markup: buildMainKeyboard(updated.isPaused) },
        );
        await sendFeedOpportunities(ctx, updated);
        return;
      }

      if (step === 'awaiting_project_types') {
        const updated = repo.updateUser(user.telegramId, {
          projectTypes: text === '-' ? [] : items,
          onboardingStep: 'idle',
        });
        await ctx.reply(formatProfileSummary(updated), {
          parse_mode: 'HTML',
          reply_markup: buildProfileActionsKeyboard(),
        });
        return;
      }

      if (step === 'awaiting_include_keywords') {
        const updated = repo.updateUser(user.telegramId, {
          includeKeywords: text === '-' ? [] : items,
          onboardingStep: 'idle',
        });
        await ctx.reply(formatProfileSummary(updated), {
          parse_mode: 'HTML',
          reply_markup: buildProfileActionsKeyboard(),
        });
        return;
      }

      if (step === 'awaiting_exclude_keywords') {
        const updated = repo.updateUser(user.telegramId, {
          excludeKeywords: text === '-' ? [] : items,
          onboardingStep: 'idle',
        });
        await ctx.reply(formatProfileSummary(updated), {
          parse_mode: 'HTML',
          reply_markup: buildProfileActionsKeyboard(),
        });
        return;
      }
    }

    // Ручной анализ поста или ссылки
    const isOnlyUrl = /^https?:\/\/\S+$/i.test(text);
    if (isOnlyUrl) {
      await ctx.reply(
        '🔗 Я получил ссылку, но ThreadRadar не использует scraping страниц Threads. Чтобы я проанализировал пост вручную, отправьте <b>текст поста</b> (можно вместе со ссылкой в одном сообщении).',
        { parse_mode: 'HTML' },
      );
      return;
    }

    const analysis = opportunityService.analyzeManualText({
      user,
      rawInput: text,
    });

    if (analysis.opportunity) {
      await ctx.reply(formatOpportunityCard(analysis.opportunity), {
        parse_mode: 'HTML',
        reply_markup: buildOpportunityKeyboard(analysis.opportunity, false),
        link_preview_options: { is_disabled: true },
      });
    } else {
      await ctx.reply(
        [
          '🔎 <b>Результат ручного анализа</b>',
          `• Тип поста: <b>${escapeHtml(formatIntent(analysis.classified.intent))}</b>`,
          `• Оценка совпадения: <b>${analysis.matchScore}%</b>`,
          `• Причина: ${escapeHtml(analysis.matchReason)}`,
          '',
          'Этот пост не прошёл фильтр релевантности для вашего профиля.',
        ].join('\n'),
        { parse_mode: 'HTML' },
      );
    }
  });

  bot.catch((err) => {
    console.error('[ThreadRadar Bot Error]', err.error);
  });

  return bot;
}
