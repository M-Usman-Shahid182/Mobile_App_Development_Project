import 'package:flutter/material.dart';
import '../models/rider_profile.dart';
import '../services/admin_service.dart';
import '../utils/constants.dart';
import '../utils/validators.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/auth_widgets.dart';

class AdminRidersScreen extends StatefulWidget {
  const AdminRidersScreen({super.key});

  @override
  State<AdminRidersScreen> createState() => _AdminRidersScreenState();
}

class _AdminRidersScreenState extends State<AdminRidersScreen> {
  final _admin = AdminService();
  // Streams are created once; creating them in build() re-subscribes on every rebuild.
  late final _ridersStream = _admin.watchRiders();

  void _msg(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _addRider() async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _AddRiderSheet(admin: _admin),
    );
    if (added == true && mounted) _msg('Rider added');
  }

  Future<void> _seed() async {
    try {
      await _admin.seedSampleRiders();
      if (mounted) _msg('3 sample riders added');
    } catch (_) {
      if (mounted) _msg('Could not add the sample riders.');
    }
  }

  Future<void> _toggle(RiderProfile r, bool available) async {
    try {
      await _admin.setRiderAvailable(r.id, available);
    } catch (_) {
      if (mounted) _msg('Could not update ${r.name}.');
    }
  }

  Future<void> _delete(RiderProfile r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove ${r.name}?'),
        content: const Text('This rider will no longer be assigned to orders.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Remove')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _admin.deleteRider(r.id);
    } catch (_) {
      if (mounted) _msg('Could not remove ${r.name}.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addRider,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Rider', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: StreamBuilder<List<RiderProfile>>(
          stream: _ridersStream,
          builder: (context, snap) {
            final list = snap.data;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              children: [
                Row(
                  children: [
                    const Text('Riders',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 8),
                    if (list != null)
                      StatusPill('${list.where((r) => r.available).length} free of ${list.length}',
                          bg: const Color(0xFFD7F5E1), fg: AppColors.green),
                  ],
                ),
                const SizedBox(height: 4),
                const Text('A free rider is picked at random when a restaurant accepts an order.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                const SizedBox(height: 12),
                if (snap.hasError)
                  StreamErrorBox(snap.error!)
                else if (list == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 64),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (list.isEmpty)
                  EmptyState(
                    icon: Icons.two_wheeler,
                    title: 'No riders yet',
                    subtitle: 'Add riders so orders can be assigned.',
                    action: ElevatedButton(
                      onPressed: _seed,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                      child: const Text('Add 3 sample riders'),
                    ),
                  )
                else
                  ...list.map(_card),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _card(RiderProfile r) {
    final initials = r.name
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: const Color(0xFFFCD5E4),
                child: Text(initials,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: Color(0xFF4A0A24))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(r.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w800)),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.star, size: 14, color: AppColors.star),
                        Text('${r.rating}', style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                    Text('${r.vehicle} • ${r.plate}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    Text(r.phone,
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
                color: const Color(0xFFF8F5FC), borderRadius: BorderRadius.circular(10)),
            child: Row(
              children: [
                Switch(value: r.available, onChanged: (v) => _toggle(r, v)),
                Text(r.available ? 'Available' : 'On delivery',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: r.available ? AppColors.green : const Color(0xFF9A5B00))),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => _delete(r),
                  icon: Icon(Icons.delete_outline, size: 15, color: Colors.red.shade700),
                  label: Text('Remove',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.red.shade700)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AddRiderSheet extends StatefulWidget {
  final AdminService admin;
  const _AddRiderSheet({required this.admin});

  @override
  State<_AddRiderSheet> createState() => _AddRiderSheetState();
}

class _AddRiderSheetState extends State<_AddRiderSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _vehicle = TextEditingController();
  final _plate = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _vehicle, _plate]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.admin.addRider(
        name: _name.text,
        phone: '+92 ${Validators.normalizePhone(_phone.text)}',
        vehicle: _vehicle.text,
        plate: _plate.text,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not add the rider. Check your connection.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Add Rider',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              const FieldLabel('Full Name'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: Validators.fullName,
                decoration: authInputDecoration(hint: 'Rider name', icon: Icons.person_outline),
              ),
              const SizedBox(height: 12),
              const FieldLabel('Phone'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                validator: Validators.phone,
                decoration: authInputDecoration(hint: '300 1234567').copyWith(prefixText: '🇵🇰 +92  '),
              ),
              const SizedBox(height: 12),
              const FieldLabel('Vehicle'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _vehicle,
                textInputAction: TextInputAction.next,
                validator: (v) => Validators.requiredText(v, 'Vehicle', min: 3),
                decoration: authInputDecoration(hint: 'e.g. Red Honda CG 125', icon: Icons.two_wheeler),
              ),
              const SizedBox(height: 12),
              const FieldLabel('Number Plate'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _plate,
                textCapitalization: TextCapitalization.characters,
                validator: (v) => Validators.requiredText(v, 'Number plate', min: 3),
                decoration: authInputDecoration(hint: 'LHR-4821', icon: Icons.pin_outlined),
              ),
              const SizedBox(height: 16),
              PrimaryButton(label: 'Save Rider', loading: _saving, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
