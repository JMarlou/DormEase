import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/models/notification_model.dart';
import 'package:dormease/features/favorites/saved_screen.dart';
import 'package:dormease/features/inquiries/inquiries_screen.dart';
import 'package:dormease/features/notifications/notifications_screen.dart';
import 'package:dormease/features/widgets/bottom_nav_bar.dart';
import 'package:dormease/features/widgets/dorm_card.dart';
import 'package:dormease/features/widgets/dormease_logo.dart';
import 'package:dormease/providers/dorm_provider.dart';
import 'package:dormease/providers/favorite_provider.dart';
import 'package:dormease/providers/inquiry_provider.dart';
import 'package:dormease/providers/notification_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _categories = [
    'All',
    'Dormitory',
    'Boarding House',
    'Bedspace',
    'Shared',
    'Single',
  ];
  static const _budgets = [
    'Under ₱2,000',
    '₱2,000 – ₱3,500',
    '₱3,500+',
  ];

  int _tab = 0;
  int _category = 0;
  int? _budget;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      dormProvider.load();
      favoriteProvider.load();
      notificationProvider.load();
    });
  }

  List<Dorm> get _filtered {
    final cat = _categories[_category];

    return dormProvider.dorms.where((d) {
      final okCategory = cat == 'All' ||
          d.category == cat ||
          d.rooms.any((room) => room.roomType == cat);

      final okBudget = _budget == null ||
          d.rooms.any((room) {
            final price = room.monthlyPrice;

            return switch (_budget) {
              0 => price < 2000,
              1 => price >= 2000 && price <= 3500,
              _ => price > 3500,
            };
          });

      return okCategory && okBudget;
    }).toList();
  }


  void _soon(String what) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$what is coming soon')));
  }

  void _openNotifications() {
    openNotifications(
      context,
      onOpen: (category) => setState(
        () => _tab = switch (category) {
          NotificationCategory.listings => 1,
          NotificationCategory.inquiries ||
          NotificationCategory.visits =>
            3,
          NotificationCategory.general => 0,
        },
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: switch (_tab) {
        0 => ListenableBuilder(
            listenable: Listenable.merge([dormProvider, favoriteProvider]),
            builder: (context, _) => _buildHome(),
          ),
        1 => const _ComingSoon(title: 'Explore'),
        2 => const SavedScreen(),
        3 => const InquiriesScreen(),
        _ => const _ComingSoon(title: 'Profile'),
      },
      bottomNavigationBar: ListenableBuilder(
        listenable: inquiryProvider,
        builder: (context, _) => DormEaseBottomNav(
          currentIndex: _tab,
          onTap: (i) => setState(() => _tab = i),
          inquiriesBadge: inquiryProvider.unreadCount,
        ),
      ),
    );
  }

  Widget _buildHome() {
    final dorms = _filtered;
    final popular = [...dorms]..sort((a, b) => b.rating.compareTo(a.rating));
    final nearby = [...dorms]
      ..sort((a, b) => a.distanceM.compareTo(b.distanceM));

    return RefreshIndicator(
      color: AppColors.green900,
      onRefresh: () async {
        await Future.wait([
          dormProvider.load(),
          favoriteProvider.load(),
        ]);
      },
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _buildHeader(),
          const SizedBox(height: 16),
          _buildCategoryChips(),
          const SizedBox(height: 16),
          _buildVisitCard(),
          const SizedBox(height: 16),
          _buildHeroBanner(),
          const SizedBox(height: 20),
          _buildQuickActions(),
          const SizedBox(height: 20),
          _buildBudgetChips(),
          const SizedBox(height: 24),
          if (dormProvider.isLoading && dormProvider.dorms.isEmpty)
            _buildLoading()
          else if (dormProvider.errorMessage != null &&
              dormProvider.dorms.isEmpty)
            _buildError()
          else if (dorms.isEmpty)
            _buildEmptyState()
          else ...[
            _SectionHeader(
              title: 'Popular near you',
              action: 'See all',
              onAction: () => setState(() => _tab = 1),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 300,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                itemCount: popular.length > 4 ? 4 : popular.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, i) => FeaturedDormCard(
                  dorm: popular[i],
                  isFavorite: favoriteProvider.isFavorite(popular[i].id),
                  onFavorite: () => favoriteProvider.toggle(popular[i]),
                  onTap: () => _soon('Dorm details'),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _buildMapPreview(),
            const SizedBox(height: 24),
            _SectionHeader(
              title: 'Nearby listings',
              action: 'See all',
              onAction: () => setState(() => _tab = 1),
            ),
            const SizedBox(height: 12),
            for (final d in nearby)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: DormCard(
                  dorm: d,
                  isFavorite: favoriteProvider.isFavorite(d.id),
                  onFavorite: () => favoriteProvider.toggle(d),
                  onTap: () => _soon('Dorm details'),
                ),
              ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const DormEaseLogo(height: 34),
                  const Spacer(),
                  ListenableBuilder(
                    listenable: notificationProvider,
                    builder: (context, _) => _BellButton(
                      count: notificationProvider.unreadCount,
                      onTap: _openNotifications,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Hello, Niela!', style: AppText.display),
              const SizedBox(height: 4),
              const Text('Find a place that fits your student life.',
                  style: AppText.bodyText),
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.location_on_outlined,
                        size: 14, color: AppColors.green900),
                    SizedBox(width: 4),
                    Text('Near BatStateU Alangilan', style: AppText.label),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => setState(() => _tab = 1),
                child: Container(
                  height: 54,
                  padding: const EdgeInsets.only(left: 16, right: 7),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: softShadow,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded,
                          color: AppColors.textSecondary),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Search dorms, boarding houses…',
                          style: AppText.bodyText,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.green900,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.tune_rounded,
                            color: Colors.white, size: 20),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Category chips ----------
  Widget _buildCategoryChips() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) => _ChoicePill(
          label: _categories[i],
          selected: _category == i,
          onTap: () => setState(() => _category = i),
        ),
      ),
    );
  }

  // ---------- Upcoming visit (sample card for now) ----------
  Widget _buildVisitCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: softShadow,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _soon('Visit details'),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppColors.green100,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.calendar_month_rounded,
                        color: AppColors.green900),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Visit confirmed',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.available,
                            )),
                        SizedBox(height: 2),
                        Text('Mabini House · Sat, Nov 29 · 10:00 AM',
                            style: AppText.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      color: AppColors.textSecondary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------- Hero banner ----------
  Widget _buildHeroBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          height: 150,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.green900, AppColors.green700],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                bottom: -30,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                right: 20,
                top: 20,
                child: Icon(Icons.apartment_rounded,
                    size: 64, color: Colors.white.withValues(alpha: 0.25)),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Closer to campus.\nMore room for you.',
                      style: TextStyle(
                        fontFamily: AppText.heading,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                        color: Colors.white,
                      ),
                    ),
                    FilledButton(
                      onPressed: () => setState(() => _tab = 1),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.green100,
                        foregroundColor: AppColors.green900,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Browse nearby dorms', style: AppText.button),
                          SizedBox(width: 6),
                          Icon(Icons.arrow_forward_rounded, size: 16),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Quick actions ----------
  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _QuickAction(
            icon: Icons.near_me_outlined,
            label: 'Near me',
            onTap: () => setState(() => _tab = 1),
          ),
          _QuickAction(
            icon: Icons.map_outlined,
            label: 'Map',
            onTap: () => _soon('Map'),
          ),
          _QuickAction(
            icon: Icons.favorite_border_rounded,
            label: 'Saved',
            onTap: () => setState(() => _tab = 2),
          ),
          _QuickAction(
            icon: Icons.calendar_month_outlined,
            label: 'My visits',
            onTap: () => _soon('My visits'),
          ),
        ],
      ),
    );
  }

  // ---------- Budget chips ----------
  Widget _buildBudgetChips() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Text('Your monthly budget', style: AppText.cardTitle),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: _budgets.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) => _ChoicePill(
              label: _budgets[i],
              selected: _budget == i,
              onTap: () => setState(() => _budget = _budget == i ? null : i),
            ),
          ),
        ),
      ],
    );
  }

  // ---------- Mini map preview ----------
  Widget _buildMapPreview() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        onTap: () => _soon('Map'),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Container(
            height: 150,
            color: AppColors.green100,
            child: Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: _MapPainter())),
                const Positioned(left: 28, top: 28, child: _PricePin('₱3,000')),
                const Positioned(left: 150, top: 62, child: _PricePin('₱3,500')),
                const Positioned(right: 28, top: 22, child: _PricePin('₱4,000')),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.green900,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('View on map',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            )),
                        SizedBox(width: 6),
                        Icon(Icons.arrow_forward_rounded,
                            size: 14, color: Colors.white),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- Loading skeleton ----------
  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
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
      ),
    );
  }

  // ---------- Error state ----------
  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded,
              size: 56, color: AppColors.green500),
          const SizedBox(height: 12),
          const Text('Could not load dorms',
              style: AppText.cardTitle, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          const Text('Check your internet connection and try again.',
              style: AppText.bodyText, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: dormProvider.load,
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  // ---------- Empty state ----------
  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Column(
        children: [
          const Icon(Icons.search_off_rounded,
              size: 56, color: AppColors.green500),
          const SizedBox(height: 12),
          const Text('No dorms match your filters',
              style: AppText.cardTitle, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          const Text('Try another category or budget.',
              style: AppText.bodyText, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => setState(() {
              _category = 0;
              _budget = null;
            }),
            child: const Text('Reset filters'),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// Small private widgets used only by the Home screen
// =====================================================================

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(child: Text(title, style: AppText.sectionTitle)),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              child: Text(
                action!,
                style: AppText.button.copyWith(color: AppColors.green700),
              ),
            ),
        ],
      ),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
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
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16),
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

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppColors.green100,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.green900),
            ),
            const SizedBox(height: 8),
            Text(label, style: AppText.label),
          ],
        ),
      ),
    );
  }
}

