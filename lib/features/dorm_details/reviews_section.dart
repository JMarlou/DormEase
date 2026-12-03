import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/models/review_model.dart';
import 'package:dormease/core/utils/helpers.dart';
import 'package:dormease/features/widgets/confirm_dialog.dart';
import 'package:dormease/features/widgets/dorm_card.dart';
import 'package:dormease/features/widgets/dorm_summary_card.dart';
import 'package:dormease/providers/review_provider.dart';

/// Full-screen reviews for a dorm (used by the Saved tab for now).
class ReviewsScreen extends StatelessWidget {
  const ReviewsScreen({super.key, required this.dorm});

  final Dorm dorm;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.green900,
        title: Text('Reviews', style: AppText.cardTitle.copyWith(fontSize: 18)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          DormSummaryCard(dorm: dorm),
          const SizedBox(height: 24),
          ReviewsSection(dorm: dorm),
        ],
      ),
    );
  }
}

/// Reviews list + rating summary + write/edit button.
/// Not scrollable on its own, so the Dorm Details screen can put it in a tab.
class ReviewsSection extends StatefulWidget {
  const ReviewsSection({super.key, required this.dorm});

  final Dorm dorm;

  @override
  State<ReviewsSection> createState() => _ReviewsSectionState();
}

class _ReviewsSectionState extends State<ReviewsSection> {
  @override
  void initState() {
    super.initState();
    // Load after the first frame so listeners are not notified during build.
    WidgetsBinding.instance
        .addPostFrameCallback((_) => reviewProvider.load(widget.dorm.id));
  }

  Future<void> _openEditor(Review? existing) async {
    final message = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ReviewEditor(dorm: widget.dorm, existing: existing),
    );
    if (message == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: reviewProvider,
      builder: (context, _) {
        final id = widget.dorm.id;
        final loaded = reviewProvider.hasLoaded(id);
        final error = reviewProvider.errorFor(id);

        if (!loaded && error != null) {
          return _ErrorState(onRetry: () => reviewProvider.load(id));
        }
        if (!loaded) return const _Skeleton();

        final reviews = reviewProvider.reviewsFor(id);
        final mine = reviewProvider.mine(id);
        final average = reviewProvider.averageFor(id);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Reviews', style: AppText.sectionTitle),
            const SizedBox(height: 12),
            _Summary(reviews: reviews, average: average),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _openEditor(mine),
                icon: Icon(
                  mine == null
                      ? Icons.rate_review_outlined
                      : Icons.edit_outlined,
                  size: 18,
                ),
                label: Text(
                  mine == null ? 'Write a review' : 'Edit your review',
                  style: AppText.button,
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.green900,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (reviews.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: softShadow,
                ),
                child: const Text(
                  'No reviews yet. Be the first to share your experience.',
                  style: AppText.bodyText,
                  textAlign: TextAlign.center,
                ),
              )
            else
              for (final r in reviews)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ReviewCard(review: r),
                ),
          ],
        );
      },
    );
  }
}

// =====================================================================
// Private widgets
// =====================================================================

class _StarRow extends StatelessWidget {
  const _StarRow({required this.rating, this.size = 16});

