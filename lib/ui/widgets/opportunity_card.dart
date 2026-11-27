import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_localizations.dart';
import '../../models/opportunity.dart';
import '../../theme/app_theme.dart';
import 'reply_draft_sheet.dart';

class OpportunityCard extends StatelessWidget {
  const OpportunityCard({
    super.key,
    required this.opportunity,
    required this.onStatusChanged,
    required this.onDraftChanged,
  });

  final Opportunity opportunity;
  final ValueChanged<OpportunityStatus> onStatusChanged;
  final ValueChanged<String> onDraftChanged;

  Future<void> _openPermalink(BuildContext context) async {
    final uri = Uri.tryParse(opportunity.permalink);
    if (uri == null) return;
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось открыть ссылку: ${opportunity.permalink}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _copyReply(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: opportunity.replyDraft));
    if (!context.mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.replyCopiedSnackbar),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openDraftEditor(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ReplyDraftSheet(
        opportunity: opportunity,
        onSaveDraft: onDraftChanged,
        onMarkReplied: () => onStatusChanged(OpportunityStatus.replied),
        onOpenOriginal: () => _openPermalink(context),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isSaved = opportunity.status == OpportunityStatus.saved;
    final isReplied = opportunity.status == OpportunityStatus.replied;
    final isDismissed = opportunity.status == OpportunityStatus.dismissed;

    final scoreColor = opportunity.matchScore >= 75
        ? AppColors.success
        : opportunity.matchScore >= 40
            ? AppColors.primary
            : AppColors.inkMuted;
    final scoreBg = opportunity.matchScore >= 75
        ? AppColors.successBg
        : opportunity.matchScore >= 40
            ? AppColors.primarySoft
            : AppColors.surfaceSubtle;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Верхняя строка: Демо-метка + тип возможности + оценка совпадения
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (opportunity.isDemo)
                  _Badge(
                    label: l10n.demoCardLabel,
                    bgColor: AppColors.demoAmberBg,
                    textColor: AppColors.demoAmberText,
                    icon: Icons.science_outlined,
                  ),
                _Badge(
                  label: l10n.intentTypeLabel(opportunity.intentType),
                  bgColor: AppColors.infoBg,
                  textColor: AppColors.info,
                ),
                _Badge(
                  label: '${opportunity.matchScore}${l10n.matchScoreSuffix}',
                  bgColor: scoreBg,
                  textColor: scoreColor,
                ),
                if (opportunity.status != OpportunityStatus.newItem)
                  _Badge(
                    label: l10n.statusLabel(opportunity.status),
                    bgColor: isReplied
                        ? AppColors.successBg
                        : isDismissed
                            ? AppColors.dangerBg
                            : AppColors.surfaceSubtle,
                    textColor: isReplied
                        ? AppColors.success
                        : isDismissed
                            ? AppColors.danger
                            : AppColors.inkSecondary,
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Автор, время и ссылка «Открыть в Threads»
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.surfaceSubtle,
                  child: Text(
                    opportunity.authorHandle
                        .replaceFirst('@', '')
                        .substring(0, 1)
                        .toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        opportunity.authorHandle,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        '${l10n.formatRelativeTime(opportunity.publishedAt)} · ${l10n.languageLabel(opportunity.language)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _openPermalink(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: Text(
                    l10n.openInThreads,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Текст поста
            Text(
              opportunity.postText,
              style: const TextStyle(
                fontSize: 15,
                height: 1.45,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 12),

            // Объяснение совпадения
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.radar_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: AppColors.inkSecondary,
                        ),
                        children: [
                          TextSpan(
                            text: '${l10n.whyMatches}: ',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          TextSpan(text: opportunity.matchReason),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Детали поста: город, бюджет, сроки (если нет — «Не указано»)
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _MetaItem(
                  icon: Icons.location_on_outlined,
                  label: l10n.cityLabel,
                  value: opportunity.location ?? l10n.notSpecified,
                  isMissing: opportunity.location == null,
                ),
                _MetaItem(
                  icon: Icons.payments_outlined,
                  label: l10n.budgetLabel,
                  value: opportunity.budget ?? l10n.notSpecified,
                  isMissing: opportunity.budget == null,
                ),
                _MetaItem(
                  icon: Icons.schedule_outlined,
                  label: l10n.timelineLabel,
                  value: opportunity.timeline ?? l10n.notSpecified,
                  isMissing: opportunity.timeline == null,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Блок черновика ответа (нажатие открывает редактор)
            Material(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => _openDraftEditor(context),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.edit_note_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              l10n.replyDraftLabel,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                          Text(
                            l10n.editDraftHint,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        opportunity.replyDraft,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Основные действия одной рукой
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _copyReply(context),
                    icon: const Icon(Icons.copy_rounded, size: 17),
                    label: Text(
                      l10n.actionCopyReply,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _openPermalink(context),
                  icon: const Icon(Icons.open_in_new_rounded, size: 17),
                  label: Text(l10n.actionOpenOriginal),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Быстрые статусные действия одной рукой
            Row(
              children: [
                Expanded(
                  child: _ActionPill(
                    icon: isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    label: isSaved ? l10n.actionSaved : l10n.actionSave,
                    isActive: isSaved,
                    activeColor: AppColors.primary,
                    onTap: () => onStatusChanged(
                      isSaved
                          ? OpportunityStatus.newItem
                          : OpportunityStatus.saved,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _ActionPill(
                    icon: isReplied
                        ? Icons.check_circle_rounded
                        : Icons.check_circle_outline_rounded,
                    label: l10n.actionReplied,
                    isActive: isReplied,
                    activeColor: AppColors.success,
                    onTap: () => onStatusChanged(
                      isReplied
                          ? OpportunityStatus.newItem
                          : OpportunityStatus.replied,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _ActionPill(
                    icon: Icons.not_interested_rounded,
                    label: l10n.actionDismiss,
                    isActive: isDismissed,
                    activeColor: AppColors.danger,
                    onTap: () => onStatusChanged(
                      isDismissed
                          ? OpportunityStatus.newItem
                          : OpportunityStatus.dismissed,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.bgColor,
    required this.textColor,
    this.icon,
  });

  final String label;
  final Color bgColor;
  final Color textColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.isMissing,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isMissing;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.inkMuted),
        const SizedBox(width: 4),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.inkMuted,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isMissing ? FontWeight.w400 : FontWeight.w600,
            color: isMissing ? AppColors.inkMuted : AppColors.ink,
          ),
        ),
      ],
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isActive
          ? activeColor.withValues(alpha: 0.12)
          : AppColors.surfaceSubtle,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isActive ? activeColor : AppColors.inkSecondary,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isActive ? activeColor : AppColors.inkSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
