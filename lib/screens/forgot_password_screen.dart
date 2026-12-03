import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../utils/validators.dart';
import '../widgets/auth_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  /// Pre-fills the email the user already typed on the login screen.
  final String initialEmail;
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email;
  final _auth = AuthService();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _soon(String what) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$what coming soon')));

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    final email = _email.text.trim();
    final error = await _auth.sendPasswordReset(email: email);
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red.shade700));
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.mark_email_read_outlined, size: 40, color: AppColors.green),
        title: const Text('Reset link sent'),
        content: Text('We sent a password reset link to $email. '
            'Check your inbox (and spam folder).'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
    if (!mounted) return;
    Navigator.of(context).maybePop(); // back to login
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AuthAppBar(title: 'Customer Forgot Password'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const SizedBox(height: 8),
              _hero(),
              const SizedBox(height: 16),
              const Text('Forgot Password? 🔒',
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text(
                "Don't worry! Enter your registered email address and we will send a password reset link to your inbox.",
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                width: double.infinity,
                decoration:
                    BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Registered Email Address',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        validator: Validators.email,
                        onChanged: (_) => setState(() {}),
                        onFieldSubmitted: (_) => _send(),
                        decoration: authInputDecoration(
                          hint: 'you@example.com',
                          icon: Icons.mail_outline,
                          suffix: _email.text.isEmpty
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.cancel, color: AppColors.textMuted),
                                  onPressed: () => setState(_email.clear),
                                ),
                        ),
                      ),
                      const FieldHelper('Make sure you have access to this email account.',
                          icon: Icons.info_outline),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _infoBanner(),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Send Reset Link',
                leadingIcon: Icons.send_outlined,
                loading: _loading,
                onPressed: _send,
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back, size: 18, color: Colors.black87),
                label: const Text('Back to Log In',
                    style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w500)),
              ),
              const SizedBox(height: 12),
              _supportCard(),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.verified_user_outlined, size: 14, color: AppColors.green),
                  SizedBox(width: 4),
                  Text('Karachi • Lahore • Isb',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                  SizedBox(width: 12),
                  Icon(Icons.bolt, size: 14, color: AppColors.star),
                  Text('Instant OTP / Link',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero() => SizedBox(
        width: 120,
        height: 120,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.10),
                boxShadow: [
                  BoxShadow(color: AppColors.primary.withValues(alpha: 0.18), blurRadius: 24),
                ],
              ),
            ),
            Container(
              width: 70,
              height: 70,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: const Icon(Icons.lock_reset, size: 36, color: AppColors.primary),
            ),
            const Positioned(
              right: 8,
              bottom: 12,
              child: CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.primary,
                child: Icon(Icons.vpn_key, size: 14, color: Colors.white),
              ),
            ),
          ],
        ),
      );

  Widget _infoBanner() => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: const Color(0xFFE3F6EA), borderRadius: BorderRadius.circular(14)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            CircleAvatar(
              radius: 13,
              backgroundColor: AppColors.green,
              child: Icon(Icons.check, size: 16, color: Colors.white),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Instant Email Delivery',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: AppColors.green)),
                  SizedBox(height: 2),
                  Text(
                    'We will email you a secure link to choose a new password. The link expires in 60 minutes.',
                    style: TextStyle(fontSize: 12, color: AppColors.green),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _supportCard() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 20,
              backgroundColor: Color(0xFFFFE2C7),
              child: Icon(Icons.headset_mic_outlined, color: Color(0xFF9A5B00)),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Need help resetting?',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  Text.rich(
                    TextSpan(
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                      children: [
                        TextSpan(text: 'QuickBite Karachi Support: '),
                        TextSpan(
                          text: '021-111-QUICK',
                          style: TextStyle(
                              color: AppColors.primary, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            InkWell(
              onTap: () => _soon('Calling support'), // TODO: url_launcher tel:
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(color: AppColors.chip, shape: BoxShape.circle),
                child: const Icon(Icons.phone_outlined, size: 18),
              ),
            ),
          ],
        ),
      );
}