  final int rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size,
            color: AppColors.star,
          ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.reviews, required this.average});

  final List<Review> reviews;
  final double average;

  @override
  Widget build(BuildContext context) {
    final total = reviews.length;
    final counts = {
      for (var s = 1; s <= 5; s++) s: reviews.where((r) => r.rating == s).length,
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: softShadow,
      ),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                total == 0 ? '–' : average.toStringAsFixed(1),
                style: const TextStyle(
                  fontFamily: AppText.heading,
                  fontSize: 34,
                  fontWeight: FontWeight.w600,
                  color: AppColors.green900,
                ),
              ),
              _StarRow(rating: average.round()),
              const SizedBox(height: 4),
              Text(
                total == 1 ? '1 review' : '$total reviews',
                style: AppText.caption,
              ),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              children: [
                for (var s = 5; s >= 1; s--)
                  _Bar(star: s, count: counts[s] ?? 0, total: total),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.star, required this.count, required this.total});

  final int star;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final fraction = total == 0 ? 0.0 : count / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(width: 12, child: Text('$star', style: AppText.caption)),
          const Icon(Icons.star_rounded, size: 12, color: AppColors.star),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 6,
                backgroundColor: AppColors.green100,
                color: AppColors.green700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 20,
            child: Text('$count',
                style: AppText.caption, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    final initial = review.reviewerName.isEmpty
        ? '?'
        : review.reviewerName.substring(0, 1).toUpperCase();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: review.isMine
            ? AppColors.green100.withValues(alpha: 0.45)
            : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: review.isMine ? Border.all(color: AppColors.green300) : null,
        boxShadow: review.isMine ? null : softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.green100,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.green900,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            review.reviewerName,
                            style: AppText.cardTitle.copyWith(fontSize: 14),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (review.isMine) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.green900,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'You',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(relativeDay(review.createdAt), style: AppText.caption),
                  ],
                ),
              ),
              _StarRow(rating: review.rating, size: 15),
            ],
          ),
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              review.comment,
              style: AppText.bodyText.copyWith(
                color: AppColors.textPrimary,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < 3; i++)
          Container(
            height: 84,
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: AppColors.green100.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded,
              size: 48, color: AppColors.green500),
          const SizedBox(height: 10),
          const Text('Could not load reviews',
              style: AppText.cardTitle, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onRetry,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.green900,
              side: const BorderSide(color: AppColors.green300),
            ),
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

class _ReviewEditor extends StatefulWidget {
  const _ReviewEditor({required this.dorm, this.existing});

  final Dorm dorm;
  final Review? existing;

  @override
  State<_ReviewEditor> createState() => _ReviewEditorState();
}

class _ReviewEditorState extends State<_ReviewEditor> {
  late int _rating = widget.existing?.rating ?? 0;
  late final TextEditingController _controller =
      TextEditingController(text: widget.existing?.comment ?? '');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await reviewProvider.saveMine(
      dorm: widget.dorm,
      rating: _rating,
      comment: _controller.text.trim(),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context)
          .pop(widget.existing == null ? 'Review posted' : 'Review updated');
    } else {
      setState(() {
        _busy = false;
        _error = 'Could not save your review. Make sure you are logged in as a student.';
      });
    }
  }

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete your review?',
      message: 'Your review of ${widget.dorm.name} will be removed.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await reviewProvider.deleteMine(widget.dorm);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop('Review deleted');
    } else {
      setState(() {
        _busy = false;
        _error = 'Could not delete your review. Please try again.';
      });
    }
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color),
      );

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(editing ? 'Edit your review' : 'Write a review',
                style: AppText.sectionTitle),
            const SizedBox(height: 4),
            Text(widget.dorm.name, style: AppText.bodyText),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  GestureDetector(
                    onTap: _busy ? null : () => setState(() => _rating = i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                        i <= _rating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 40,
                        color: AppColors.star,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              enabled: !_busy,
              maxLength: 300,
              minLines: 3,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Your experience (optional)',
                alignLabelWithHint: true,
                filled: true,
                fillColor: Colors.white,
                enabledBorder: _border(AppColors.green300),
                focusedBorder: _border(AppColors.green900),
                labelStyle: AppText.bodyText,
                floatingLabelStyle: const TextStyle(
                  color: AppColors.green900,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 4),
              Text(_error!,
                  style: const TextStyle(
                      color: AppColors.fullyOccupied, fontSize: 12)),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _rating > 0 && !_busy ? _save : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.green900,
                  disabledBackgroundColor: AppColors.green100,
                  disabledForegroundColor: AppColors.green700,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.green900,
                        ),
                      )
                    : Text(editing ? 'Save changes' : 'Post review',
                        style: AppText.button),
              ),
            ),
            if (editing)
              Center(
                child: TextButton(
                  onPressed: _busy ? null : _delete,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.fullyOccupied,
                  ),
                  child: const Text('Delete my review'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}