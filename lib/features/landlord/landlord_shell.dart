import 'package:material_ui/material_ui.dart';

import 'package:dormease/features/auth/auth_actions.dart';
import 'package:dormease/features/landlord/landlord_dashboard_screen.dart';
import 'package:dormease/features/landlord/manage_inquiries_screen.dart';
import 'package:dormease/features/landlord/manage_visits_screen.dart';
import 'package:dormease/features/profile/profile_screen.dart';

/// Landlord interface: Dashboard, Inquiries, Visits, Profile.
/// Shown instead of the tenant HomeScreen when the user's role is landlord.
class LandlordShell extends StatefulWidget {
  const LandlordShell({super.key});

  @override
  State<LandlordShell> createState() => _LandlordShellState();
}

class _LandlordShellState extends State<LandlordShell> {
  int _tab = 0;

  void _onProfileMenuTap(String title) {
    setState(() {
      switch (title) {
        case 'My Listings':
        case 'Statistics':
          _tab = 0;
        case 'Visit Requests':
          _tab = 2;
        default:
          break; // e.g. Personal Information is handled by ProfileScreen
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Tabs are rebuilt on switch so lists reload with fresh data.
      body: switch (_tab) {
        0 => const LandlordDashboardScreen(),
        1 => const ManageInquiriesScreen(),
        2 => const ManageVisitsScreen(),
        _ => ProfileScreen(
            userRole: ProfileUserRole.landlord,
            onMenuTap: _onProfileMenuTap,
            onLogout: () => signOutAndGoToLogin(context),
          ),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: Icon(Icons.chat_bubble_rounded),
            label: 'Inquiries',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_outlined),
            selectedIcon: Icon(Icons.event_rounded),
            label: 'Visits',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
