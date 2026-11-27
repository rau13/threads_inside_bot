import {
  SUBSCRIPTION_PLANS,
  type NotificationFrequency,
  type OpportunityRecord,
  type OpportunityStatus,
  type PostIntent,
  type PostLanguage,
  type SearchMode,
  type UserProfile,
} from '../types/domain.js';

export function escapeHtml(input: string): string {
  return input
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

export function formatSearchMode(mode: SearchMode): string {
  switch (mode) {
    case 'clients':
      return 'Ищу клиентов';
    case 'orders':
      return 'Ищу заказы';
    case 'both':
      return 'Оба варианта (клиенты и заказы)';
  }
}

export function formatIntent(intent: PostIntent): string {
  switch (intent) {
    case 'looking_for_service':
      return 'Ищут услугу';
    case 'looking_for_specialist':
      return 'Ищут специалиста';
    case 'project_order':
      return 'Проект / заказ';
    case 'seeking_job':
      return 'Ищет работу (отфильтровано)';
    case 'self_promotion':
      return 'Реклама своих услуг (отфильтровано)';
    case 'irrelevant':
      return 'Нерелевантный пост';
  }
}

export function formatStatus(status: OpportunityStatus): string {
  switch (status) {
    case 'new':
      return 'Новое';
    case 'saved':
      return 'Сохранено';
    case 'replied':
      return 'Я ответил';
    case 'dismissed':
      return 'Не подходит';
  }
}

export function formatFrequency(freq: NotificationFrequency): string {
  switch (freq) {
    case 'instant':
      return 'Сразу по мере появления';
    case 'hourly':
      return 'Раз в час';
    case 'daily':
      return 'Раз в день (дайджест)';
  }
}

export function formatLanguage(lang: PostLanguage): string {
  switch (lang) {
    case 'ru':
      return 'Русский';
    case 'kk':
      return 'Казахский';
    case 'en':
      return 'Английский';
  }
}

export function formatPublishedDate(iso: string): string {
  const date = new Date(iso);
  if (Number.isNaN(date.getTime())) return 'Не указано';
  return date.toLocaleString('ru-RU', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

export function formatSubscriptionSummary(user: UserProfile): string {
  const isPaidActive =
    user.subscriptionPlan !== 'free' &&
    user.subscriptionStatus === 'active' &&
    (!user.subscriptionExpiresAt ||
      new Date(user.subscriptionExpiresAt).getTime() > Date.now());

  if (!isPaidActive) {
    return `${SUBSCRIPTION_PLANS.free.title} (ранний доступ не активирован)`;
  }

  const plan = SUBSCRIPTION_PLANS[user.subscriptionPlan];
  const until = user.subscriptionExpiresAt
    ? ` до ${formatPublishedDate(user.subscriptionExpiresAt)}`
    : '';
  return `${plan.title} — активна${until}`;
}

export function formatOpportunityCard(
  opp: OpportunityRecord,
  options?: { includeDraft?: boolean },
): string {
  const lines: string[] = [];

  if (opp.isDemo) {
    lines.push('🧪 <b>ДЕМО-ПОСТ (тестовый пример)</b>');
  } else if (opp.source === 'manual') {
    lines.push('🔎 <b>Ручной анализ поста</b>');
  }

  lines.push(
    `<b>${escapeHtml(formatIntent(opp.intent))}</b> · Совпадение: <b>${opp.matchScore}%</b>`,
  );
  if (opp.status !== 'new') {
    lines.push(`Статус: <b>${escapeHtml(formatStatus(opp.status))}</b>`);
  }

  const snippet =
    opp.postText.length > 420
      ? `${opp.postText.slice(0, 417)}…`
      : opp.postText;

  lines.push('');
  lines.push(`«${escapeHtml(snippet)}»`);
  lines.push('');

  const author = opp.authorHandle ? escapeHtml(opp.authorHandle) : 'Не указано';
  lines.push(`👤 Автор: ${author}`);
  lines.push(`🕒 Дата: ${escapeHtml(formatPublishedDate(opp.publishedAt))}`);
  lines.push(
    `🔗 Ссылка: ${opp.permalink ? escapeHtml(opp.permalink) : 'Не указано'}`,
  );
  lines.push(`🎯 Почему подходит: ${escapeHtml(opp.matchReason)}`);
  lines.push(
    `📍 Город / формат: ${opp.location ? escapeHtml(opp.location) : 'Не указано'}`,
  );
  lines.push(
    `💰 Бюджет: ${opp.budget ? escapeHtml(opp.budget) : 'Не указано'}`,
  );
  lines.push(
    `⏳ Сроки: ${opp.timeline ? escapeHtml(opp.timeline) : 'Не указано'}`,
  );

  if (options?.includeDraft) {
    lines.push('');
    lines.push('✍️ <b>Персональный черновик ответа:</b>');
    lines.push(`<code>${escapeHtml(opp.replyDraft)}</code>`);
    lines.push(
      '<i>Скопируйте черновик и отправьте вручную в Threads — бот никогда не отвечает за вас.</i>',
    );
  }

  return lines.join('\n');
}

export function formatProfileSummary(user: UserProfile): string {
  const locations = [
    ...(user.remoteAllowed ? ['Удалённо'] : []),
    ...user.locations,
  ];
  return [
    '👤 <b>Ваш профиль поиска ThreadRadar</b>',
    '',
    `• <b>Услуга / навыки:</b> ${user.offer ? escapeHtml(user.offer) : 'Не указано'}${user.skills.length > 0 ? ` (${escapeHtml(user.skills.join(', '))})` : ''}`,
    `• <b>Режим поиска:</b> ${escapeHtml(formatSearchMode(user.mode))}`,
    `• <b>Города и формат:</b> ${locations.length > 0 ? escapeHtml(locations.join(', ')) : 'Не указано'}`,
    `• <b>Языки постов:</b> ${user.languages.map(formatLanguage).join(', ')}`,
    `• <b>Типы проектов:</b> ${user.projectTypes.length > 0 ? escapeHtml(user.projectTypes.join(', ')) : 'Не указано'}`,
    `• <b>Ключевые слова:</b> ${user.includeKeywords.length > 0 ? escapeHtml(user.includeKeywords.join(', ')) : 'Не указано'}`,
    `• <b>Исключения:</b> ${user.excludeKeywords.length > 0 ? escapeHtml(user.excludeKeywords.join(', ')) : 'Нет'}`,
    `• <b>Поиск:</b> ${user.isPaused ? '⏸ На паузе' : '▶️ Активен'}`,
    `• <b>Подписка:</b> ${escapeHtml(formatSubscriptionSummary(user))}`,
  ].join('\n');
}

export function formatSettingsSummary(
  user: UserProfile,
  sourceLabel: string,
): string {
  const locations = [
    ...(user.remoteAllowed ? ['Удалённо'] : []),
    ...user.locations,
  ];
  return [
    '⚙️ <b>Настройки ThreadRadar</b>',
    '',
    `• <b>Источник данных:</b> ${escapeHtml(sourceLabel)}`,
    `• <b>Статус поиска:</b> ${user.isPaused ? '⏸ На паузе' : '▶️ Активен'}`,
    `• <b>Частота уведомлений:</b> ${escapeHtml(formatFrequency(user.notificationFrequency))}`,
    `• <b>Языки постов:</b> ${user.languages.map(formatLanguage).join(', ')}`,
    `• <b>Города и формат:</b> ${locations.length > 0 ? escapeHtml(locations.join(', ')) : 'Не указано'}`,
    `• <b>Подписка:</b> ${escapeHtml(formatSubscriptionSummary(user))}`,
  ].join('\n');
}
