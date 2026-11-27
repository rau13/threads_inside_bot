import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/feed_filter.dart';
import '../../models/opportunity.dart';
import '../../models/search_profile.dart';
import '../../theme/app_theme.dart';

class FilterBottomSheet extends StatefulWidget {
  const FilterBottomSheet({
    super.key,
    required this.initialFilter,
    required this.onApply,
  });

  final FeedFilter initialFilter;
  final ValueChanged<FeedFilter> onApply;

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late FeedFilter _draft;
  late TextEditingController _locationController;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialFilter;
    _locationController = TextEditingController(
      text: widget.initialFilter.locationQuery ?? '',
    );
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.filtersTitle,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _draft = const FeedFilter();
                        _locationController.clear();
                      });
                    },
                    child: Text(l10n.resetFilters),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Режим поиска
              _SectionTitle(l10n.filterMode),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(l10n.filterAll),
                    selected: _draft.mode == null,
                    onSelected: (_) =>
                        setState(() => _draft = _draft.copyWith(clearMode: true)),
                  ),
                  ...SearchMode.values.map(
                    (mode) => ChoiceChip(
                      label: Text(l10n.searchModeLabel(mode)),
                      selected: _draft.mode == mode,
                      onSelected: (_) =>
                          setState(() => _draft = _draft.copyWith(mode: mode)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Статус
              _SectionTitle(l10n.filterStatus),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: StatusFilter.values
                    .map(
                      (status) => ChoiceChip(
                        label: Text(l10n.statusFilterLabel(status)),
                        selected: _draft.statusFilter == status,
                        onSelected: (_) => setState(
                          () => _draft = _draft.copyWith(statusFilter: status),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),

              // Тип возможности
              _SectionTitle(l10n.filterIntent),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(l10n.filterAll),
                    selected: _draft.intentType == null,
                    onSelected: (_) => setState(
                      () => _draft = _draft.copyWith(clearIntentType: true),
                    ),
                  ),
                  ...OpportunityIntentType.values.map(
                    (type) => ChoiceChip(
                      label: Text(l10n.intentTypeLabel(type)),
                      selected: _draft.intentType == type,
                      onSelected: (_) => setState(
                        () => _draft = _draft.copyWith(intentType: type),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Язык
              _SectionTitle(l10n.filterLanguage),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(l10n.filterAll),
                    selected: _draft.language == null,
                    onSelected: (_) => setState(
                      () => _draft = _draft.copyWith(clearLanguage: true),
                    ),
                  ),
                  ...['ru', 'kk', 'en'].map(
                    (code) => ChoiceChip(
                      label: Text(l10n.languageLabel(code)),
                      selected: _draft.language == code,
                      onSelected: (_) => setState(
                        () => _draft = _draft.copyWith(language: code),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Город / удалённо
              _SectionTitle(l10n.filterLocation),
              TextField(
                controller: _locationController,
                decoration: InputDecoration(
                  hintText: 'Например: Алматы, Астана',
                  prefixIcon: const Icon(Icons.location_on_outlined, size: 20),
                  suffixIcon: _locationController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _locationController.clear();
                            setState(
                              () => _draft =
                                  _draft.copyWith(clearLocationQuery: true),
                            );
                          },
                        )
                      : null,
                ),
                onChanged: (value) {
                  setState(() {
                    _draft = _draft.copyWith(locationQuery: value);
                  });
                },
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  l10n.filterRemoteOnly,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
                value: _draft.remoteOnly,
                onChanged: (value) => setState(
                  () => _draft = _draft.copyWith(remoteOnly: value),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  l10n.filterShowLowRelevance,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
                value: _draft.includeLowRelevance,
                onChanged: (value) => setState(
                  () => _draft = _draft.copyWith(includeLowRelevance: value),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    widget.onApply(_draft);
                    Navigator.of(context).pop();
                  },
                  child: Text(l10n.applyFilters),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.inkSecondary,
        ),
      ),
    );
  }
}
