import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dormease/features/visits/book_visit_screen.dart';
import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/inquiry_model.dart';
import 'package:dormease/core/utils/helpers.dart';
import 'package:dormease/features/widgets/confirm_dialog.dart';
import 'package:dormease/features/widgets/dorm_card.dart';
import 'package:dormease/features/widgets/dorm_summary_card.dart';
import 'package:dormease/features/widgets/status_chip.dart';
import 'package:dormease/providers/inquiry_provider.dart';

class InquiryDetailScreen extends StatelessWidget {
  const InquiryDetailScreen({super.key, required this.inquiry});

  final Inquiry inquiry;

  void _snack(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete inquiry?',
      message: 'This removes your inquiry to ${inquiry.dorm.name}.',
      confirmLabel: 'Delete',
    );
    if (!ok || !context.mounted) return;
    await inquiryProvider.delete(inquiry.id);

    if (!context.mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _copyNumber(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: inquiry.dorm.ownerPhone));
    if (!context.mounted) return;
    _snack(context, 'Number copied');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.green900,
        title: Text('Inquiry', style: AppText.cardTitle.copyWith(fontSize: 18)),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) {
              if (value == 'delete') _delete(context);
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'delete',
                child: Text('Delete inquiry'),
              ),
            ],
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: inquiryProvider,
        builder: (context, _) {
          // Always use the latest inquiry instance from the provider.
          final currentInquiry = inquiryProvider.inquiries
              .where((item) => item.id == inquiry.id)
              .firstOrNull;

          if (currentInquiry == null) {
            return const Center(
              child: Text('This inquiry is no longer available.'),
            );
          }

          final reply = currentInquiry.reply;
          final maxBubble = MediaQuery.sizeOf(context).width * 0.8;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              DormSummaryCard(dorm: currentInquiry.dorm),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Expanded(
                    child: Text('Your inquiry', style: AppText.sectionTitle),
                  ),
                  inquiryStatusChip(currentInquiry.status),
                ],
              ),
              const SizedBox(height: 16),

              // ----- Sent message -----
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'You · ${relativeDay(currentInquiry.createdAt)}',
                  style: AppText.caption,
                ),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  constraints: BoxConstraints(maxWidth: maxBubble),
                  padding: const EdgeInsets.all(14),
                  decoration: const BoxDecoration(
                    color: AppColors.green900,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currentInquiry.subject,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.75),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        currentInquiry.message,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ----- Owner reply or waiting card -----
              if (reply != null && reply.isNotEmpty) ...[
                Text(
                  '${currentInquiry.ownerName} · '
                  '${relativeDay(currentInquiry.repliedAt ?? currentInquiry.createdAt)}',
                  style: AppText.caption,
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    constraints: BoxConstraints(maxWidth: maxBubble),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: softShadow,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                        bottomLeft: Radius.circular(4),
                        bottomRight: Radius.circular(16),
                      ),
                    ),
                    child: Text(
                      reply,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ] else
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.almostFullBg.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        color: AppColors.almostFull,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Waiting for ${currentInquiry.ownerName}',
                              style: AppText.cardTitle.copyWith(fontSize: 14),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'You will get a notification when they reply.',
                              style: AppText.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              if (kDebugMode && reply == null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () =>
                        inquiryProvider.simulateReply(currentInquiry.id),
                    child: const Text('Demo: simulate owner reply'),
                  ),
                ),

              const SizedBox(height: 12),
              const Text(
                'Inquiries are request-and-response updates, not live chat.',
                style: AppText.caption,
              ),
              const SizedBox(height: 24),

              // ----- Owner contact -----
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: softShadow,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: AppColors.green100,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person_rounded,
                            color: AppColors.green900,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                currentInquiry.ownerName,
                                style: AppText.cardTitle,
                              ),
                              Text(
                                currentInquiry.dorm.ownerPhone,
                                style: AppText.caption,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _copyNumber(context),
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            label: const Text('Copy number'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.green900,
                              side: const BorderSide(color: AppColors.green300),
                              minimumSize: const Size.fromHeight(46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    BookVisitScreen(dorm: currentInquiry.dorm),
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.green900,
                              minimumSize: const Size.fromHeight(46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Book a visit'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
