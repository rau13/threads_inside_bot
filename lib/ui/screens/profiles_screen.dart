import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/search_profile.dart';
import '../../state/app_controller.dart';
import '../../theme/app_theme.dart';

class ProfilesScreen extends StatelessWidget {
  const ProfilesScreen({
    super.key,
    required this.controller,
  });

  final AppController controller;

  void _openEditor(BuildContext context, {SearchProfile? profile}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ProfileEditorSheet(
        initial: profile,
        onSave: controller.saveProfile,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profiles = controller.profiles;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navProfiles),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.isKk ? 'Профиль қосу' : 'Новый профиль'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: profiles.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final profile = profiles[index];
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                l10n.searchModeLabel(profile.mode),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              profile.offer,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => _openEditor(context, profile: profile),
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'Редактировать',
                      ),
                      if (profiles.length > 1)
                        IconButton(
                          onPressed: () => controller.deleteProfile(profile.id),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppColors.danger,
                          ),
                          tooltip: 'Удалить',
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (profile.skills.isNotEmpty) ...[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: profile.skills
                          .map(
                            (skill) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceSubtle,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                skill,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.inkSecondary,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 10),
                  ],
                  _DetailLine(
                    label: 'Языки',
                    value: profile.languages
                        .map(l10n.languageLabel)
                        .join(', '),
                  ),
                  _DetailLine(
                    label: 'Города / формат',
                    value: profile.locations.isEmpty
                        ? l10n.notSpecified
                        : profile.locations.join(', '),
                  ),
                  if (profile.includeKeywords.isNotEmpty)
                    _DetailLine(
                      label: 'Ключевые слова',
                      value: profile.includeKeywords.join(', '),
                    ),
                  if (profile.excludeKeywords.isNotEmpty)
                    _DetailLine(
                      label: 'Исключения',
                      value: profile.excludeKeywords.join(', '),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(
            fontSize: 13,
            height: 1.35,
            color: AppColors.inkSecondary,
          ),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}

class _ProfileEditorSheet extends StatefulWidget {
  const _ProfileEditorSheet({
    required this.onSave,
    this.initial,
  });

  final SearchProfile? initial;
  final ValueChanged<SearchProfile> onSave;

  @override
  State<_ProfileEditorSheet> createState() => _ProfileEditorSheetState();
}

class _ProfileEditorSheetState extends State<_ProfileEditorSheet> {
  late SearchMode _mode;
  late TextEditingController _offerController;
  late TextEditingController _skillsController;
  late TextEditingController _locationsController;
  late TextEditingController _includeController;
  late TextEditingController _excludeController;
  late Set<String> _languages;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _mode = initial?.mode ?? SearchMode.both;
    _offerController = TextEditingController(text: initial?.offer ?? '');
    _skillsController = TextEditingController(
      text: initial?.skills.join(', ') ?? '',
    );
    _locationsController = TextEditingController(
      text: initial?.locations.join(', ') ?? 'Удалённо',
    );
    _includeController = TextEditingController(
      text: initial?.includeKeywords.join(', ') ?? '',
    );
    _excludeController = TextEditingController(
      text: initial?.excludeKeywords.join(', ') ?? '',
    );
    _languages = Set<String>.from(initial?.languages ?? const ['ru', 'kk']);
  }

  @override
  void dispose() {
    _offerController.dispose();
    _skillsController.dispose();
    _locationsController.dispose();
    _includeController.dispose();
    _excludeController.dispose();
    super.dispose();
  }

  List<String> _splitCsv(String raw) {
    return raw
        .split(RegExp(r'[,;\n]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  void _save() {
    final offer = _offerController.text.trim();
    if (offer.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Укажите услугу или направление'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final skills = _splitCsv(_skillsController.text);
    final locations = _splitCsv(_locationsController.text);

    final profile = SearchProfile(
      id: widget.initial?.id ??
          'profile_${DateTime.now().millisecondsSinceEpoch}',
      mode: _mode,
      offer: offer,
      skills: skills.isEmpty ? [offer] : skills,
      languages: _languages.isEmpty ? const ['ru'] : _languages.toList(),
      locations: locations.isEmpty ? const ['Удалённо'] : locations,
      includeKeywords: _splitCsv(_includeController.text),
      excludeKeywords: _splitCsv(_excludeController.text),
    );

    widget.onSave(profile);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.initial == null
                    ? 'Новый профиль поиска'
                    : 'Редактировать профиль',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Режим поиска',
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
                children: SearchMode.values
                    .map(
                      (mode) => ChoiceChip(
                        label: Text(l10n.searchModeLabel(mode)),
                        selected: _mode == mode,
                        onSelected: (_) => setState(() => _mode = mode),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _offerController,
                decoration: const InputDecoration(
                  labelText: 'Услуга / специализация *',
                  hintText: 'Например: Разработка мобильных приложений',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _skillsController,
                decoration: const InputDecoration(
                  labelText: 'Навыки (через запятую)',
                  hintText: 'Flutter, Dart, iOS, Android',
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Языки',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ['ru', 'kk', 'en'].map((code) {
                  return FilterChip(
                    label: Text(l10n.languageLabel(code)),
                    selected: _languages.contains(code),
                    onSelected: (val) {
                      setState(() {
                        if (val) {
                          _languages.add(code);
                        } else if (_languages.length > 1) {
                          _languages.remove(code);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _locationsController,
                decoration: const InputDecoration(
                  labelText: 'Города / формат (через запятую)',
                  hintText: 'Удалённо, Алматы, Астана',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _includeController,
                decoration: const InputDecoration(
                  labelText: 'Ключевые слова (через запятую)',
                  hintText: 'flutter, наставник, проект',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _excludeController,
                decoration: const InputDecoration(
                  labelText: 'Исключения (через запятую)',
                  hintText: 'бесплатно, бартер',
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _save,
                  child: const Text('Сохранить профиль'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
