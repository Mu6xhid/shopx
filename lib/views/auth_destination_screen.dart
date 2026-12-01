import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'admin/admin_dashboard_screen.dart';
import 'main_navigation_screen.dart';
import 'onboarding/onboarding_screen.dart';

class AuthDestinationScreen extends StatefulWidget {
  const AuthDestinationScreen({super.key});

  @override
  State<AuthDestinationScreen> createState() => _AuthDestinationScreenState();
}

class _AuthDestinationScreenState extends State<AuthDestinationScreen> {
  @override
  void initState() {
    super.initState();
    _checkUserRole();
  }

  Future<void> _checkUserRole() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        _navigate(const OnboardingScreen());
        return;
      }

      // Force refresh to retrieve the latest custom claims.
      final token = await user.getIdTokenResult(true);

      final isAdmin = token.claims?['admin'] == true;

      if (!mounted) return;

      if (isAdmin) {
        _navigate(const AdminDashboardScreen());
      } else {
        _navigate(const MainNavigationScreen());
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to verify your account. Please sign in again.'),
        ),
      );

      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      _navigate(const OnboardingScreen());
    }
  }

  void _navigate(Widget screen) {
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => screen),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
    );
  }
}
