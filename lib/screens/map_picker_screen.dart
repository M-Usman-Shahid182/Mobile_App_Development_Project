import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../utils/constants.dart';

class MapPickResult {
  final double lat;
  final double lng;
  final String? label;
  final String? address;
  final String? note;

  const MapPickResult({
    required this.lat,
    required this.lng,
    this.label,
    this.address,
    this.note,
  });
}

/// Interactive OpenStreetMap picker for either a restaurant location (coords only)
/// or a customer delivery address (label + address + note + coords).
class MapPickerScreen extends StatefulWidget {
  final double initialLat;
  final double initialLng;
  final String title;
  final bool includeAddressForm;
  final String? initialLabel;
  final String? initialAddress;
  final String? initialNote;

  const MapPickerScreen({
    super.key,
    this.initialLat = AppMapDefaults.defaultLat,
    this.initialLng = AppMapDefaults.defaultLng,
    this.title = 'Pick Location',
    this.includeAddressForm = false,
    this.initialLabel,
    this.initialAddress,
    this.initialNote,
  });

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  final _mapController = MapController();
  late LatLng _selected;
  bool _locating = false;

  late final TextEditingController _label;
  late final TextEditingController _address;
  late final TextEditingController _note;

  @override
  void initState() {
    super.initState();
    _selected = LatLng(widget.initialLat, widget.initialLng);
    _label = TextEditingController(text: widget.initialLabel ?? 'Home');
    _address = TextEditingController(text: widget.initialAddress ?? '');
    _note = TextEditingController(text: widget.initialNote ?? '');
  }

  @override
  void dispose() {
    _mapController.dispose();
    _label.dispose();
    _address.dispose();
    _note.dispose();
    super.dispose();
  }

  void _msg(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) _msg('Please turn on GPS / Location services.');
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (mounted) _msg('Location permission denied. Tap on the map to drop a pin.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      final pt = LatLng(pos.latitude, pos.longitude);
      if (!mounted) return;
      setState(() => _selected = pt);
      _mapController.move(pt, 15.5);
    } catch (_) {
      if (mounted) _msg('Could not read GPS location. Tap on the map to drop a pin.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _confirm() {
    if (widget.includeAddressForm && _address.text.trim().isEmpty) {
      _msg('Please enter a street/area address.');
      return;
    }
    Navigator.of(context).pop(
      MapPickResult(
        lat: _selected.latitude,
        lng: _selected.longitude,
        label: widget.includeAddressForm ? _label.text.trim() : null,
        address: widget.includeAddressForm ? _address.text.trim() : null,
        note: widget.includeAddressForm ? _note.text.trim() : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: 'My GPS location',
            onPressed: _locating ? null : _useCurrentLocation,
            icon: _locating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location, color: AppColors.primary),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _selected,
                    initialZoom: 14.0,
                    onTap: (_, point) => setState(() => _selected = point),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.quickbite',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _selected,
                          width: 48,
                          height: 48,
                          child: const Icon(
                            Icons.location_pin,
                            size: 46,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  top: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.touch_app, size: 18, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Tap anywhere on the map to move the pin '
                            '(${_selected.latitude.toStringAsFixed(4)}, '
                            '${_selected.longitude.toStringAsFixed(4)})',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.includeAddressForm) ...[
                    Row(
                      children: [
                        SizedBox(
                          width: 110,
                          child: TextField(
                            controller: _label,
                            decoration: const InputDecoration(
                              labelText: 'Label',
                              hintText: 'Home',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _address,
                            decoration: const InputDecoration(
                              labelText: 'Street / Sector / House #',
                              hintText: 'Sector Y, DHA Phase 3, Lahore',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _note,
                      decoration: const InputDecoration(
                        labelText: 'Rider instructions (optional)',
                        hintText: 'e.g. Ring doorbell twice',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _confirm,
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Confirm Location',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
