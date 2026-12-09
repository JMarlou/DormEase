import 'package:material_ui/material_ui.dart';

import 'package:dormease/features/profile/personal_information_screen.dart';
import 'package:dormease/features/profile/profile_model.dart';
import 'package:dormease/features/profile/profile_service.dart';

enum ProfileUserRole { student, landlord }

class ProfileScreen extends StatefulWidget {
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

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color backgroundColor = Color(0xFFF5F7F3);
  static const Color primaryGreen = Color(0xFF405640);
  static const Color lightGreen = Color(0xFFE5EEE1);
  static const Color landlordColor = Color(0xFF8A5A14);

  ProfileModel? _profile;
  bool _isLoading = true;
  String? _errorMessage;

  String get fullName {
    final name = _profile?.fullName.trim() ?? '';
    return name.isNotEmpty ? name : widget.fullName;
  }

  String get email {
    final userEmail = _profile?.email.trim() ?? '';
    return userEmail.isNotEmpty ? userEmail : widget.email;
  }

  bool get isStudent =>
      _profile?.isStudent ?? (widget.userRole == ProfileUserRole.student);

  /// Clear role label: "Tenant" or "Landlord".
  String get displayRole => isStudent ? 'Tenant' : 'Landlord';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final profile = await ProfileService.instance.getCurrentProfile();

      if (!mounted) return;

      setState(() {
        _profile = profile;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString();
        _isLoading = false;
      });
    }
  }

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
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: primaryGreen),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 48,
                color: primaryGreen,
              ),
              const SizedBox(height: 12),
              const Text(
                'Unable to load your profile',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: primaryGreen,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Please check your connection and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryGreen,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          _buildProfileCard(),
          const SizedBox(height: 24),
          ...menuItems.map((item) => _buildMenuCard(context, item)),
          const SizedBox(height: 12),
          _buildLogoutButton(),
          const SizedBox(height: 24),
          _buildFooter(),
          const SizedBox(height: 20),
        ],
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
            onPressed: () => widget.onMenuTap?.call('Notifications'),
            icon: const Icon(Icons.notifications_none, size: 25),
            color: primaryGreen,
          ),
        ],
      ),
    );
  }

  Widget _buildRoleBadge() {
    final color = isStudent ? primaryGreen : landlordColor;
    final icon = isStudent ? Icons.school_rounded : Icons.key_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            displayRole.toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              color: Colors.white,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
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
          const SizedBox(height: 8),
          _buildRoleBadge(),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.email_outlined, size: 18, color: primaryGreen),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  email,
                  style: const TextStyle(fontSize: 13, color: primaryGreen),
                ),
              ),
            ],
          ),
          if (_profile?.phone != null && _profile!.phone!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.phone_outlined, size: 18, color: primaryGreen),
                const SizedBox(width: 8),
                Text(
                  _profile!.phone!,
                  style: const TextStyle(fontSize: 13, color: primaryGreen),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMenuCard(BuildContext context, Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8ECE5)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Icon(item['icon'] as IconData, color: primaryGreen, size: 25),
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
          style: const TextStyle(color: Colors.black54, fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right, color: primaryGreen),
        onTap: () {
          final title = item['title'] as String;

          if (title == 'Personal Information') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    PersonalInformationScreen(fullName: fullName, email: email),
              ),
            );
          } else {
            widget.onMenuTap?.call(title);
          }
        },
      ),
    );
  }

  Widget _buildLogoutButton() {
    return Align(
      alignment: Alignment.center,
      child: TextButton.icon(
        onPressed: widget.onLogout,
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
    return const SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            'DormEase',
            textAlign: TextAlign.center,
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
            style: TextStyle(fontSize: 11, color: Colors.black54),
          ),
          SizedBox(height: 5),
          Text(
            'Supporting SDG 11: Sustainable Cities and Communities',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}