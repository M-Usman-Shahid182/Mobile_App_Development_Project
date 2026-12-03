import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../models/menu_product.dart';
import '../services/restaurant_service.dart';
import '../services/storage_service.dart';
import '../utils/constants.dart';
import '../utils/supabase_config.dart';
import '../utils/validators.dart';
import '../widgets/auth_widgets.dart';

/// Add a new menu item (product == null) or edit an existing one.
/// Pops with a [MenuFormResult] (saved or deleted), or null on cancel.
class ItemFormScreen extends StatefulWidget {
  final MenuProduct? product;
  final String? restaurantId;
  final String? nextSku;
  const ItemFormScreen({
    super.key,
    this.product,
    this.restaurantId,
    this.nextSku,
  });

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _price;
  late final TextEditingController _promo;
  late final TextEditingController _prep;
  late final TextEditingController _description;
  late String _category;
  late bool _available;
  late bool _halal;
  late bool _bestseller;
  String? _imageUrl; // current photo
  String? _originalImageUrl; // photo the item had when the form opened
  bool _uploading = false;
  bool _saving = false;
  final _storage = StorageService();
  final _restaurants = RestaurantService();
  final _picker = ImagePicker();

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _title = TextEditingController(text: p?.name ?? '');
    _price = TextEditingController(text: p == null ? '' : '${p.price}');
    _promo = TextEditingController(text: p?.promoPrice == null ? '' : '${p!.promoPrice}');
    _prep = TextEditingController(text: p?.prepTime ?? '15-20');
    _description = TextEditingController(text: p?.description ?? '');
    _category = p?.category ?? AppStrings.menuCategories.first;
    _available = p?.inStock ?? true;
    _halal = p?.halal ?? true;
    _bestseller = p?.bestseller ?? false;
    _imageUrl = p?.imageUrl;
    _originalImageUrl = p?.imageUrl;
  }

  @override
  void dispose() {
    _title.dispose();
    _price.dispose();
    _promo.dispose();
    _prep.dispose();
    _description.dispose();
    super.dispose();
  }

  void _msg(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final promo = _promo.text.trim();
      final sku = (widget.product?.sku.isNotEmpty ?? false)
          ? widget.product!.sku
          : (widget.nextSku ?? 'ITEM-01');
      final product = MenuProduct(
        id: widget.product?.id ?? '',
        sku: sku,
        name: _title.text.trim(),
        category: _category,
        price: int.parse(_price.text.trim()),
        promoPrice: promo.isEmpty ? null : int.parse(promo),
        prepTime: _prep.text.trim().isEmpty ? '15-20' : _prep.text.trim(),
        description: _description.text.trim(),
        inStock: _available,
        halal: _halal,
        bestseller: _bestseller,
        imageUrl: _imageUrl,
      );
      if (widget.restaurantId != null && widget.restaurantId!.isNotEmpty) {
        await _restaurants.saveMenuItem(
          restaurantId: widget.restaurantId!,
          item: product,
          existingId: widget.product?.id,
        );
      }
      // The photo this item used to have is no longer needed.
      if (_originalImageUrl != null && _originalImageUrl != _imageUrl) {
        await _storage.deleteByUrl(_originalImageUrl!);
      }
      if (!mounted) return;
      Navigator.of(context).pop(MenuFormResult.saved(product));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _msg('Could not save item: $e');
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this item?'),
        content: const Text('This permanently removes it from your menu.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      setState(() => _saving = true);
      try {
        final rid = widget.restaurantId;
        final pid = widget.product?.id;
        if (rid != null && rid.isNotEmpty && pid != null && pid.isNotEmpty) {
          await _restaurants.deleteMenuItem(rid, pid);
        }
        if (_originalImageUrl != null) await _storage.deleteByUrl(_originalImageUrl!);
        if (!mounted) return;
        Navigator.of(context).pop(const MenuFormResult.deleted());
      } catch (e) {
        if (!mounted) return;
        setState(() => _saving = false);
        _msg('Could not delete item: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(_isEdit ? 'Edit Menu Item' : 'Add New Item',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _imageCard(),
              const SizedBox(height: 16),
              _detailsCard(),
              const SizedBox(height: 16),
              _flagsCard(),
              if (_isEdit) ...[
                const SizedBox(height: 16),
                _deleteCard(),
              ],
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Save Item',
                leadingIcon: Icons.cloud_upload_outlined,
                loading: _saving,
                onPressed: _uploading || _saving ? null : _save,
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close, size: 18, color: Colors.black87),
                label: const Text('Cancel',
                    style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- image upload ----------
  Future<void> _pickImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    try {
      // imageQuality / maxWidth compress the photo before it is uploaded.
      final picked = await _picker.pickImage(source: source, imageQuality: 80, maxWidth: 1280);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > SupabaseConfig.maxImageBytes) {
        _msg('Image is too large (max 2 MB). Pick a smaller photo.');
        return;
      }
      if (!mounted) return;
      setState(() => _uploading = true);

      final ext = picked.path.contains('.') ? picked.path.split('.').last : 'jpg';
      final url = await _storage.uploadMenuImage(
        bytes: bytes,
        folder: FirebaseAuth.instance.currentUser?.uid ?? 'menu',
        extension: ext,
      );

      // Replacing an unsaved upload: the earlier one is now useless.
      final previous = _imageUrl;
      if (previous != null && previous != _originalImageUrl) {
        await _storage.deleteByUrl(previous);
      }
      if (!mounted) return;
      setState(() {
        _imageUrl = url;
        _uploading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _uploading = false);
      _msg('Could not upload the image. Check your connection and try again.');
    }
  }

  Future<void> _removeImage() async {
    final url = _imageUrl;
    setState(() => _imageUrl = null);
    // A saved photo is deleted when the item is saved; an unsaved upload right away.
    if (url != null && url != _originalImageUrl) await _storage.deleteByUrl(url);
  }

  // ---------- sections ----------
  Widget _card(List<Widget> children) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );

  Widget _label(String text, {bool required = false, String? hint}) => Row(
        children: [
          Text.rich(TextSpan(
            text: text,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            children: [
              if (required)
                const TextSpan(text: ' *', style: TextStyle(color: AppColors.primary)),
            ],
          )),
          const Spacer(),
          if (hint != null)
            Text(hint, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
        ],
      );

  Widget _sectionTitle(IconData icon, String text) => Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        ],
      );

  Widget _imageCard() => _card([
        Row(
          children: [
            const Text.rich(TextSpan(
              text: 'Item Image',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              children: [TextSpan(text: ' *', style: TextStyle(color: AppColors.primary))],
            )),
            const Spacer(),
            if (_imageUrl != null)
              Row(
                children: const [
                  Icon(Icons.cloud_done_outlined, size: 14, color: AppColors.green),
                  SizedBox(width: 4),
                  Text('Uploaded',
                      style: TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.green)),
                ],
              ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 180,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  color: AppColors.chip,
                  alignment: Alignment.center,
                  child: _imageUrl == null
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.add_photo_alternate_outlined,
                                size: 44, color: AppColors.textMuted),
                            SizedBox(height: 6),
                            Text('No image yet',
                                style: TextStyle(color: AppColors.textMuted)),
                          ],
                        )
                      : Image.network(
                          _imageUrl!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          loadingBuilder: (ctx, child, progress) => progress == null
                              ? child
                              : const Center(child: CircularProgressIndicator()),
                          errorBuilder: (_, _, _) => Text(emojiForCategory(_category),
                              style: const TextStyle(fontSize: 84)),
                        ),
                ),
                if (_imageUrl != null) ...[
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                          color: Colors.white, borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.image_outlined, size: 14, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Text(_imageUrl!.split('/').last,
                              style: const TextStyle(fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: InkWell(
                      onTap: _uploading ? null : _removeImage,
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.red.shade700,
                        child: const Icon(Icons.delete_outline, size: 18, color: Colors.white),
                      ),
                    ),
                  ),
                ],
                if (_uploading)
                  Container(
                    color: Colors.black38,
                    alignment: Alignment.center,
                    child: const CircularProgressIndicator(color: Colors.white),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: _uploading ? null : _pickImage,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
                color: const Color(0xFFEDEBEF), borderRadius: BorderRadius.circular(10)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.add_photo_alternate_outlined,
                    size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(_imageUrl == null ? 'Add Image' : 'Change Image',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ]);

  Widget _detailsCard() => _card([
        _sectionTitle(Icons.restaurant_menu, 'Menu Item Details'),
        const SizedBox(height: 16),
        _label('Item Title', required: true, hint: 'Required'),
        const SizedBox(height: 8),
        TextFormField(
          controller: _title,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (v) => Validators.requiredText(v, 'Title', min: 3),
          decoration: authInputDecoration(hint: 'e.g. The Firehouse Burger'),
        ),
        const SizedBox(height: 16),
        _label('Category', required: true),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _category,
          items: [
            for (final c in AppStrings.menuCategories)
              DropdownMenuItem(value: c, child: Text(c)),
          ],
          onChanged: (v) => setState(() => _category = v ?? _category),
          decoration: authInputDecoration(hint: 'Choose a category'),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Price (PKR)', required: true),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: Validators.price,
                    decoration: authInputDecoration(hint: '0').copyWith(prefixText: 'Rs.  '),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Promo Price (Opt.)'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _promo,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: (v) => Validators.promoPrice(v, _price.text),
                    decoration: authInputDecoration(hint: '0').copyWith(prefixText: 'Rs.  '),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _label('Prep Duration'),
        const SizedBox(height: 8),
        TextFormField(
          controller: _prep,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.next,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: Validators.prepTime,
          decoration: authInputDecoration(hint: '15-20', icon: Icons.schedule)
              .copyWith(suffixText: 'mins  '),
        ),
        const SizedBox(height: 16),
        _label('Description', required: true, hint: 'Max 3 lines'),
        const SizedBox(height: 8),
        TextFormField(
          controller: _description,
          maxLines: 3,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (v) => Validators.requiredText(v, 'Description', min: 10),
          decoration: authInputDecoration(hint: 'Describe the ingredients and taste'),
        ),
      ]);

  Widget _flagsCard() => _card([
        _sectionTitle(Icons.toggle_on_outlined, 'Flags & Attributes'),
        const SizedBox(height: 12),
        _flagRow(
          icon: Icons.storefront_outlined,
          iconBg: const Color(0xFFD7F0E3),
          iconColor: AppColors.green,
          title: 'Available for Order',
          subtitle: 'Shows active in Gulberg branch menu',
          control: Switch(value: _available, onChanged: (v) => setState(() => _available = v)),
        ),
        const SizedBox(height: 10),
        _flagRow(
          icon: Icons.verified_outlined,
          iconBg: const Color(0xFFD7F0E3),
          iconColor: AppColors.green,
          title: '100% Halal Certified',
          subtitle: 'Verified sourcing badge',
          control: Checkbox(
            value: _halal,
            activeColor: AppColors.primary,
            onChanged: (v) => setState(() => _halal = v ?? false),
          ),
        ),
        const SizedBox(height: 10),
        _flagRow(
          icon: Icons.star_border,
          iconBg: const Color(0xFFFFE9B8),
          iconColor: const Color(0xFF9A5B00),
          title: 'Mark as Bestseller',
          subtitle: 'Highlights item with a badge on the mobile app',
          control: Checkbox(
            value: _bestseller,
            activeColor: AppColors.primary,
            onChanged: (v) => setState(() => _bestseller = v ?? false),
          ),
        ),
      ]);

  Widget _flagRow({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Widget control,
  }) =>
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: const Color(0xFFF3EEFA), borderRadius: BorderRadius.circular(12)),
        child: Row(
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
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(subtitle,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ],
              ),
            ),
            control,
          ],
        ),
      );

  Widget _deleteCard() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: const Color(0xFFFFD9DC),
              child: Icon(Icons.delete_outline, color: Colors.red.shade700),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Delete this item',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, color: Colors.red.shade700)),
                  const Text('Permanently remove from menu',
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline, size: 16),
              label: const Text('Delete'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFD9DC),
                foregroundColor: Colors.red.shade700,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      );
}