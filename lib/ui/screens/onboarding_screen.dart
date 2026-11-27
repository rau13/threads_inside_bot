import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/search_profile.dart';
import '../../theme/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onComplete,
    this.initialProfile,
  });

  final ValueChanged<SearchProfile> onComplete;
  final SearchProfile? initialProfile;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;

  late SearchMode _mode;
  late TextEditingController _offerController;
  late TextEditingController _customSkillController;
  late TextEditingController _locationsController;
  late TextEditingController _includeKeywordsController;
  late TextEditingController _excludeKeywordsController;

  final Set<String> _selectedSkills = {};
  final Set<String> _selectedLanguages = {'ru', 'kk'};
  bool _remoteSelected = true;

  static const _presetOffers = [
    'Менторство Flutter',
    'Разработка мобильных приложений',
    'UI/UX дизайн',
    'SMM и контент',
  ];

  static const _presetSkills = [
    'Flutter',
    'Dart',
    'iOS / Android',
    'Менторство',
    'Дизайн',
    'SMM',
    'MVP',
  ];

  static const _presetCities = [
    'Алматы',
    'Астана',
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.initialProfile;
    _mode = initial?.mode ?? SearchMode.both;
    _offerController = TextEditingController(
      text: initial?.offer ?? 'Менторство и разработка на Flutter',
    );
    _customSkillController = TextEditingController();
    _selectedSkills.addAll(
      initial?.skills.isNotEmpty == true
          ? initial!.skills
          : const ['Flutter', 'Менторство', 'iOS / Android'],
    );
    if (initial != null && initial.languages.isNotEmpty) {
      _selectedLanguages
        ..clear()
        ..addAll(initial.languages);
    }
    _locationsController = TextEditingController(
      text: initial != null
          ? initial.locations
              .where((l) => l.toLowerCase() != 'удалённо')
              .join(', ')
          : 'Алматы',
    );
    _remoteSelected = initial == null ||
        initial.locations.any((l) => l.toLowerCase().contains('удалён'));
    _includeKeywordsController = TextEditingController(
      text: initial?.includeKeywords.join(', ') ?? 'flutter, наставник, приложение',
    );
    _excludeKeywordsController = TextEditingController(
      text: initial?.excludeKeywords.join(', ') ?? '',
    );
  }

  @override
  void dispose() {
    _offerController.dispose();
    _customSkillController.dispose();
    _locationsController.dispose();
    _includeKeywordsController.dispose();
    _excludeKeywordsController.dispose();
    super.dispose();
  }

  List<String> _splitCsv(String raw) {
    return raw
        .split(RegExp(r'[,;\n]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  void _addCustomSkill() {
    final skill = _customSkillController.text.trim();
    if (skill.isEmpty) return;
    setState(() {
      _selectedSkills.add(skill);
      _customSkillController.clear();
    });
  }

  void _submit() {
    final offer = _offerController.text.trim();
    if (offer.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Укажите вашу услугу или направление'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final locations = <String>[
      if (_remoteSelected) 'Удалённо',
      ..._splitCsv(_locationsController.text),
    ];

    final profile = SearchProfile(
      id: widget.initialProfile?.id ??
          'profile_${DateTime.now().millisecondsSinceEpoch}',
      mode: _mode,
      offer: offer,
      skills: _selectedSkills.isEmpty ? [offer] : _selectedSkills.toList(),
      languages: _selectedLanguages.isEmpty
          ? const ['ru']
          : _selectedLanguages.toList(),
      locations: locations.isEmpty ? const ['Удалённо'] : locations,
      includeKeywords: _splitCsv(_includeKeywordsController.text),
      excludeKeywords: _splitCsv(_excludeKeywordsController.text),
    );

    widget.onComplete(profile);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.radar_rounded, color: AppColors.primary, size: 24),
            const SizedBox(width: 8),
            Text(l10n.appName),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.demoAmberBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              l10n.demoTag,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.demoAmberText,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Индикатор прогресса 3 шага
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Row(
                children: List.generate(3, (index) {
                  final active = index <= _step;
                  return Expanded(
                    child: Container(
                      height: 5,
                      margin: EdgeInsets.only(right: index < 2 ? 8 : 0),
                      decoration: BoxDecoration(
                        color: active ? AppColors.primary : AppColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  );
                }),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: _step == 0
                      ? _buildStep1(l10n)
                      : _step == 1
                          ? _buildStep2(l10n)
                          : _buildStep3(l10n),
                ),
              ),
            ),
            // Нижняя панель кнопок для управления одной рукой
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  if (_step > 0) ...[
                    OutlinedButton(
                      onPressed: () => setState(() => _step--),
                      child: Text(l10n.backButton),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        if (_step < 2) {
                          if (_step == 1 &&
                              _offerController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Укажите услугу или выберите пример ниже',
                                ),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                            return;
                          }
                          setState(() => _step++);
                        } else {
                          _submit();
                        }
                      },
                      child: Text(
                        _step < 2
                            ? l10n.nextButton
                            : l10n.finishOnboardingButton,
                      ),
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

  Widget _buildStep1(AppLocalizations l10n) {
    return Column(
      key: const ValueKey('step1'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.onboardingStep1Title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Выберите режим — вы сможете изменить его или добавить несколько профилей в любой момент.',
          style: TextStyle(
            fontSize: 14.5,
            height: 1.4,
            color: AppColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 20),
        ...SearchMode.values.map((mode) {
          final isSelected = _mode == mode;
          final icon = mode == SearchMode.clients
              ? Icons.person_search_rounded
              : mode == SearchMode.orders
                  ? Icons.work_outline_rounded
                  : Icons.auto_awesome_rounded;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: isSelected ? AppColors.primarySoft : AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                onTap: () => setState(() => _mode = mode),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.border,
                      width: isSelected ? 1.8 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          icon,
                          color: isSelected
                              ? Colors.white
                              : AppColors.inkSecondary,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.searchModeGoalLabel(mode),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.searchModeDescription(mode),
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.35,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        isSelected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color:
                            isSelected ? AppColors.primary : AppColors.inkMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: AppColors.inkSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.manualSendNotice,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStep2(AppLocalizations l10n) {
    return Column(
      key: const ValueKey('step2'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.onboardingStep2Title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Напишите, чем вы помогаете, и отметьте основные навыки. Это поможет оценивать релевантность постов и готовить черновик ответа.',
          style: TextStyle(
            fontSize: 14.5,
            height: 1.4,
            color: AppColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Ваша услуга или специализация *',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _offerController,
          decoration: const InputDecoration(
            hintText: 'Например: Менторство Flutter',
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _presetOffers
              .map(
                (preset) => ActionChip(
                  label: Text(preset),
                  onPressed: () {
                    setState(() {
                      _offerController.text = preset;
                    });
                  },
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 20),
        const Text(
          'Навыки',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: {
            ..._presetSkills,
            ..._selectedSkills,
          }.map((skill) {
            final selected = _selectedSkills.contains(skill);
            return FilterChip(
              label: Text(skill),
              selected: selected,
              onSelected: (val) {
                setState(() {
                  if (val) {
                    _selectedSkills.add(skill);
                  } else {
                    _selectedSkills.remove(skill);
                  }
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _customSkillController,
                onSubmitted: (_) => _addCustomSkill(),
                decoration: const InputDecoration(
                  hintText: 'Добавить свой навык',
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              onPressed: _addCustomSkill,
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep3(AppLocalizations l10n) {
    return Column(
      key: const ValueKey('step3'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.onboardingStep3Title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Выберите языки постов и формат работы. Ключевые слова и исключения можно оставить по умолчанию или уточнить.',
          style: TextStyle(
            fontSize: 14.5,
            height: 1.4,
            color: AppColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Языки постов',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ['ru', 'kk', 'en'].map((code) {
            final selected = _selectedLanguages.contains(code);
            return FilterChip(
              label: Text(l10n.languageLabel(code)),
              selected: selected,
              onSelected: (val) {
                setState(() {
                  if (val) {
                    _selectedLanguages.add(code);
                  } else if (_selectedLanguages.length > 1) {
                    _selectedLanguages.remove(code);
                  }
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        const Text(
          'Города и удалённый формат',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilterChip(
              label: const Text('Удалённо'),
              selected: _remoteSelected,
              onSelected: (val) => setState(() => _remoteSelected = val),
            ),
            ..._presetCities.map(
              (city) => ActionChip(
                label: Text('+ $city'),
                onPressed: () {
                  final current = _splitCsv(_locationsController.text);
                  if (!current.contains(city)) {
                    current.add(city);
                    setState(() {
                      _locationsController.text = current.join(', ');
                    });
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _locationsController,
          decoration: const InputDecoration(
            hintText: 'Города через запятую (например: Алматы, Астана)',
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Ключевые слова (необязательно)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _includeKeywordsController,
          decoration: const InputDecoration(
            hintText: 'Например: flutter, наставник, мобильное приложение',
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Исключения (необязательно)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _excludeKeywordsController,
          decoration: const InputDecoration(
            hintText: 'Например: бесплатно, бартер, стажёр',
          ),
        ),
      ],
    );
  }
}
