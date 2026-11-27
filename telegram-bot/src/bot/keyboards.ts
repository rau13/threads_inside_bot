import { InlineKeyboard, Keyboard } from 'grammy';

import type { OpportunityRecord, UserProfile } from '../types/domain.js';

export const BTN_FIND_DEMO = '🔎 Найти возможности';
export const BTN_SAVED = '🔖 Сохранённые';
export const BTN_PROFILE = '👤 Профиль';
export const BTN_PAUSE = '⏸ Пауза поиска';
export const BTN_RESUME = '▶️ Возобновить поиск';

export function buildMainKeyboard(isPaused: boolean): Keyboard {
  return new Keyboard()
    .text(BTN_FIND_DEMO)
    .text(BTN_SAVED)
    .row()
    .text(BTN_PROFILE)
    .text(isPaused ? BTN_RESUME : BTN_PAUSE)
    .resized();
}

export function buildOpportunityKeyboard(
  opp: OpportunityRecord,
  draftVisible = false,
): InlineKeyboard {
  const kb = new InlineKeyboard();

  if (opp.permalink) {
    kb.url('🔗 Открыть в Threads', opp.permalink);
  }
  kb.text(
    draftVisible ? '🙈 Скрыть черновик' : '✍️ Показать черновик',
    `opp:${opp.id}:${draftVisible ? 'hide_draft' : 'draft'}`,
  );
  kb.row();

  kb.text(
    opp.status === 'saved' ? '✅ Сохранено' : '🔖 Сохранить',
    `opp:${opp.id}:save`,
  );
  kb.text(
    opp.status === 'replied' ? '✅ Ответил' : '💬 Я ответил',
    `opp:${opp.id}:replied`,
  );
  kb.text('🚫 Не подходит', `opp:${opp.id}:dismiss`);

  return kb;
}

export function buildModeKeyboard(currentMode: UserProfile['mode']): InlineKeyboard {
  return new InlineKeyboard()
    .text(
      `${currentMode === 'clients' ? '✅ ' : ''}Ищу клиентов`,
      'mode:clients',
    )
    .row()
    .text(
      `${currentMode === 'orders' ? '✅ ' : ''}Ищу заказы`,
      'mode:orders',
    )
    .row()
    .text(
      `${currentMode === 'both' ? '✅ ' : ''}Оба варианта`,
      'mode:both',
    );
}

export function buildProfileActionsKeyboard(): InlineKeyboard {
  return new InlineKeyboard()
    .text('✏️ Изменить услугу и навыки', 'edit:offer')
    .row()
    .text('🎯 Сменить режим поиска', 'edit:mode')
    .row()
    .text('📍 Города и удалённо', 'edit:locations')
    .text('🌐 Языки постов', 'edit:languages')
    .row()
    .text('🧩 Типы проектов', 'edit:project_types')
    .row()
    .text('🔑 Ключевые слова', 'edit:include_keywords')
    .text('🚫 Исключения', 'edit:exclude_keywords');
}

export function buildSettingsKeyboard(user: UserProfile): InlineKeyboard {
  return new InlineKeyboard()
    .text(
      `${user.languages.includes('ru') ? '✅' : '⬜'} Русский`,
      'toggle_lang:ru',
    )
    .text(
      `${user.languages.includes('kk') ? '✅' : '⬜'} Казахский`,
      'toggle_lang:kk',
    )
    .text(
      `${user.languages.includes('en') ? '✅' : '⬜'} English`,
      'toggle_lang:en',
    )
    .row()
    .text(
      `${user.remoteAllowed ? '✅' : '⬜'} Удалённый формат`,
      'toggle_remote',
    )
    .text('📍 Изменить города', 'edit:locations')
    .row()
    .text(
      `${user.notificationFrequency === 'instant' ? '✅ ' : ''}Сразу`,
      'freq:instant',
    )
    .text(
      `${user.notificationFrequency === 'hourly' ? '✅ ' : ''}Раз в час`,
      'freq:hourly',
    )
    .text(
      `${user.notificationFrequency === 'daily' ? '✅ ' : ''}Раз в день`,
      'freq:daily',
    )
    .row()
    .text(
      user.isPaused ? '▶️ Возобновить поиск' : '⏸ Пауза поиска',
      user.isPaused ? 'search:resume' : 'search:pause',
    );
}

export function buildOnboardingSkipKeyboard(step: string): InlineKeyboard {
  return new InlineKeyboard().text('⏭ Пропустить шаг', `skip:${step}`);
}
