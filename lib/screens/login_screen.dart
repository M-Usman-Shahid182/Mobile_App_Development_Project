import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../utils/validators.dart';
import 'forgot_password_screen.dart';
import 'role_router.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _auth = AuthService();

  bool _obscure = true;
  bool _remember = true; // TODO(settings): persist with shared_preferences
  bool _loading = false;

  bool get _emailOk => Validators.isValidEmail(_emailController.text);
  bool get _passwordOk => Validators.isValidPassword(_passwordController.text);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _soon(String what) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$what coming soon')));

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    final result = await _auth.signIn(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    final error = result.error;

    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red.shade700));
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => homeForRole(result.role)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        // The back arrow appears automatically only when there is a screen to go back to.
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                  color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.fastfood, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            const Text('Customer Login',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.primary,
              child: Icon(Icons.person, size: 18, color: Colors.white),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _hero(),
                const SizedBox(height: 24),
                _label('Email Address',
                    trailing: _emailOk
                        ? Row(
                            children: const [
                              Icon(Icons.check_circle_outline, size: 14, color: AppColors.green),
                              SizedBox(width: 4),
                              Text('Valid format',
                                  style: TextStyle(fontSize: 11, color: AppColors.green)),
                            ],
                          )
                        : null),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: Validators.email,
                  onChanged: (_) => setState(() {}),
                  decoration: _decoration(
                    hint: 'you@example.com',
                    icon: Icons.mail_outline,
                    suffix: _emailOk
                        ? const Icon(Icons.check_circle, color: AppColors.green)
                        : null,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(left: 4, top: 6),
                  child: Text('Connected to personal delivery account',
                      style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                ),
                const SizedBox(height: 16),
                _label('Password'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: Validators.password,
                  onChanged: (_) => setState(() {}),
                  onFieldSubmitted: (_) => _submit(),
                  decoration: _decoration(
                    hint: 'Enter your password',
                    icon: Icons.lock_outline,
                    suffix: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: AppColors.textMuted),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 4, top: 6),
                  child: Row(
                    children: [
                      Icon(_passwordOk ? Icons.check : Icons.circle_outlined,
                          size: 13, color: _passwordOk ? AppColors.green : AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text('Must be at least ${AppLimits.minPasswordLength} characters',
                          style: TextStyle(
                              fontSize: 11,
                              color: _passwordOk ? AppColors.green : AppColors.textMuted)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: _remember,
                        activeColor: AppColors.primary,
                        onChanged: (v) => setState(() => _remember = v ?? false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text('Remember Me'),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => ForgotPasswordScreen(
                              initialEmail: _emailController.text.trim()))),
                      child: const Text('Forgot Password?',
                          style: TextStyle(
                              color: AppColors.primary, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Text('Log In',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward, size: 18),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: const [
                    Expanded(child: Divider()),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text('OR LOG IN WITH',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted)),
                    ),
                    Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 16),
                _socialButton(
                  onTap: () => _soon('Google sign-in'),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      // TODO: use the official Google logo asset
                      Text('G',
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF4285F4))),
                      SizedBox(width: 10),
                      Text('Continue with Google',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _socialButton(
                  onTap: () => _soon('Mobile number login'),
                  child: Row(
                    children: const [
                      Text('🇵🇰 +92', style: TextStyle(fontWeight: FontWeight.w600)),
                      SizedBox(width: 10),
                      SizedBox(height: 22, child: VerticalDivider(width: 1)),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text('Continue with Mobile Number',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      Icon(Icons.sms_outlined, size: 18, color: AppColors.textMuted),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _featureStrip(),
                const SizedBox(height: 20),
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text("Don't have an account? ",
                          style: TextStyle(color: AppColors.textMuted)),
                      GestureDetector(
                        onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const SignupScreen())),
                        child: const Text('Sign Up',
                            style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                                fontSize: 15)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- pieces ----------
  Widget _hero() => Center(
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          blurRadius: 18,
                          spreadRadius: 1),
                    ],
                  ),
                  // TODO: replace with Image.asset('assets/images/logo.png')
                  child: const Icon(Icons.fastfood, size: 42, color: AppColors.primary),
                ),
                Positioned(
                  right: -6,
                  bottom: -6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                        color: AppColors.green, borderRadius: BorderRadius.circular(8)),
                    child: const Text('✓ PK',
                        style: TextStyle(
                            color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                  color: const Color(0xFFFCE4EE), borderRadius: BorderRadius.circular(16)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.lunch_dining, size: 14, color: AppColors.primary),
                  SizedBox(width: 6),
                  Text('Lahore Fast Delivery',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Text('Welcome Back! 👋',
                style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text(
              'Log in with your registered email and password\nto order food & groceries in Lahore.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ],
        ),
      );

  Widget _label(String text, {Widget? trailing}) => Row(
        children: [
          Text.rich(
            TextSpan(
              text: text,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              children: const [
                TextSpan(text: ' *', style: TextStyle(color: AppColors.primary)),
              ],
            ),
          ),
          const Spacer(),
          ?trailing,
        ],
      );

  InputDecoration _decoration({required String hint, required IconData icon, Widget? suffix}) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: AppColors.textMuted),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      border: border(Colors.transparent, 0),
      enabledBorder: border(Colors.transparent, 0),
      focusedBorder: border(AppColors.primary, 1.5),
      errorBorder: border(Colors.red.shade600, 1),
      focusedErrorBorder: border(Colors.red.shade600, 1.5),
    );
  }

  Widget _socialButton({required Widget child, required VoidCallback onTap}) => InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration:
              BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
          child: child,
        ),
      );

  Widget _featureStrip() => Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            _feature(Icons.payments_outlined, 'Cash on Delivery'),
            _divider(),
            _feature(Icons.verified_user_outlined, '100% Halal Food'),
            _divider(),
            _feature(Icons.two_wheeler, '30 Min Delivery'),
          ],
        ),
      );

  Widget _divider() => Container(width: 1, height: 44, color: AppColors.chip);

  Widget _feature(IconData icon, String text) => Expanded(
        child: Column(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: const Color(0xFFF3EEFA),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            const SizedBox(height: 6),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}