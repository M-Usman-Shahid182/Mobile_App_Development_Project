import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../services/admin_service.dart';
import '../services/storage_service.dart';
import '../utils/constants.dart';
import '../utils/supabase_config.dart';
import '../utils/validators.dart';
import '../widgets/auth_widgets.dart';
import 'map_picker_screen.dart';

/// Admin form: creates the owner's login and the restaurant record.
/// Pops with the restaurant name on success.
class AddRestaurantScreen extends StatefulWidget {
  const AddRestaurantScreen({super.key});

  @override
  State<AddRestaurantScreen> createState() => _AddRestaurantScreenState();
}

class _AddRestaurantScreenState extends State<AddRestaurantScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _owner = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _password = TextEditingController();
  final _admin = AdminService();
  final _storage = StorageService();
  final _picker = ImagePicker();

  String _cuisine = AppStrings.cuisines.first;
  String? _logoUrl;
  bool _uploadingLogo = false;
  bool _sendReset = true;
  bool _hidePassword = true;
  bool _loading = false;

  @override
  void dispose() {
    for (final c in [_name, _owner, _email, _phone, _address, _lat, _lng, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  void _generatePassword() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789@#!';
    final random = Random.secure();
    final value = List.generate(10, (_) => chars[random.nextInt(chars.length)]).join();
    setState(() {
      _password.text = value;
      _hidePassword = false; // so the admin can read and copy it
    });
  }

  Future<void> _pickOnMap() async {
    final res = await Navigator.of(context).push<MapPickResult>(
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          title: 'Pick Restaurant Location',
          initialLat: double.tryParse(_lat.text.trim()) ?? AppMapDefaults.defaultLat,
          initialLng: double.tryParse(_lng.text.trim()) ?? AppMapDefaults.defaultLng,
        ),
      ),
    );
    if (res == null || !mounted) return;
    setState(() {
      _lat.text = res.lat.toStringAsFixed(5);
      _lng.text = res.lng.toStringAsFixed(5);
    });
  }

  Future<void> _pickLogo() async {
    try {
      final picked = await _picker.pickImage(
          source: ImageSource.gallery, imageQuality: 80, maxWidth: 1024);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > SupabaseConfig.maxImageBytes) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Image is too large (max 2 MB).')),
          );
        }
        return;
      }
      if (!mounted) return;
      setState(() => _uploadingLogo = true);
      final ext = picked.path.contains('.') ? picked.path.split('.').last : 'jpg';
      final url = await _storage.uploadMenuImage(
        bytes: bytes,
        folder: 'restaurants',
        extension: ext,
      );
      if (!mounted) return;
      setState(() {
        _logoUrl = url;
        _uploadingLogo = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploadingLogo = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not upload logo: $e')),
      );
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    final name = _name.text.trim();
    final email = _email.text.trim();
    final password = _password.text;
    final error = await _admin.createRestaurant(
      name: name,
      ownerName: _owner.text,
      email: email,
      phone: '+92${Validators.normalizePhone(_phone.text)}',
      address: _address.text,
      cuisine: _cuisine,
      password: password,
      sendResetEmail: _sendReset,
      lat: double.tryParse(_lat.text.trim()),
      lng: double.tryParse(_lng.text.trim()),
      imageUrl: _logoUrl,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red.shade700));
      return;
    }

    final details = 'Email: $email\nPassword: $password';
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle, size: 40, color: AppColors.green),
        title: const Text('Restaurant created'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Share these login details with the owner:'),
            const SizedBox(height: 10),
            SelectableText(details, style: const TextStyle(fontWeight: FontWeight.w700)),
            if (_sendReset) ...[
              const SizedBox(height: 10),
              const Text('A password-reset email was also sent to the owner.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: details)),
            child: const Text('Copy'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Done')),
        ],
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text('Add Restaurant',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: const Color(0xFFE3F6EA), borderRadius: BorderRadius.circular(12)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Icon(Icons.info_outline, size: 18, color: AppColors.green),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'This creates the restaurant and the owner\'s login. The owner signs in '
                        'with the email and password below and manages their own menu.',
                        style: TextStyle(fontSize: 12, color: AppColors.green),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _card('Restaurant Details', Icons.storefront_outlined, [
                const FieldLabel('Restaurant Name'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (v) => Validators.requiredText(v, 'Restaurant name', min: 3),
                  decoration: authInputDecoration(hint: "e.g. Burger O'Clock"),
                ),
                const SizedBox(height: 16),
                const FieldLabel('Cuisine'),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _cuisine,
                  items: [
                    for (final c in AppStrings.cuisines) DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: (v) => setState(() => _cuisine = v ?? _cuisine),
                  decoration: authInputDecoration(hint: 'Choose a cuisine'),
                ),
                const SizedBox(height: 16),
                const FieldLabel('Address'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _address,
                  maxLines: 2,
                  textInputAction: TextInputAction.next,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (v) => Validators.requiredText(v, 'Address', min: 10),
                  decoration: authInputDecoration(hint: 'MM Alam Road, Gulberg III, Lahore'),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('Location on Map',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _pickOnMap,
                      icon: const Icon(Icons.map_outlined, size: 17, color: AppColors.primary),
                      label: const Text('Pick on Map',
                          style: TextStyle(
                              color: AppColors.primary, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _coordField(_lat, 'Latitude', 'e.g. 31.5204', -90, 90)),
                    const SizedBox(width: 12),
                    Expanded(child: _coordField(_lng, 'Longitude', 'e.g. 74.3587', -180, 180)),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                          color: AppColors.chip, borderRadius: BorderRadius.circular(12)),
                      child: _logoUrl != null
                          ? Image.network(_logoUrl!, fit: BoxFit.cover)
                          : const Icon(Icons.storefront, color: AppColors.textMuted),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _uploadingLogo ? null : _pickLogo,
                        icon: _uploadingLogo
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.add_photo_alternate_outlined),
                        label: Text(_logoUrl == null
                            ? 'Upload Restaurant Banner (Supabase)'
                            : 'Change Banner'),
                      ),
                    ),
                  ],
                ),
              ]),
              const SizedBox(height: 16),
              _card('Owner Account', Icons.manage_accounts_outlined, [
                const FieldLabel('Owner Name'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _owner,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: Validators.fullName,
                  decoration: authInputDecoration(hint: 'Owner full name', icon: Icons.person_outline),
                ),
                const SizedBox(height: 16),
                const FieldLabel('Owner Email (login)'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: Validators.email,
                  decoration: authInputDecoration(hint: 'owner@example.com', icon: Icons.mail_outline),
                ),
                const SizedBox(height: 16),
                const FieldLabel('Phone'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: Validators.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')),
                    LengthLimitingTextInputFormatter(12),
                  ],
                  decoration: authInputDecoration(hint: '300 1234567').copyWith(prefixText: '🇵🇰 +92  '),
                ),
                const SizedBox(height: 16),
                const FieldLabel('Initial Password'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _password,
                  obscureText: _hidePassword,
                  textInputAction: TextInputAction.done,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: Validators.password,
                  decoration: authInputDecoration(
                    hint: 'At least ${AppLimits.minPasswordLength} characters',
                    icon: Icons.lock_outline,
                    suffix: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Generate',
                          icon: const Icon(Icons.autorenew, color: AppColors.primary),
                          onPressed: _generatePassword,
                        ),
                        IconButton(
                          icon: Icon(
                              _hidePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              color: AppColors.textMuted),
                          onPressed: () => setState(() => _hidePassword = !_hidePassword),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _sendReset,
                  onChanged: (v) => setState(() => _sendReset = v),
                  title: const Text('Email a password-reset link to the owner',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  subtitle: const Text('Lets the owner choose their own password.',
                      style: TextStyle(fontSize: 11)),
                ),
              ]),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Create Restaurant',
                leadingIcon: Icons.add_business_outlined,
                loading: _loading,
                onPressed: _submit,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _loading ? null : () => Navigator.of(context).maybePop(),
                child: const Text('Cancel', style: TextStyle(color: Colors.black87)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(String title, IconData icon, List<Widget> children) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      );

  Widget _coordField(
      TextEditingController c, String label, String hint, double min, double max) {
    return TextFormField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]'))],
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (v) => Validators.coordinate(v, min: min, max: max, label: label.toLowerCase()),
      decoration: authInputDecoration(hint: hint).copyWith(labelText: label),
    );
  }
}
