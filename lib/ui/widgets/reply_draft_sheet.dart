import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';
import '../../models/opportunity.dart';
import '../../theme/app_theme.dart';

class ReplyDraftSheet extends StatefulWidget {
  const ReplyDraftSheet({
    super.key,
    required this.opportunity,
    required this.onSaveDraft,
    required this.onMarkReplied,
    required this.onOpenOriginal,
  });

  final Opportunity opportunity;
  final ValueChanged<String> onSaveDraft;
  final VoidCallback onMarkReplied;
  final VoidCallback onOpenOriginal;

  @override
  State<ReplyDraftSheet> createState() => _ReplyDraftSheetState();
}

class _ReplyDraftSheetState extends State<ReplyDraftSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.opportunity.replyDraft);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _copyAndNotify() async {
    final text = _controller.text.trim();
    widget.onSaveDraft(text);
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.replyCopiedSnackbar),
        behavior: SnackBarBehavior.floating,
      ),
    );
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
                children: [
                  Expanded(
                    child: Text(
                      l10n.replyDraftLabel,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  if (widget.opportunity.isDemo)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.demoAmberBg,
                        borderRadius: BorderRadius.circular(8),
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
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${widget.opportunity.authorHandle}: ${widget.opportunity.postText}',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.inkSecondary,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _controller,
                maxLines: 5,
                minLines: 4,
                onChanged: widget.onSaveDraft,
                decoration: InputDecoration(
                  hintText: l10n.editDraftHint,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.verified_user_outlined,
                    size: 16,
                    color: AppColors.inkMuted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.manualSendNotice,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _copyAndNotify,
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: Text(l10n.actionCopyReply),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        widget.onSaveDraft(_controller.text.trim());
                        widget.onOpenOriginal();
                      },
                      icon: const Icon(Icons.open_in_new_rounded, size: 17),
                      label: Text(l10n.actionOpenOriginal),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        widget.onSaveDraft(_controller.text.trim());
                        widget.onMarkReplied();
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.check_circle_outline, size: 17),
                      label: Text(l10n.actionReplied),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
