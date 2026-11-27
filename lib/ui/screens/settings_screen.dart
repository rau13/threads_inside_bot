import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../../theme/app_theme.dart';
import 'demo_mode_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
  });

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navSettings),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Статус подписки (MVP)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.workspace_premium_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.isKk ? 'Тариф: MVP Free' : 'Подписка: MVP Free',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          l10n.isKk
                              ? 'Жергілікті сақтау және шексіз іздеу профильдері қосылған.'
                              : 'Локальное сохранение и настройка профилей поиска доступны бесплатно.',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Язык интерфейса и уведомления
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.language_rounded),
                  title: Text(l10n.isKk ? 'Интерфейс тілі' : 'Язык интерфейса'),
                  subtitle: Text(
                    controller.locale.languageCode == 'kk'
                        ? 'Қазақша'
                        : 'Русский',
                  ),
                  trailing: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'ru', label: Text('RU')),
                      ButtonSegment(value: 'kk', label: Text('KK')),
                    ],
                    selected: {controller.locale.languageCode},
                    onSelectionChanged: (selection) {
                      controller.setLocaleCode(selection.first);
                    },
                  ),
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_none_rounded),
                  title: Text(l10n.isKk ? 'Хабарландырулар' : 'Уведомления'),
                  subtitle: Text(
                    l10n.isKk
                        ? 'Жаңа мүмкіндіктер пайда болғанда ескерту (API қосылған соң)'
                        : 'Оповещения о новых релевантных постах после подключения API',
                  ),
                  value: controller.notificationsEnabled,
                  onChanged: controller.setNotificationsEnabled,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Источник данных и демо-режим
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.science_outlined,
                    color: AppColors.demoAmberText,
                  ),
                  title: Text(
                    l10n.isKk
                        ? 'Демо-режим және Threads API'
                        : 'Демо-режим и Threads API',
                  ),
                  subtitle: Text(controller.provider.sourceName),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const DemoModeScreen(),
                      ),
                    );
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.restart_alt_rounded),
                  title: Text(
                    l10n.isKk
                        ? 'Демо-статустарды қалпына келтіру'
                        : 'Сбросить статусы и черновики',
                  ),
                  subtitle: Text(
                    l10n.isKk
                        ? 'Барлық демо-карточкаларды «Жаңа» күйіне қайтару'
                        : 'Вернуть все демо-карточки в состояние «Новое»',
                  ),
                  onTap: () async {
                    await controller.resetDemoData();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Статусы и черновики сброшены'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.tune_rounded),
                  title: Text(
                    l10n.isKk
                        ? 'Бастапқы баптауды қайта өту'
                        : 'Пройти первичную настройку заново',
                  ),
                  onTap: controller.restartOnboarding,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
