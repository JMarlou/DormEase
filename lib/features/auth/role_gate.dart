import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/features/auth/auth_actions.dart';
import 'package:dormease/features/home/home_screen.dart';
import 'package:dormease/features/landlord/landlord_shell.dart';
import 'package:dormease/features/profile/profile_model.dart';
import 'package:dormease/features/profile/profile_service.dart';

/// Decides which interface to show after login, based on `profiles.role`:
/// landlord -> landlord interface, anything else (student/tenant) -> tenant.
class RoleGate extends StatefulWidget {
  const RoleGate({super.key});

  @override
  State<RoleGate> createState() => _RoleGateState();
}

class _RoleGateState extends State<RoleGate> {
  late Future<ProfileModel?> _profile;

  @override
  void initState() {
    super.initState();
    _profile = ProfileService.instance.getCurrentProfile();
  }

  void _retry() {
    setState(() => _profile = ProfileService.instance.getCurrentProfile());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ProfileModel?>(
      future: _profile,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'We couldn’t load your account.',
                        style: AppText.sectionTitle,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${snapshot.error}',
                        style: AppText.caption,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _retry,
                        child: const Text('Try again'),
                      ),
                      TextButton(
                        onPressed: () => signOutAndGoToLogin(context),
                        child: const Text('Sign out'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        final profile = snapshot.data;
        if (profile != null && profile.isLandlord) {
          return const LandlordShell();
        }
        // student / tenant (or no profile row yet) -> tenant interface
        return const HomeScreen();
      },
    );
  }
}
