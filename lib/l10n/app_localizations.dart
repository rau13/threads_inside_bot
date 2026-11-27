import 'package:flutter/widgets.dart';

import '../models/feed_filter.dart';
import '../models/opportunity.dart';
import '../models/search_profile.dart';

class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [
    Locale('ru'),
    Locale('kk'),
  ];

  static AppLocalizations of(BuildContext context) {
    final result =
        Localizations.of<AppLocalizations>(context, AppLocalizations);
    return result ?? AppLocalizations(const Locale('ru'));
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  bool get isKk => locale.languageCode == 'kk';

  String _t(String ru, String kk) => isKk ? kk : ru;

  // App
  String get appName => 'ThreadRadar';
  String get demoTag => _t('ДЕМО', 'ДЕМО');
  String get demoCardLabel => _t('Тестовая карточка (Демо)', 'Тесттік карточка (Демо)');
  String get demoBannerTitle =>
      _t('Демо-режим: показаны тестовые посты', 'Демо-режим: тесттік жазбалар көрсетілген');
  String get demoBannerSubtitle => _t(
        'Официальный Threads API ещё не подключён. Подробнее →',
        'Ресми Threads API әлі қосылмаған. Толығырақ →',
      );
  String get notSpecified => _t('Не указано', 'Көрсетілмеген');

  // Navigation
  String get navOpportunities => _t('Возможности', 'Мүмкіндіктер');
  String get navSaved => _t('Сохранённые', 'Сақталғандар');
  String get navProfiles => _t('Мои профили', 'Менің профильдерім');
  String get navSettings => _t('Профиль', 'Профиль');

  // Search Modes
  String searchModeLabel(SearchMode mode) {
    switch (mode) {
      case SearchMode.clients:
        return _t('Ищу клиентов', 'Клиент іздеймін');
      case SearchMode.orders:
        return _t('Ищу заказы', 'Тапсырыс іздеймін');
      case SearchMode.both:
        return _t('Оба варианта', 'Екеуі де');
    }
  }

  String searchModeGoalLabel(SearchMode mode) {
    switch (mode) {
      case SearchMode.clients:
        return _t('Найти клиентов', 'Клиент табу');
      case SearchMode.orders:
        return _t('Найти заказы', 'Тапсырыс табу');
      case SearchMode.both:
        return _t('Оба варианта', 'Екеуі де');
    }
  }

  String searchModeDescription(SearchMode mode) {
    switch (mode) {
      case SearchMode.clients:
        return _t(
          'Люди, которые ищут наставника, консультацию или личную услугу',
          'Тәлімгер, кеңес немесе жеке қызмет іздейтін адамдар',
        );
      case SearchMode.orders:
        return _t(
          'Компании и основатели, которые ищут специалиста или подрядчика на проект',
          'Жобаға маман немесе мердігер іздейтін компаниялар мен стартаптар',
        );
      case SearchMode.both:
        return _t(
          'Показывать запросы и от частных клиентов, и на проектные заказы',
          'Жеке клиенттердің де, жобалық тапсырыстардың да сұраныстарын көрсету',
        );
    }
  }

  // Intent types
  String intentTypeLabel(OpportunityIntentType type) {
    switch (type) {
      case OpportunityIntentType.lookingForService:
        return _t('Ищут услугу', 'Қызмет іздейді');
      case OpportunityIntentType.lookingForSpecialist:
        return _t('Ищут специалиста', 'Маман іздейді');
      case OpportunityIntentType.projectOrder:
        return _t('Проект / заказ', 'Жоба / тапсырыс');
    }
  }

  // Opportunity statuses
  String statusLabel(OpportunityStatus status) {
    switch (status) {
      case OpportunityStatus.newItem:
        return _t('Новое', 'Жаңа');
      case OpportunityStatus.saved:
        return _t('Сохранено', 'Сақталды');
      case OpportunityStatus.replied:
        return _t('Ответил', 'Жауап бердім');
      case OpportunityStatus.dismissed:
        return _t('Скрыто', 'Жасырылды');
    }
  }

  String statusFilterLabel(StatusFilter filter) {
    switch (filter) {
      case StatusFilter.allActive:
        return _t('Актуальные', 'Өзекті');
      case StatusFilter.newOnly:
        return _t('Новые', 'Жаңа');
      case StatusFilter.saved:
        return _t('Сохранённые', 'Сақталған');
      case StatusFilter.processed:
        return _t('Обработанные', 'Өңделген');
    }
  }

  String languageLabel(String code) {
    switch (code) {
      case 'ru':
        return _t('Русский', 'Орысша');
      case 'kk':
        return _t('Казахский', 'Қазақша');
      case 'en':
        return _t('Английский', 'Ағылшынша');
      default:
        return code.toUpperCase();
    }
  }

  // Card labels & actions
  String get matchScoreSuffix => _t('% совпадение', '% сәйкестік');
  String get whyMatches => _t('Почему подходит', 'Неге сәйкес келеді');
  String get cityLabel => _t('Город / формат', 'Қала / формат');
  String get budgetLabel => _t('Бюджет', 'Бюджет');
  String get timelineLabel => _t('Сроки', 'Мерзімі');
  String get replyDraftLabel => _t('Черновик ответа', 'Жауап жобасы');
  String get editDraftHint => _t('Редактировать и скопировать', 'Өңдеу және көшіру');
  String get openInThreads => _t('Открыть в Threads', 'Threads-те ашу');
  String get actionSave => _t('Сохранить', 'Сақтау');
  String get actionSaved => _t('Сохранено', 'Сақталды');
  String get actionDismiss => _t('Не подходит', 'Сәйкес емес');
  String get actionReplied => _t('Я ответил', 'Жауап бердім');
  String get actionOpenOriginal => _t('Открыть оригинал', 'Түпнұсқаны ашу');
  String get actionCopyReply => _t('Скопировать ответ', 'Жауапты көшіру');
  String get replyCopiedSnackbar =>
      _t('Черновик ответа скопирован. Отправьте его вручную в Threads.', 'Жауап жобасы көшірілді. Threads-те өзіңіз жіберіңіз.');
  String get manualSendNotice => _t(
        'ThreadRadar не отправляет сообщения автоматически — вы всегда отвечаете сами.',
        'ThreadRadar хабарламаны автоматты жібермейді — жауапты әрқашан өзіңіз жібересіз.',
      );

  // Filters
  String get filtersTitle => _t('Фильтры ленты', 'Таспа сүзгілері');
  String get resetFilters => _t('Сбросить', 'Тазалау');
  String get applyFilters => _t('Показать результаты', 'Нәтижелерді көрсету');
  String get filterMode => _t('Режим поиска', 'Іздеу режимі');
  String get filterLocation => _t('Город / удалённо', 'Қала / қашықтан');
  String get filterRemoteOnly => _t('Только удалённо', 'Тек қашықтан');
  String get filterLanguage => _t('Язык поста', 'Жазба тілі');
  String get filterIntent => _t('Тип возможности', 'Мүмкіндік түрі');
  String get filterStatus => _t('Статус', 'Күйі');
  String get filterAll => _t('Все', 'Барлығы');
  String get filterShowLowRelevance =>
      _t('Показать нерелевантные посты', 'Сәйкестігі төмен жазбаларды көрсету');
  String get lowRelevanceHiddenNotice => _t(
        'Нерелевантные посты скрыты автоматически',
        'Сәйкестігі төмен жазбалар автоматты түрде жасырылды',
      );

  // Onboarding
  String get onboardingTitle => _t('Настройка ThreadRadar', 'ThreadRadar баптауы');
  String get onboardingStep1Title => _t('Что вы ищете в Threads?', 'Threads-тен не іздейсіз?');
  String get onboardingStep2Title => _t('Ваша услуга и навыки', 'Қызметіңіз бен дағдыларыңыз');
  String get onboardingStep3Title => _t('Языки, формат и ключевые слова', 'Тілдер, формат және кілт сөздер');
  String get nextButton => _t('Далее', 'Келесі');
  String get backButton => _t('Назад', 'Артқа');
  String get finishOnboardingButton => _t('Перейти к возможностям', 'Мүмкіндіктерге өту');

  // Empty / Loading / Error states
  String get loadingOpportunities =>
      _t('Подбираем подходящие посты…', 'Сәйкес жазбалар іріктелуде…');
  String get errorTitle => _t('Ошибка загрузки', 'Жүктеу қатесі');
  String get retryButton => _t('Повторить', 'Қайталау');
  String get emptyFeedTitle => _t('Подходящих возможностей пока нет', 'Сәйкес мүмкіндіктер әзірге жоқ');
  String get emptyFeedSubtitle => _t(
        'Попробуйте ослабить фильтры или добавить больше навыков в «Мои профили».',
        'Сүзгілерді жеңілдетіп көріңіз немесе «Менің профильдерім» бөлімінде дағды қосыңыз.',
      );
  String get emptySavedTitle => _t('Сохранённых карточек пока нет', 'Сақталған карточкалар әзірге жоқ');
  String get emptySavedSubtitle => _t(
        'Нажмите «Сохранить» на интересной карточке в ленте, чтобы вернуться к ней позже.',
        'Кейін оралу үшін таспадағы қызықты карточкада «Сақтау» түймесін басыңыз.',
      );

  // Relative time
  String formatRelativeTime(DateTime publishedAt) {
    final diff = DateTime.now().difference(publishedAt);
    if (diff.inMinutes < 1) {
      return _t('только что', 'жаңа ғана');
    }
    if (diff.inMinutes < 60) {
      return _t('${diff.inMinutes} мин назад', '${diff.inMinutes} мин бұрын');
    }
    if (diff.inHours < 24) {
      return _t('${diff.inHours} ч назад', '${diff.inHours} сағ бұрын');
    }
    return _t('${diff.inDays} дн назад', '${diff.inDays} күн бұрын');
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['ru', 'kk'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
