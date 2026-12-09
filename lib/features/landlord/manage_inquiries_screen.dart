import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/inquiry_model.dart';
import 'package:dormease/features/widgets/status_chip.dart';
import 'package:dormease/services/owner_inquiry_service.dart';

class ManageInquiriesScreen extends StatefulWidget {
  const ManageInquiriesScreen({super.key});

  @override
  State<ManageInquiriesScreen> createState() => _ManageInquiriesScreenState();
}

class _ManageInquiriesScreenState extends State<ManageInquiriesScreen> {
  final _service = OwnerInquiryService();
  final Map<String, TextEditingController> _replies = {};
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;
  String? _sendingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _replies.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await _service.fetchForMyDorms();
      if (!mounted) return;
      setState(() {
        _items = rows;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _send(String id) async {
    final text = _replies[id]?.text.trim() ?? '';
    if (text.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sendingId = id);
    try {
      await _service.reply(id, text);
      await _load();
      messenger.showSnackBar(const SnackBar(content: Text('Reply sent.')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Failed: $e')));
    }
    if (mounted) setState(() => _sendingId = null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Inquiries', style: AppText.sectionTitle),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.green900,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (_error != null)
                    Text(_error!,
                        style: AppText.caption
                            .copyWith(color: AppColors.fullyOccupied)),
                  if (_items.isEmpty && _error == null)
                    const Padding(
                      padding: EdgeInsets.only(top: 48),
                      child: Center(
                        child: Text('No inquiries yet.',
                            style: AppText.bodyText),
                      ),
                    ),
                  for (final q in _items) _card(q),
                ],
              ),
      ),
    );
  }

  Widget _card(Map<String, dynamic> q) {
    final id = q['id'] as String;
    final status = InquiryStatus.values.firstWhere(
        (s) => s.name == q['status'],
        orElse: () => InquiryStatus.awaiting);
    final reply = q['reply'] as String?;
    final student = (q['student_name'] as String?) ?? 'Student';
    final controller = _replies.putIfAbsent(id, TextEditingController.new);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.green100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  (q['dorm']?['name'] as String?) ?? 'Dorm',
                  style: AppText.cardTitle,
                ),
              ),
              inquiryStatusChip(status),
            ],
          ),
          const SizedBox(height: 2),
          Text(student, style: AppText.caption),
          const SizedBox(height: 4),
          Text(q['subject'] as String? ?? '', style: AppText.label),
          const SizedBox(height: 4),
          Text(q['message'] as String? ?? '', style: AppText.bodyText),
          const SizedBox(height: 10),
          if (reply != null && reply.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.green100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(reply, style: AppText.bodyText),
            )
          else ...[
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Write your reply…',
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.green100),
                ),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _sendingId == id ? null : () => _send(id),
              child: Text(_sendingId == id ? 'Sending…' : 'Send reply'),
            ),
          ],
        ],
      ),
    );
  }
}