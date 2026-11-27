import type {
  ClassifiedPost,
  PostIntent,
  PostLanguage,
  ThreadsPost,
} from '../types/domain.js';

const KAZAKH_CHAR_REGEX = /[әғқңөұүһі]/i;
const CYRILLIC_REGEX = /[а-яё]/i;

const SEEKING_JOB_PATTERNS = [
  /ищу работу/i,
  /в поиске работы/i,
  /открыт[а]?\s+к\s+предложениям/i,
  /скин(у|уть)\s+резюме/i,
  /жұмыс\s+іздеймін/i,
  /open\s+to\s+work/i,
  /looking\s+for\s+(a\s+)?(full-?time\s+)?job/i,
];

const SELF_PROMOTION_PATTERNS = [
  /делаю\s+.{0,40}на\s+заказ/i,
  /беру\s+\d*\s*проект/i,
  /пишите\s+в\s+(личку|директ)\s+за\s+прайсом/i,
  /оказываю\s+услуги/i,
  /провожу\s+менторств/i,
  /қызмет\s+көрсетемін/i,
  /тапсырыс\s+қабылдаймын/i,
  /available\s+for\s+(hire|freelance|projects)/i,
  /taking\s+new\s+clients/i,
];

const PROJECT_ORDER_PATTERNS = [
  /на\s+проект/i,
  /нужен\s+подрядчик/i,
  /довести\s+до\s+релиза/i,
  /запустить\s+(мобильное\s+)?приложение/i,
  /доработать\s+(мобильное\s+)?приложение/i,
  /жоба(\s|\b)/i,
  /стартапқа/i,
  /contractor/i,
  /build\s+an?\s+mvp/i,
  /fixed\s+budget/i,
  /под\s+ключ/i,
];

const LOOKING_FOR_SPECIALIST_PATTERNS = [
  /ищем\s+\S+/i,
  /нужен\s+(специалист|разработчик|дизайнер|маркетолог|исполнитель)/i,
  /требуется\s+/i,
  /кто\s+шарит\s+в/i,
  /әзірлеуші\s+керек/i,
  /маман\s+керек/i,
  /hiring\s+/i,
  /looking\s+for\s+(a|an)\s+(senior\s+|mid\s+)?(flutter|mobile|ios|android|web|design|smm|dev)/i,
];

const LOOKING_FOR_SERVICE_PATTERNS = [
  /ищу\s+(наставник|ментор|специалист|дизайнер|smm|репетитор|помощ)/i,
  /посоветуйте\s+(толкового\s+)?(ментор|наставник|специалист|дизайнер|разработчик)/i,
  /подскажите\s+(ментор|наставник|специалист)/i,
  /тәлімгер\s+іздеймін/i,
  /ментор\s+іздеймін/i,
  /көмек\s+керек/i,
  /looking\s+for\s+(a\s+)?(mentor|coach|tutor|help)/i,
  /need\s+help\s+with/i,
];

export function detectLanguage(text: string): PostLanguage {
  if (KAZAKH_CHAR_REGEX.test(text)) {
    return 'kk';
  }
  if (CYRILLIC_REGEX.test(text)) {
    return 'ru';
  }
  return 'en';
}

export function extractBudget(text: string): string | null {
  const patterns = [
    /(?:бюджет[:\s-]*)?(\d[\d\s.,]{1,12}\s?(?:₸|тенге|тг|₽|руб\.?|USD|\$|EUR|€))/i,
    /(\$\s?\d[\d\s.,]{1,10}(?:\s?fixed)?)/i,
    /(?:бюджет[:\s-]+)([^\n.,;]{3,35})/i,
  ];

  for (const pattern of patterns) {
    const match = text.match(pattern);
    if (match?.[1]) {
      const value = match[1].trim();
      // Не считаем "обсудим в личке / лично" конкретным бюджетом
      if (/обсуд|личк|лично|договор/i.test(value)) {
        return null;
      }
      return value;
    }
  }
  return null;
}

export function extractTimeline(text: string): string | null {
  const patterns = [
    /(старт\s+в\s+течение\s+\d+\s+(?:дн\S*|недел\S*|месяц\S*))/i,
    /(жоба\s+\d+\s+(?:апта|ай)\S*)/i,
    /(\d+\s*[-–]?\s*(?:weeks?|months?|days?)\s*(?:timeline)?)/i,
    /(?:сроки?[:\s-]+)([^\n.,;]{3,35})/i,
    /(на\s+\d+\s+(?:недел\S*|месяц\S*))/i,
  ];

  for (const pattern of patterns) {
    const match = text.match(pattern);
    if (match?.[1]) {
      return match[1].trim();
    }
  }
  return null;
}

export function extractLocation(text: string): string | null {
  const found: string[] = [];
  const cities: Array<[RegExp, string]> = [
    [/алмат[ыа]/i, 'Алматы'],
    [/астан[аеыу]/i, 'Астана'],
    [/шымкент/i, 'Шымкент'],
    [/москв[аеуы]/i, 'Москва'],
    [/санкт-?петербург|питер/i, 'Санкт-Петербург'],
    [/ташкент/i, 'Ташкент'],
    [/тбилиси/i, 'Тбилиси'],
  ];

  for (const [regex, label] of cities) {
    if (regex.test(text)) {
      found.push(label);
    }
  }

  const isRemote = /удалён|удален|remote|онлайн|қашықтан/i.test(text);
  if (isRemote) {
    found.push('Удалённо');
  }

  return found.length > 0 ? found.join(' / ') : null;
}

/**
 * Этап 1: Классификация намерения автора и строгое извлечение
 * только явно указанных метаданных (город, бюджет, сроки).
 */
export function classifyPost(post: ThreadsPost): ClassifiedPost {
  const text = post.postText;
  const language = detectLanguage(text);
  const location = extractLocation(text);
  const budget = extractBudget(text);
  const timeline = extractTimeline(text);

  let intent: PostIntent = 'irrelevant';
  let intentConfidence = 0.25;
  let intentReason = 'В посте нет явного запроса на услугу, специалиста или проект.';

  if (SEEKING_JOB_PATTERNS.some((p) => p.test(text))) {
    intent = 'seeking_job';
    intentConfidence = 0.92;
    intentReason = 'Автор сам ищет работу (кандидат, а не заказчик).';
  } else if (SELF_PROMOTION_PATTERNS.some((p) => p.test(text))) {
    intent = 'self_promotion';
    intentConfidence = 0.9;
    intentReason = 'Автор рекламирует собственные услуги.';
  } else if (PROJECT_ORDER_PATTERNS.some((p) => p.test(text))) {
    intent = 'project_order';
    intentConfidence = 0.88;
    intentReason = 'Автор описывает задачу на проект или ищет подрядчика.';
  } else if (LOOKING_FOR_SPECIALIST_PATTERNS.some((p) => p.test(text))) {
    intent = 'looking_for_specialist';
    intentConfidence = 0.86;
    intentReason = 'Автор или команда ищет специалиста.';
  } else if (LOOKING_FOR_SERVICE_PATTERNS.some((p) => p.test(text))) {
    intent = 'looking_for_service';
    intentConfidence = 0.85;
    intentReason = 'Автор ищет личную услугу, наставника или консультацию.';
  }

  return {
    post,
    intent,
    intentConfidence,
    intentReason,
    language,
    location,
    budget,
    timeline,
  };
}
