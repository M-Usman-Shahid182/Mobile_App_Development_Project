import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/constants.dart';
import 'main_shell.dart';

class AccountCreatedScreen extends StatelessWidget {
  final String name;
  final String phone;
  const AccountCreatedScreen({super.key, required this.name, required this.phone});

  String get _firstName {
    final parts = name.trim().split(' ');
    return parts.isEmpty || parts.first.isEmpty ? 'there' : parts.first;
  }

  Future<void> _copyCode(BuildContext context) async {
    await Clipboard.setData(const ClipboardData(text: AppStrings.welcomePromoCode));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Code copied')));
  }

  void _explore(BuildContext context) {
    // Clears the whole login/signup history so Back can't return to it.
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainShell()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _header(),
              const SizedBox(height: 24),
              _hero(),
              const SizedBox(height: 16),
              const Text('Account Created Successfully! 🎉',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Text.rich(
                TextSpan(
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
                  children: [
                    const TextSpan(text: 'Welcome to QuickBite, '),
                    TextSpan(
                        text: _firstName,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, color: Colors.black87)),
                    const TextSpan(
                        text:
                            '! Your profile is verified and all set for food & grocery runs across Lahore.'),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              _promoCard(context),
              const SizedBox(height: 16),
              _overviewCard(),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () => _explore(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Text('Explore Food & Order Now',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward, size: 18),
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

  Widget _header() => Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration:
                const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
            child: const Text('Q',
                style: TextStyle(
                    color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('QuickBite', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              Text('Lahore Express',
                  style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
                color: const Color(0xFFE3F6EA), borderRadius: BorderRadius.circular(14)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.verified, size: 14, color: AppColors.green),
                SizedBox(width: 4),
                Text('100% Halal Verified',
                    style: TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.green)),
              ],
            ),
          ),
        ],
      );

  Widget _hero() => Container(
        width: 140,
        height: 140,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary.withValues(alpha: 0.08),
          boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.15), blurRadius: 30)],
        ),
        child: Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 18),
            ],
          ),
          child: const Icon(Icons.check, size: 46, color: Colors.white),
        ),
      );

  Widget _promoCard(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: const Color(0xFFFCE4EE), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.card_giftcard, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text('NEW FOODIE PERK',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary)),
                      SizedBox(height: 2),
                      Text('Flat 40% OFF First Order',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                      color: AppColors.primary, borderRadius: BorderRadius.circular(14)),
                  child: const Text('SAVE RS. 400',
                      style: TextStyle(
                          color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Valid at Nihari, Karahi, Burgers, & Supermarkets in Gulberg, DHA, Johar Town & Model Town.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: const Color(0xFFF3EEFA), borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  const Icon(Icons.local_activity_outlined, color: AppColors.textMuted),
                  const SizedBox(width: 8),
                  const Text(AppStrings.welcomePromoCode,
                      style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: AppColors.primary)),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: () => _copyCode(context),
                    icon: const Icon(Icons.copy, size: 14),
                    label: const Text('Copy Code'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black87,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _overviewCard() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            Row(
              children: const [
                Text('ACCOUNT OVERVIEW',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted)),
                Spacer(),
                Icon(Icons.circle, size: 8, color: AppColors.green),
                SizedBox(width: 4),
                Text('Active & Ready',
                    style: TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.green)),
              ],
            ),
            const SizedBox(height: 12),
            // TODO: the address is collected after signup; this is a default for now.
            _row(Icons.location_on, 'Deliver to (Default)', 'Gulberg III, Main Market, Lahore',
                trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted)),
            const SizedBox(height: 12),
            _row(Icons.smartphone, 'Registered Contact', phone,
                trailing: const CircleAvatar(
                    radius: 10,
                    backgroundColor: AppColors.green,
                    child: Icon(Icons.check, size: 13, color: Colors.white))),
            const SizedBox(height: 12),
            _row(Icons.star, 'Tier Status', 'QuickBite Foodie Member',
                extra: 'Free delivery over Rs. 499',
                iconBg: const Color(0xFFFFE2C7),
                iconColor: const Color(0xFF9A5B00)),
          ],
        ),
      );

  Widget _row(
    IconData icon,
    String label,
    String value, {
    Widget? trailing,
    String? extra,
    Color iconBg = const Color(0xFFF3EEFA),
    Color iconColor = AppColors.primary,
  }) =>
      Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: iconBg,
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                if (extra != null)
                  Text(extra,
                      style: const TextStyle(fontSize: 11, color: Color(0xFF9A5B00))),
              ],
            ),
          ),
          ?trailing,
        ],
      );
}