import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/features/widgets/custom_button.dart';
import 'package:dormease/features/widgets/custom_text_field.dart';

enum UserRole { tenant, landlord }

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  UserRole _role = UserRole.tenant;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _register() {
    Navigator.of(context).pop();
  }

  Widget _roleCard(UserRole role, IconData icon, String title, String sub) {
    final selected = _role == role;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _role = role),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? AppColors.green100 : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.green700 : AppColors.green100,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, size: 28, color: AppColors.green900),
              const SizedBox(height: 8),
              Text(title, style: AppText.cardTitle),
              const SizedBox(height: 2),
              Text(sub, textAlign: TextAlign.center, style: AppText.caption),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.green900,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Create Account', style: AppText.display),
              const SizedBox(height: 8),
              const Text('Join DormEase and find your space.',
                  style: AppText.bodyText),
              const SizedBox(height: 24),
              const Text('I am a...', style: AppText.label),
              const SizedBox(height: 8),
              Row(
                children: [
                  _roleCard(UserRole.tenant, Icons.school_rounded, 'Tenant',
                      'Looking for a dorm'),
                  const SizedBox(width: 12),
                  _roleCard(UserRole.landlord, Icons.key_rounded, 'Landlord',
                      'Listing my dorm'),
                ],
              ),
              const SizedBox(height: 20),
              CustomTextField(
                label: 'Full Name',
                hint: 'Juan Dela Cruz',
                icon: Icons.person_outline_rounded,
                controller: _name,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Email',
                hint: 'you@email.com',
                icon: Icons.mail_outline_rounded,
                controller: _email,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Password',
                hint: 'At least 8 characters',
                icon: Icons.lock_outline_rounded,
                controller: _password,
                obscure: true,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Confirm Password',
                hint: 'Re-enter your password',
                icon: Icons.lock_outline_rounded,
                controller: _confirm,
                obscure: true,
              ),
              const SizedBox(height: 24),
              CustomButton(label: 'Create Account', onPressed: _register),
            ],
          ),
        ),
      ),
    );
  }
}