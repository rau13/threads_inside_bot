import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';

class DemoModeScreen extends StatelessWidget {
  const DemoModeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.isKk ? 'Демо-режим туралы' : 'О демо-режиме'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.demoAmberBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.demoAmberBorder.withValues(alpha: 0.6),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.science_rounded,
                  color: AppColors.demoAmberText,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.isKk
                            ? 'Қазір жергілікті демо-деректер қолданылады'
                            : 'Сейчас используются локальные демо-данные',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.demoAmberText,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.isKk
                            ? 'Барлық карточкалар «Тесттік карточка (Демо)» белгісімен көрсетілген және нақты Threads жазбалары ретінде берілмейді.'
                            : 'Все карточки в ленте явно помечены как «Тестовая карточка (Демо)» и не выдаются за реальные публикации из Threads.',
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.4,
                          color: AppColors.demoAmberText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _InfoCard(
            icon: Icons.api_rounded,
            title: l10n.isKk
                ? 'Ресми Threads API талаптары'
                : 'Почему официальный Threads API ещё не подключён',
            body: l10n.isKk
                ? 'Meta ресми Threads API ішінде жария жазбаларды іздеу үшін GET /v1.0/keyword_search эндпоинты бар, бірақ ол үшін Meta App Review және threads_keyword_search рұқсаты қажет. Рұқсатсыз API тек авторланған пайдаланушының өз жазбаларын ғана іздейді.'
                : 'Официальный Threads API (GET /v1.0/keyword_search) поддерживает поиск публичных постов только после регистрации Meta App и прохождения App Review для разрешения threads_keyword_search. До одобрения API ищет только собственные посты авторизованного пользователя.',
          ),
          const SizedBox(height: 12),
          _InfoCard(
            icon: Icons.shield_outlined,
            title: l10n.isKk
                ? 'Қауіпсіздік және ережелерді сақтау'
                : 'Принципы безопасности ThreadRadar',
            body: l10n.isKk
                ? 'Қосымша скрейпинг, жасырын API, браузер автоматтандыру немесе пайдаланушы cookies-ін қолданбайды. Жауаптар, лайктар және жазылымдар ешқашан автоматты жіберілмейді.'
                : 'Приложение не использует scraping, скрытые API, автоматизацию браузера или cookies пользователя. Комментарии, сообщения, лайки и подписки никогда не отправляются автоматически — вы всегда отвечаете вручную.',
          ),
          const SizedBox(height: 12),
          _InfoCard(
            icon: Icons.layers_outlined,
            title: l10n.isKk
                ? 'Архитектуралық дайындық'
                : 'Готовность к подключению API',
            body: l10n.isKk
                ? 'Деректер қабаты ThreadsOpportunityProvider интерфейсі арқылы бөлінген. Ресми рұқсат алынғаннан кейін жаңа провайдер мен Supabase/backend интерфейсті қайта жазбай-ақ қосылады.'
                : 'Источник данных изолирован за интерфейсом ThreadsOpportunityProvider, а хранилище — за AppStorageRepository. После получения разрешений Meta App официальный API или Supabase подключаются без переписывания экранов.',
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    body,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
