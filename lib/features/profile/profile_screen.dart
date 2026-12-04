
import 'package:material_ui/material_ui.dart';
import 'personal_information_screen.dart';

enum ProfileUserRole {
  student,
  landlord,
}

class ProfileScreen extends StatelessWidget {
  final ProfileUserRole userRole;
  final String fullName;
  final String email;

  final ValueChanged<String>? onMenuTap;
  final VoidCallback? onLogout;

  const ProfileScreen({
    super.key,
    required this.userRole,
    this.fullName = 'Your Name',
    this.email = 'your.email@example.com',
    this.onMenuTap,
    this.onLogout,
  });

  static const Color backgroundColor = Color(0xFFF5F7F3);
  static const Color primaryGreen = Color(0xFF405640);
  static const Color lightGreen = Color(0xFFE5EEE1);

  bool get isStudent => userRole == ProfileUserRole.student;

  List<Map<String, dynamic>> get menuItems {
    if (isStudent) {
      return [
        {
          'icon': Icons.person_outline,
          'title': 'Personal Information',
          'description': 'Manage your personal details',
        },
        {
          'icon': Icons.favorite_border,
          'title': 'Saved Places',
          'description': 'Your dorm shortlist',
        },
        {
          'icon': Icons.calendar_today_outlined,
          'title': 'My Visit Requests',
          'description': 'Track your upcoming visits',
        },
        {
          'icon': Icons.chat_bubble_outline,
          'title': 'My Inquiries',
          'description': 'See responses from owners',
        },
      ];
    }

    return [
      {
        'icon': Icons.person_outline,
        'title': 'Personal Information',
        'description': 'Manage your personal details',
      },
      {
        'icon': Icons.apartment_outlined,
        'title': 'My Listings',
        'description': 'Manage your dorm listings',
      },
      {
        'icon': Icons.calendar_today_outlined,
        'title': 'Visit Requests',
        'description': 'Review students’ schedules',
      },
      {
        'icon': Icons.bar_chart_outlined,
        'title': 'Statistics',
        'description': 'Views, inquiries, and visits',
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    _buildProfileCard(),
                    const SizedBox(height: 24),
                    ...menuItems.map(
                      (item) => _buildMenuCard(context, item),
                    ),
                    const SizedBox(height: 12),
                    _buildLogoutButton(),
                    const SizedBox(height: 24),
                    _buildFooter(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
            _buildBottomNavigation(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back_ios_new, size: 20),
            color: primaryGreen,
          ),
          const Expanded(
            child: Text(
              'My Profile',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: primaryGreen,
              ),
            ),
          ),
          IconButton(
            onPressed: () => onMenuTap?.call('Notifications'),
            icon: const Icon(Icons.notifications_none, size: 25),
            color: primaryGreen,
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: lightGreen,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hello, $fullName!',
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: primaryGreen,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isStudent ? 'Student / Tenant' : 'Landlord',
            style: const TextStyle(
              fontSize: 14,
              color: primaryGreen,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(
                Icons.email_outlined,
                size: 18,
                color: primaryGreen,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  email,
                  style: const TextStyle(
                    fontSize: 13,
                    color: primaryGreen,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

Widget _buildMenuCard(
  BuildContext context,
  Map<String, dynamic> item,
) {
  return Container(
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: const Color(0xFFE8ECE5),
      ),
    ),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      leading: Icon(
        item['icon'] as IconData,
        color: primaryGreen,
        size: 25,
      ),
      title: Text(
        item['title'] as String,
        style: const TextStyle(
          color: primaryGreen,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        item['description'] as String,
        style: const TextStyle(
          color: Colors.black54,
          fontSize: 12,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        color: primaryGreen,
      ),
      onTap: () {
        final title = item['title'] as String;

        if (title == 'Personal Information') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PersonalInformationScreen(
                fullName: fullName,
                email: email,
              ),
            ),
          );
        } else {
          onMenuTap?.call(title);
        }
      },
    ),
  );
}


  Widget _buildLogoutButton() {
    return Align(
      alignment: Alignment.center,
      child: TextButton.icon(
        onPressed: onLogout,
        icon: const Icon(Icons.logout, color: Colors.redAccent),
        label: const Text(
          'Log Out',
          style: TextStyle(
            color: Colors.redAccent,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return const Column(
      children: [
        Text(
          'DormEase',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: primaryGreen,
          ),
        ),
        SizedBox(height: 5),
        Text(
          'Making dorm hunting easier for everyone.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            color: Colors.black54,
          ),
        ),
        SizedBox(height: 5),
        Text(
          'Supporting SDG 11: Sustainable Cities and Communities',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10,
            color: Colors.black54,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNavigation() {
    final items = isStudent
        ? [
            [Icons.home_outlined, 'Home'],
            [Icons.explore_outlined, 'Explore'],
            [Icons.favorite_border, 'Saved'],
            [Icons.chat_bubble_outline, 'Inquiries'],
            [Icons.person_outline, 'Profile'],
          ]
        : [
            [Icons.dashboard_outlined, 'Dashboard'],
            [Icons.apartment_outlined, 'Listings'],
            [Icons.chat_bubble_outline, 'Inquiries'],
            [Icons.calendar_today_outlined, 'Visits'],
            [Icons.person_outline, 'Profile'],
          ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFE8ECE5)),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: items.map((item) {
          final label = item[1] as String;
          final selected = label == 'Profile';

          return InkWell(
            onTap: () {
              if (!selected) onMenuTap?.call(label);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    item[0] as IconData,
                    size: 22,
                    color: selected
                        ? primaryGreen
                        : Colors.grey,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: selected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: selected
                          ? primaryGreen
                          : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
