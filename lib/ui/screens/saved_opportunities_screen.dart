import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/demo_banner.dart';
import '../widgets/opportunity_card.dart';
import 'demo_mode_screen.dart';

class SavedOpportunitiesScreen extends StatelessWidget {
  const SavedOpportunitiesScreen({
    super.key,
    required this.controller,
  });

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final saved = controller.savedOpportunities;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navSaved),
      ),
      body: saved.isEmpty
          ? Center(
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
                        Icons.bookmark_border_rounded,
                        size: 32,
                        color: AppColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.emptySavedTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.emptySavedSubtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: saved.length + (controller.isDemoMode ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (controller.isDemoMode && index == 0) {
                  return DemoBanner(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const DemoModeScreen(),
                      ),
                    ),
                  );
                }
                final opp = saved[controller.isDemoMode ? index - 1 : index];
                return OpportunityCard(
                  opportunity: opp,
                  onStatusChanged: (nextStatus) =>
                      controller.updateOpportunityStatus(opp.id, nextStatus),
                  onDraftChanged: (nextDraft) =>
                      controller.updateReplyDraft(opp.id, nextDraft),
                );
              },
            ),
    );
  }
}
