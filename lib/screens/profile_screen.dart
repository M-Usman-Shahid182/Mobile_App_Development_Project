import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import '../services/user_profile_service.dart';
import '../utils/constants.dart';
import 'login_screen.dart';
import 'map_picker_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _profileService = UserProfileService();
  // Streams are created once; creating them in build() re-subscribes on every rebuild.
  late final _profileStream = _profileService.watchProfile();
  bool _notifications = true;
  bool _darkMode = false;

  String _initials(String name) => name
      .split(' ')
      .where((p) => p.isNotEmpty)
      .take(2)
      .map((p) => p[0].toUpperCase())
      .join();

  void _soon(String what) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$what coming soon')));

  Future<void> _pickAddress(UserProfileData p) async {
    final res = await Navigator.of(context).push<MapPickResult>(
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          title: 'Saved Delivery Address',
          includeAddressForm: true,
          initialLat: p.lat,
          initialLng: p.lng,
          initialLabel: p.addressLabel,
          initialAddress: p.address,
          initialNote: p.note,
        ),
      ),
    );
    if (res == null) return;
    await _profileService.saveDeliveryAddress(
      label: res.label ?? 'Home',
      address: res.address ?? p.address,
      lat: res.lat,
      lng: res.lng,
      note: res.note ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: StreamBuilder<UserProfileData>(
          stream: _profileStream,
          builder: (context, snap) {
            final p = snap.data ??
                const UserProfileData(uid: '', name: 'QuickBite User', email: '', phone: '');
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _header(p),
                const SizedBox(height: 16),
                _proBanner(),
                const SizedBox(height: 16),
                _profileCard(p),
                const SizedBox(height: 20),
                _sectionTitle(Icons.manage_accounts_outlined, 'Account Settings'),
                _card([
                  _tile(
                    icon: Icons.location_on_outlined,
                    title: 'Saved Delivery Address',
                    subtitle: '${p.addressLabel}: ${p.address}',
                    onTap: () => _pickAddress(p),
                  ),
                  _tile(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'Payment Methods',
                    subtitle: 'Cash on Delivery, EasyPaisa connected',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _tag('Active'),
                        const Icon(Icons.chevron_right, color: AppColors.textMuted),
                      ],
                    ),
                    onTap: () => _soon('Payment methods'),
                  ),
                ]),
                const SizedBox(height: 20),
                _sectionTitle(Icons.tune, 'App Preferences'),
                _card([
                  _tile(
                    icon: Icons.notifications_active_outlined,
                    title: 'Push Notifications',
                    subtitle: 'Order status updates & promos',
                    trailing: Switch(
                      value: _notifications,
                      onChanged: (v) => setState(() => _notifications = v),
                    ),
                  ),
                  _tile(
                    icon: Icons.dark_mode_outlined,
                    title: 'Dark Mode',
                    subtitle: 'Enable Dark Theme',
                    trailing: Switch(
                      value: _darkMode,
                      onChanged: (v) => setState(() => _darkMode = v),
                    ),
                  ),
                  _tile(
                    icon: Icons.language,
                    title: 'Language',
                    subtitle: 'App display language',
                    trailing: const Text('English', style: TextStyle(color: AppColors.textMuted)),
                    onTap: () => _soon('Language selection'),
                  ),
                ]),
                const SizedBox(height: 20),
                _sectionTitle(Icons.info_outline, 'Support & Legal'),
                _card([
                  _tile(
                    icon: Icons.terminal,
                    title: 'App Version',
                    subtitle: 'QuickBite ${AppStrings.appVersion} (Student Project)',
                    trailing: _tag(AppStrings.appVersion, color: AppColors.textMuted),
                  ),
                ]),
                const SizedBox(height: 20),
                _logoutButton(),
                const SizedBox(height: 16),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _header(UserProfileData p) => Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.fastfood, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              onTap: () => _pickAddress(p),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Flexible(
                      child: Text(p.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    ),
                    const Icon(Icons.keyboard_arrow_down, size: 18, color: AppColors.primary),
                  ]),
                  const Text('Profile', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ],
              ),
            ),
          ),
        ],
      );

  Widget _proBanner() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFD70F64), Color(0xFFFF8A00)]),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('★ QUICKBITE PRO MEMBER',
                      style: TextStyle(color: Colors.white70, fontSize: 11)),
                  SizedBox(height: 4),
                  Text('3 Free Deliveries Left',
                      style: TextStyle(
                          color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
                  SizedBox(height: 4),
                  Text('Save Rs. 240 on your next order!',
                      style: TextStyle(color: Colors.white, fontSize: 12)),
                ],
              ),
            ),
            const CircleAvatar(
              radius: 24,
              backgroundColor: Color(0x33FFFFFF),
              child: Icon(Icons.delivery_dining, color: Colors.white),
            ),
          ],
        ),
      );

  Widget _profileCard(UserProfileData p) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: const Color(0xFFFCD5E4),
              child: Text(_initials(p.name.isEmpty ? 'U' : p.name),
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w700, color: Color(0xFF4A0A24))),
            ),
            const SizedBox(height: 10),
            Text(p.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            if (p.email.isNotEmpty) _contactRow(Icons.mail_outline, p.email),
            if (p.phone.isNotEmpty) ...[
              const SizedBox(height: 4),
              _contactRow(Icons.phone_outlined, p.phone),
            ],
          ],
        ),
      );

  Widget _contactRow(IconData icon, String text) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: AppColors.textMuted),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(color: AppColors.textMuted)),
        ],
      );

  Widget _sectionTitle(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Widget _card(List<Widget> tiles) => Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            for (var i = 0; i < tiles.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: 72, endIndent: 16),
              tiles[i],
            ],
          ],
        ),
      );

  Widget _tile({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) =>
      ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(color: Color(0xFFF3EEFA), shape: BoxShape.circle),
          child: Icon(icon, color: AppColors.primary, size: 22),
        ),
        title: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        trailing: trailing ??
            (onTap == null
                ? null
                : const Icon(Icons.chevron_right, color: AppColors.textMuted)),
      );

  Widget _tag(String text, {Color color = AppColors.green}) => Container(
        margin: const EdgeInsets.only(right: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
        child: Text(text,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
      );

  Widget _logoutButton() => InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _confirmLogout,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
              color: const Color(0xFFFCE4E6), borderRadius: BorderRadius.circular(14)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.logout, color: AppColors.primary),
              SizedBox(width: 8),
              Text('Log Out',
                  style: TextStyle(
                      color: AppColors.primary, fontSize: 16, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );

  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Log Out')),
        ],
      ),
    );
    if (ok == true) {
      if (!mounted) return;
      await AuthService().signOut();
      if (!mounted) return;
      context.read<CartService>().clear();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }
}
