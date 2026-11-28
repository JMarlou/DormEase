import 'package:material_ui/material_ui.dart';

class DormEaseBottomNav extends StatelessWidget {
  const DormEaseBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.inquiriesBadge = 0,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final int inquiriesBadge;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: currentIndex,
      onDestinationSelected: onTap,
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Home',
        ),
        const NavigationDestination(
          icon: Icon(Icons.search_rounded),
          selectedIcon: Icon(Icons.search_rounded),
          label: 'Explore',
        ),
        const NavigationDestination(
          icon: Icon(Icons.favorite_border_rounded),
          selectedIcon: Icon(Icons.favorite_rounded),
          label: 'Saved',
        ),
        NavigationDestination(
          icon: Badge(
            isLabelVisible: inquiriesBadge > 0,
            label: Text('$inquiriesBadge'),
            child: const Icon(Icons.chat_bubble_outline_rounded),
          ),
          selectedIcon: const Icon(Icons.chat_bubble_rounded),
          label: 'Inquiries',
        ),
        const NavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Profile',
        ),
      ],
    );
  }
}