class _BellButton extends StatelessWidget {
  const _BellButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.notifications_none_rounded,
                color: AppColors.green900),
          ),
          if (count > 0)
            Positioned(
              top: 2,
              right: 0,
              child: Container(
                constraints:
                    const BoxConstraints(minWidth: 18, minHeight: 18),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.heart,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PricePin extends StatelessWidget {
  const _PricePin(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        boxShadow: softShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.location_on_rounded,
              size: 14, color: AppColors.green700),
          const SizedBox(width: 2),
          Text(text, style: AppText.label),
        ],
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    final thin = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(0, size.height * 0.7),
      Offset(size.width, size.height * 0.35),
      road,
    );
    canvas.drawLine(
      Offset(size.width * 0.3, 0),
      Offset(size.width * 0.5, size.height),
      thin,
    );
    canvas.drawLine(
      Offset(size.width * 0.78, 0),
      Offset(size.width * 0.7, size.height),
      thin,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ComingSoon extends StatelessWidget {
  const _ComingSoon({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.construction_rounded,
                size: 48, color: AppColors.green500),
            const SizedBox(height: 12),
            Text('$title screen', style: AppText.cardTitle),
            const SizedBox(height: 4),
            const Text('Coming soon', style: AppText.bodyText),
          ],
        ),
      ),
    );
  }
}
