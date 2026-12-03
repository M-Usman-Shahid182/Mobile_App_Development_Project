import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../utils/validators.dart';
import '../widgets/auth_widgets.dart';
import 'account_created_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _auth = AuthService();

  bool _hidePassword = true;
  bool _hideConfirm = true;
  bool _agreed = false;
  bool _termsError = false;
  bool _loading = false;

  int get _strength => Validators.passwordStrength(_password.text);
  bool get _passwordsMatch =>
      _confirm.text.isNotEmpty && _confirm.text == _password.text;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final formOk = _formKey.currentState!.validate();
    setState(() => _termsError = !_agreed);
    if (!formOk || !_agreed) return;

    setState(() => _loading = true);
    final phone = Validators.normalizePhone(_phone.text);
    final error = await _auth.signUp(
      name: _name.text.trim(),
      email: _email.text.trim(),
      phone: phone,
      password: _password.text,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red.shade700));
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => AccountCreatedScreen(
          name: _name.text.trim(),
          phone: '+92 ${phone.substring(0, 3)} ${phone.substring(3)}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AuthAppBar(title: 'Customer Registration'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _banner(),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration:
                    BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: Form(key: _formKey, child: _fields()),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Already have an account? ',
                      style: TextStyle(color: AppColors.textMuted)),
                  GestureDetector(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const Text('Log In ›',
                        style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 15)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fields() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldLabel('Full Name'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: Validators.fullName,
            decoration: authInputDecoration(hint: 'Ahmed Khan', icon: Icons.person_outline),
          ),
          const FieldHelper('As shown on your CNIC or delivery orders'),
          const SizedBox(height: 16),
          const FieldLabel('Email Address'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: Validators.email,
            onChanged: (_) => setState(() {}),
            decoration: authInputDecoration(
              hint: 'you@example.com',
              icon: Icons.mail_outline,
              suffix: Validators.isValidEmail(_email.text)
                  ? const Icon(Icons.check_circle_outline, color: AppColors.green)
                  : null,
            ),
          ),
          const FieldHelper('Valid email format required for order receipts',
              icon: Icons.receipt_long_outlined, color: AppColors.green),
          const SizedBox(height: 16),
          const FieldLabel('Mobile Number'),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: const Color(0xFFEAE4F5), borderRadius: BorderRadius.circular(12)),
                child: const Text('🇵🇰 +92', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: Validators.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')),
                    LengthLimitingTextInputFormatter(12),
                  ],
                  decoration: authInputDecoration(hint: '300 1234567'),
                ),
              ),
            ],
          ),
          const FieldHelper('Riders will call this number for delivery coordinates',
              icon: Icons.two_wheeler),
          const SizedBox(height: 16),
          const FieldLabel('Password'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _password,
            obscureText: _hidePassword,
            textInputAction: TextInputAction.next,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: Validators.password,
            onChanged: (_) => setState(() {}),
            decoration: authInputDecoration(
              hint: 'Create a password',
              icon: Icons.lock_outline,
              suffix: IconButton(
                icon: Icon(
                    _hidePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    color: AppColors.textMuted),
                onPressed: () => setState(() => _hidePassword = !_hidePassword),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _strengthMeter(),
          const SizedBox(height: 16),
          const FieldLabel('Confirm Password'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _confirm,
            obscureText: _hideConfirm,
            textInputAction: TextInputAction.done,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (v) => Validators.confirmPassword(v, _password.text),
            onChanged: (_) => setState(() {}),
            decoration: authInputDecoration(
              hint: 'Re-enter your password',
              icon: Icons.lock_outline,
              suffix: _passwordsMatch
                  ? const Icon(Icons.check_circle_outline, color: AppColors.green)
                  : IconButton(
                      icon: Icon(
                          _hideConfirm
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: AppColors.textMuted),
                      onPressed: () => setState(() => _hideConfirm = !_hideConfirm),
                    ),
            ),
          ),
          if (_passwordsMatch)
            const FieldHelper('Passwords match perfectly',
                icon: Icons.done_all, color: AppColors.green),
          const SizedBox(height: 16),
          _termsRow(),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Create Account',
            trailingIcon: Icons.arrow_forward,
            loading: _loading,
            onPressed: _submit,
          ),
        ],
      );

  Widget _strengthMeter() {
    final s = _strength;
    final color = s == 1 ? Colors.red.shade600 : (s == 2 ? Colors.orange : AppColors.green);
    final label = s == 0
        ? 'Use 8+ characters'
        : (s == 1 ? 'Weak Password' : (s == 2 ? 'Medium Password' : 'Strong Password'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: i < s ? color : AppColors.chip,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(Icons.shield_outlined, size: 14, color: s == 0 ? AppColors.textMuted : color),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: s == 0 ? AppColors.textMuted : color)),
            const Spacer(),
            const Text('Includes numbers & symbols',
                style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
          ],
        ),
      ],
    );
  }

  Widget _termsRow() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() {
              _agreed = !_agreed;
              if (_agreed) _termsError = false;
            }),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: _agreed,
                    activeColor: AppColors.primary,
                    onChanged: (v) => setState(() {
                      _agreed = v ?? false;
                      if (_agreed) _termsError = false;
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: TextStyle(fontSize: 13),
                      children: [
                        TextSpan(text: "I agree to QuickBite's "),
                        TextSpan(
                          text: 'Terms of Service',
                          style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline),
                        ),
                        TextSpan(text: ' and certified '),
                        TextSpan(
                          text: '100% Halal Food Standards.',
                          style: TextStyle(
                              color: AppColors.green, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_termsError)
            Padding(
              padding: const EdgeInsets.only(left: 34, top: 4),
              child: Text('Please accept the terms to continue',
                  style: TextStyle(fontSize: 11, color: Colors.red.shade600)),
            ),
        ],
      );

  Widget _banner() => Container(
        width: double.infinity,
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
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                        color: Colors.white24, borderRadius: BorderRadius.circular(10)),
                    child: const Text('🔥 NEW FOODIE PERK',
                        style: TextStyle(color: Colors.white, fontSize: 10)),
                  ),
                  const SizedBox(height: 8),
                  const Text('Join QuickBite 🎉',
                      style: TextStyle(
                          color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  const Text.rich(
                    TextSpan(
                      style: TextStyle(color: Colors.white, fontSize: 12),
                      children: [
                        TextSpan(text: 'Get '),
                        TextSpan(
                          text: '40% OFF',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, decoration: TextDecoration.underline),
                        ),
                        TextSpan(text: ' your first order across Gulberg & DHA!'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const CircleAvatar(
              radius: 30,
              backgroundColor: Colors.white24,
              child: Text('🍔', style: TextStyle(fontSize: 30)),
            ),
          ],
        ),
      );
}