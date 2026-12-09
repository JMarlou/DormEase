import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/features/widgets/dorm_summary_card.dart';
import 'package:dormease/providers/inquiry_provider.dart';

class SendInquiryScreen extends StatefulWidget {
  const SendInquiryScreen({super.key, required this.dorm});

  final Dorm dorm;

  @override
  State<SendInquiryScreen> createState() => _SendInquiryScreenState();
}

class _SendInquiryScreenState extends State<SendInquiryScreen> {
  /// Subject chip -> starter message
  static const Map<String, String> _starters = {
    'Room availability': 'Hi! Is a room still available for next semester?',
    'Price': 'Hi! Is the monthly rate negotiable?',
    'House rules': 'Hi! Could you tell me more about the house rules?',
    'Amenities': 'Hi! What amenities are included in the rent?',
    'Other': '',
  };
  static const int _maxLength = 300;
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  late final TextEditingController _emailController;
  late final TextEditingController _messageController;
  String _subject = 'Room availability';
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: 'niela@student.edu.ph')
      ..addListener(_refresh);
    _messageController = TextEditingController(text: _starters[_subject])
      ..addListener(_refresh);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  bool get _emailValid => _emailPattern.hasMatch(_emailController.text.trim());
  bool get _messageValid => _messageController.text.trim().length >= 10;
  bool get _canSend => _emailValid && _messageValid && !_sending;

  void _selectSubject(String subject) {
    final current = _messageController.text.trim();
    final wasStarter = current.isEmpty || current == _starters[_subject];
    setState(() => _subject = subject);
    if (wasStarter) {
      final starter = _starters[subject] ?? '';
      _messageController.value = TextEditingValue(
        text: starter,
        selection: TextSelection.collapsed(offset: starter.length),
      );
    }
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();

    setState(() => _sending = true);

    try {
      final inquiry = await inquiryProvider.add(
        dorm: widget.dorm,
        subject: _subject,
        message: _messageController.text.trim(),
      );

      if (!mounted) return;

      setState(() => _sending = false);

      await _showSuccess(savedLocally: inquiry.id.startsWith('local_'));

      if (!mounted) return;

      Navigator.of(context).pop();
    } catch (error, stackTrace) {
      debugPrint('Send inquiry failed: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() => _sending = false);

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Unable to send your inquiry. Please try again.'),
          ),
        );
    }
  }

  Future<void> _showSuccess({required bool savedLocally}) {
    return showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.availableBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  savedLocally
                      ? Icons.info_outline_rounded
                      : Icons.check_rounded,
                  size: 34,
                  color: AppColors.available,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                savedLocally ? 'Saved locally' : 'Inquiry sent',
                style: AppText.sectionTitle,
              ),
              const SizedBox(height: 6),
              Text(
                savedLocally
                    ? 'Your inquiry is available on this device for this session. '
                          'It was not saved to Supabase, so it may not remain '
                          'after the app restarts.'
                    : '${widget.dorm.ownerName} will reply in your Inquiries. '
                          'Replies show up there, not in a live chat.',
                textAlign: TextAlign.center,
                style: AppText.bodyText,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.green900,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('View inquiries', style: AppText.button),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration({
    required String label,
    IconData? icon,
    String? hint,
    String? errorText,
  }) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color),
    );

    return InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: errorText,
      alignLabelWithHint: true,
      prefixIcon: icon == null ? null : Icon(icon, color: AppColors.green900),
      filled: true,
      fillColor: Colors.white,
      enabledBorder: border(AppColors.green300),
      focusedBorder: border(AppColors.green900),
      errorBorder: border(AppColors.fullyOccupied),
      focusedErrorBorder: border(AppColors.fullyOccupied),
      labelStyle: AppText.bodyText,
      floatingLabelStyle: const TextStyle(
        color: AppColors.green900,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dorm = widget.dorm;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.green900,
        title: Text(
          'Send inquiry',
          style: AppText.cardTitle.copyWith(fontSize: 18),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DormSummaryCard(dorm: dorm),
                  const SizedBox(height: 24),
                  Text(
                    'TO ${dorm.ownerName.toUpperCase()}',
                    style: AppText.label.copyWith(
                      color: AppColors.green700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Ask before you decide',
                    style: AppText.display.copyWith(fontSize: 24),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Send a one-time inquiry. This is not a live chat.',
                    style: AppText.bodyText,
                  ),
                  const SizedBox(height: 20),
                  const Text('What is it about?', style: AppText.cardTitle),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in _starters.keys)
                        _SubjectPill(
                          label: s,
                          selected: _subject == s,
                          onTap: () => _selectSubject(s),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _decoration(
                      label: 'Your email',
                      icon: Icons.mail_outline_rounded,
                      errorText:
                          _emailController.text.isNotEmpty && !_emailValid
                          ? 'Enter a valid email'
                          : null,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _messageController,
                    maxLength: _maxLength,
                    minLines: 4,
                    maxLines: 6,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _decoration(
                      label: 'Your message',
                      hint: 'Write your question here',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'The owner\u2019s reply will appear in Inquiries.',
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 12,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _canSend ? _send : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.green900,
                    disabledBackgroundColor: AppColors.green100,
                    disabledForegroundColor: AppColors.green700,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _sending
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.green900,
                          ),
                        )
                      : const Text('Send inquiry', style: AppText.button),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubjectPill extends StatelessWidget {
  const _SubjectPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.green900 : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.green900 : AppColors.green300,
          ),
        ),
        child: Text(
          label,
          style: AppText.label.copyWith(
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.green900,
          ),
        ),
      ),
    );
  }
}
