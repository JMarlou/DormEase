import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/features/dorm_details/reviews_section.dart';
import 'package:dormease/features/widgets/dorm_card.dart';
import 'package:dormease/providers/favorite_provider.dart';

/// Saved tab (body only, the bottom nav lives in HomeScreen).
class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  @override
  void initState() {
    super.initState();
    // Load after the first frame so listeners are not notified during build.
    WidgetsBinding.instance.addPostFrameCallback((_) => favoriteProvider.load());
  }

  // TODO: open Dorm Details instead once that screen exists.
  void _open(Dorm dorm) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ReviewsScreen(dorm: dorm)),
    );
  }

  void _unsave(Dorm dorm) {
    favoriteProvider.toggle(dorm);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${dorm.name} removed from saved'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => favoriteProvider.toggle(dorm),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: favoriteProvider,
      builder: (context, _) {
        final dorms = favoriteProvider.dorms;
        final count = favoriteProvider.count;

        return Column(
          children: [
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.green100, AppColors.background],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Saved',
                          style: AppText.display.copyWith(fontSize: 26)),
                      const SizedBox(height: 2),
                      Text(
                        count == 0
                            ? 'Dorms you like will show up here'
                            : count == 1
                                ? '1 dorm saved'
                                : '$count dorms saved',
                        style: AppText.bodyText,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.green900,
                onRefresh: favoriteProvider.load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    if (favoriteProvider.isLoading && dorms.isEmpty)
                      const _Skeleton()
                    else if (favoriteProvider.errorMessage != null &&
                        dorms.isEmpty)
                      _MessageState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Could not load your saved dorms',
                        message: 'Check your internet connection and try again.',
                        actionLabel: 'Try again',
                        onAction: favoriteProvider.load,
                      )
                    else if (dorms.isEmpty)
                      const _MessageState(
                        icon: Icons.favorite_border_rounded,
                        title: 'No saved dorms yet',
                        message: 'Tap the heart on a dorm to save it for later.',
                      )
                    else
                      for (final dorm in dorms)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: DormCard(
                            dorm: dorm,
                            isFavorite: true,
                            onFavorite: () => _unsave(dorm),
                            onTap: () => _open(dorm),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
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
            height: 104,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.green100.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
      ],
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 48),
      child: Column(
        children: [
          Icon(icon, size: 56, color: AppColors.green500),
          const SizedBox(height: 12),
          Text(title, style: AppText.cardTitle, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(message, style: AppText.bodyText, textAlign: TextAlign.center),
          if (actionLabel != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.green900,
                side: const BorderSide(color: AppColors.green300),
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}