import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/feed_filter.dart';
import '../../state/app_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/demo_banner.dart';
import '../widgets/filter_bottom_sheet.dart';
import '../widgets/opportunity_card.dart';
import 'demo_mode_screen.dart';

class OpportunitiesFeedScreen extends StatelessWidget {
  const OpportunitiesFeedScreen({
    super.key,
    required this.controller,
  });

  final AppController controller;

  void _openFilters(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FilterBottomSheet(
        initialFilter: controller.filter,
        onApply: controller.updateFilter,
      ),
    );
  }

  void _openDemoScreen(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const DemoModeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = controller.filteredOpportunities;
    final filter = controller.filter;
    final hiddenLow = controller.hiddenLowRelevanceCount;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.radar_rounded, color: AppColors.primary, size: 22),
            const SizedBox(width: 8),
            Text(l10n.navOpportunities),
            if (controller.isDemoMode) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.demoAmberBg,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  l10n.demoTag,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.demoAmberText,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Badge(
              isLabelVisible: filter.activeFilterCount > 0,
              label: Text('${filter.activeFilterCount}'),
              child: IconButton.filledTonal(
                onPressed: () => _openFilters(context),
                icon: const Icon(Icons.tune_rounded, size: 20),
                tooltip: l10n.filtersTitle,
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: controller.refreshOpportunities,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (controller.isDemoMode)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: DemoBanner(onTap: () => _openDemoScreen(context)),
                ),
              ),

            // Быстрые фильтры статусов одной рукой
            SliverToBoxAdapter(
              child: SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    ...StatusFilter.values.map((status) {
                      final selected = filter.statusFilter == status;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(l10n.statusFilterLabel(status)),
                          selected: selected,
                          onSelected: (_) => controller.updateFilter(
                            filter.copyWith(statusFilter: status),
                          ),
                        ),
                      );
                    }),
                    if (filter.hasActiveFilters)
                      ActionChip(
                        avatar: const Icon(Icons.close_rounded, size: 16),
                        label: Text(l10n.resetFilters),
                        onPressed: controller.resetFilters,
                      ),
                  ],
                ),
              ),
            ),

            if (controller.isLoading)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _LoadingState(message: l10n.loadingOpportunities),
              )
            else if (controller.errorMessage != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _ErrorState(
                  title: l10n.errorTitle,
                  message: controller.errorMessage!,
                  retryLabel: l10n.retryButton,
                  onRetry: controller.refreshOpportunities,
                ),
              )
            else if (items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyState(
                  title: l10n.emptyFeedTitle,
                  subtitle: l10n.emptyFeedSubtitle,
                  hasFilters: filter.hasActiveFilters,
                  resetLabel: l10n.resetFilters,
                  onReset: controller.resetFilters,
                ),
              )
            else ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                sliver: SliverList.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final opp = items[index];
                    return OpportunityCard(
                      opportunity: opp,
                      onStatusChanged: (nextStatus) =>
                          controller.updateOpportunityStatus(opp.id, nextStatus),
                      onDraftChanged: (nextDraft) =>
                          controller.updateReplyDraft(opp.id, nextDraft),
                    );
                  },
                ),
              ),
              if (hiddenLow > 0 && !filter.includeLowRelevance)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.filter_alt_outlined,
                            size: 18,
                            color: AppColors.inkMuted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${l10n.lowRelevanceHiddenNotice} ($hiddenLow)',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => controller.updateFilter(
                              filter.copyWith(includeLowRelevance: true),
                            ),
                            child: const Text('Показать'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ],
        ),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.title,
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String title;
  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: AppColors.dangerBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cloud_off_rounded,
                size: 32,
                color: AppColors.danger,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                height: 1.4,
                color: AppColors.inkSecondary,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(retryLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.subtitle,
    required this.hasFilters,
    required this.resetLabel,
    required this.onReset,
  });

  final String title;
  final String subtitle;
  final bool hasFilters;
  final String resetLabel;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.surfaceSubtle,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 32,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                height: 1.4,
                color: AppColors.inkSecondary,
              ),
            ),
            if (hasFilters) ...[
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: onReset,
                icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                label: Text(resetLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
