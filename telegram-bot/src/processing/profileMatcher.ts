import type {
  ClassifiedPost,
  PostIntent,
  SearchMode,
  UserProfile,
} from '../types/domain.js';

export interface MatchEvaluation {
  isActionable: boolean;
  matchScore: number;
  matchReason: string;
  replyDraft: string;
}

export const MIN_MATCH_SCORE = 40;

const STOP_WORDS = new Set([
  'ищу',
  'нужен',
  'для',
  'или',
  'как',
  'что',
  'это',
  'при',
  'без',
  'про',
  'наш',
  'ваш',
  'the',
  'and',
  'for',
  'with',
]);

function tokenize(text: string): string[] {
  return text
    .toLowerCase()
    .replace(/[^\p{L}\p{N}\s+#-]/gu, ' ')
    .split(/\s+/)
    .filter((token) => token.length >= 3 && !STOP_WORDS.has(token));
}

function isActionableIntent(intent: PostIntent): boolean {
  return (
    intent === 'looking_for_service' ||
    intent === 'looking_for_specialist' ||
    intent === 'project_order'
  );
}

function matchesSearchMode(mode: SearchMode, intent: PostIntent): boolean {
  if (mode === 'both') return true;
  if (mode === 'clients') {
    return intent === 'looking_for_service';
  }
  return intent === 'looking_for_specialist' || intent === 'project_order';
}

function buildReplyDraft(
  classified: ClassifiedPost,
  profile: UserProfile,
): string {
  const offer = profile.offer.trim() || 'вашей задачей';

  if (classified.language === 'kk') {
    if (classified.intent === 'looking_for_service') {
      return `Сәлеметсіз бе! Жазбаңызды көрдім — «${offer}» бағыты бойынша көмектесе аламын. Егер ыңғайлы болса, мақсатыңызды қысқаша жазып жіберіңіз, жоспар құрып берейін.`;
    }
    return `Сәлеметсіз бе! Жобаңыз қызық екен. Мен «${offer}» бағыты бойынша жұмыс істеймін. Қысқаша тапсырма мен мерзімдерді бөліссеңіз, тәжірибемді жіберейін.`;
  }

  if (classified.language === 'en') {
    return `Hi! Saw your post — I specialize in ${offer} and would be glad to help. Feel free to share a few details on scope and timeline, and I can send over relevant examples.`;
  }

  if (classified.intent === 'looking_for_service') {
    return `Привет! Увидел ваш пост — как раз занимаюсь направлением «${offer}». Могу подсказать, с чего лучше начать и как выстроить план. Напишите, какая у вас сейчас задача, обсудим формат.`;
  }

  return `Здравствуйте! Заинтересовал ваш запрос — работаю в направлении «${offer}». Готов посмотреть детали задачи и поделиться релевантными кейсами. Куда удобнее написать?`;
}

/**
 * Этап 2: Сопоставление классифицированного поста с профилем пользователя
 * и генерация объяснения совпадения + персонального черновика ответа.
 */
export function matchPostToProfile(
  classified: ClassifiedPost,
  profile: UserProfile,
): MatchEvaluation {
  const replyDraft = buildReplyDraft(classified, profile);

  if (!isActionableIntent(classified.intent)) {
    return {
      isActionable: false,
      matchScore: 0,
      matchReason: classified.intentReason,
      replyDraft,
    };
  }

  const normalizedPost = classified.post.postText.toLowerCase();

  // Проверка исключений
  for (const excluded of profile.excludeKeywords) {
    const clean = excluded.trim().toLowerCase();
    if (clean.length >= 2 && normalizedPost.includes(clean)) {
      return {
        isActionable: false,
        matchScore: 5,
        matchReason: `Отфильтровано по исключению «${excluded}».`,
        replyDraft,
      };
    }
  }

  const reasons: string[] = [];
  let score = 0;

  // 1. Язык поста
  const languageMatched =
    profile.languages.length === 0 ||
    profile.languages.includes(classified.language);
  if (languageMatched) {
    score += 10;
  }

  // 2. Совпадение по услуге, навыкам, типам проектов и ключевым словам
  const candidateTerms = new Set<string>([
    ...tokenize(profile.offer),
    ...profile.skills.flatMap(tokenize),
    ...profile.projectTypes.flatMap(tokenize),
    ...profile.includeKeywords.flatMap(tokenize),
    ...profile.skills.map((s) => s.trim().toLowerCase()).filter((s) => s.length >= 2),
    ...profile.includeKeywords
      .map((s) => s.trim().toLowerCase())
      .filter((s) => s.length >= 2),
  ]);

  const matchedTerms: string[] = [];
  for (const term of candidateTerms) {
    if (normalizedPost.includes(term)) {
      matchedTerms.push(term);
      continue;
    }
    // Мягкое совпадение основы слова для падежей в русском и казахском
    if (term.length >= 6) {
      const stem = term.slice(0, Math.min(term.length - 2, 7));
      if (stem.length >= 5 && normalizedPost.includes(stem)) {
        matchedTerms.push(term);
      }
    }
  }

  if (matchedTerms.length === 0) {
    return {
      isActionable: false,
      matchScore: languageMatched ? 15 : 8,
      matchReason: 'Нет совпадений по вашим навыкам и ключевым словам.',
      replyDraft,
    };
  }

  score += Math.min(58, Math.max(32, matchedTerms.length * 22));
  reasons.push(`совпали темы: ${matchedTerms.slice(0, 3).join(', ')}`);

  // 3. Режим поиска
  if (matchesSearchMode(profile.mode, classified.intent)) {
    score += 22;
    reasons.push(
      classified.intent === 'looking_for_service'
        ? 'подходит под режим «Ищу клиентов»'
        : 'подходит под режим «Ищу заказы»',
    );
  } else {
    score -= 15;
  }

  // 4. Город / удалённый формат
  if (classified.location) {
    const postLoc = classified.location.toLowerCase();
    const remoteMatch =
      profile.remoteAllowed &&
      /удалён|удален|remote|онлайн|қашық/.test(postLoc);
    const cityMatch = profile.locations.some((loc) => {
      const clean = loc.trim().toLowerCase();
      return clean.length >= 2 && postLoc.includes(clean);
    });

    if (remoteMatch || cityMatch) {
      score += 12;
      reasons.push(`совпадает формат/город (${classified.location})`);
    }
  }

  if (!languageMatched) {
    score = Math.round(score * 0.65);
  }

  const finalScore = Math.max(0, Math.min(99, score));
  const reasonText =
    reasons.length > 0
      ? `${reasons[0][0].toUpperCase()}${reasons[0].slice(1)}${reasons.length > 1 ? `; ${reasons.slice(1).join('; ')}` : ''}.`
      : classified.intentReason;

  return {
    isActionable: finalScore >= MIN_MATCH_SCORE,
    matchScore: finalScore,
    matchReason: reasonText,
    replyDraft,
  };
}
