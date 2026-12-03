import 'dart:async';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import 'login_screen.dart';
import 'role_router.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;
  bool _navigating = false;
  final _auth = AuthService();

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: AppStrings.splashDelaySeconds), _goNext);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _goNext() async {
    if (_navigating) return; // the timer and the "tap to skip" pill can both call this
    _navigating = true;
    _timer?.cancel();

    // Already signed in? Go straight to that user's home. Otherwise: login.
    Widget next = const LoginScreen();
    final role = await _auth.currentUserRole();
    if (role != null) next = homeForRole(role);

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) => next,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFFFCEFF3), AppColors.background, Color(0xFFFBF0EA)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                Align(alignment: Alignment.topRight, child: _livePill()),
                const Spacer(flex: 2),
                _logo(),
                const SizedBox(height: 28),
                RichText(
                  text: const TextSpan(
                    style: TextStyle(fontSize: 42, fontWeight: FontWeight.w800),
                    children: [
                      TextSpan(text: 'Quick', style: TextStyle(color: AppColors.primary)),
                      TextSpan(text: 'Bite', style: TextStyle(color: Color(0xFF1F1B24))),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  AppStrings.tagline,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: AppColors.textMuted),
                ),
                const SizedBox(height: 16),
                _pill(
                  icon: Icons.verified,
                  iconColor: AppColors.green,
                  text: '100% Halal Verified',
                  textColor: AppColors.green,
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: _goNext, // tap to skip the wait
                  child: _pill(
                    icon: Icons.bolt,
                    iconColor: AppColors.primary,
                    text: 'Tap for good vibes',
                    textColor: Colors.black87,
                  ),
                ),
                const Spacer(flex: 2),
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.primary),
                ),
                const SizedBox(height: 10),
                const Text(AppStrings.splashLoading,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Powered by Flutter & Firebase',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                          color: AppColors.chip, borderRadius: BorderRadius.circular(6)),
                      child: const Text(AppStrings.appVersion, style: TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text('Made with ❤️ in Lahore',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _livePill() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
            color: AppColors.chip.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.circle, size: 8, color: AppColors.green),
            SizedBox(width: 6),
            Text('Lahore Live', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Widget _logo() => Container(
        width: 112,
        height: 112,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.25),
              blurRadius: 30,
              spreadRadius: 2,
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Image.asset(
          'assets/images/logo.png',
          width: 80,
          errorBuilder: (_, _, _) =>
              const Icon(Icons.fastfood, size: 56, color: AppColors.primary),
        ),
      );

  Widget _pill({
    required IconData icon,
    required Color iconColor,
    required String text,
    required Color textColor,
  }) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
            color: AppColors.chip.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: iconColor),
            const SizedBox(width: 6),
            Text(text,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textColor)),
          ],
        ),
      );
}