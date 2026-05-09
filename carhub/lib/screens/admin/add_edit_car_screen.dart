import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/app_theme.dart';
import '../../models/car_model.dart';
import '../../services/car_service.dart';
import '../../widgets/common_widgets.dart';

class AddEditCarScreen extends StatefulWidget {
  final CarModel? car;
  const AddEditCarScreen({super.key, this.car});
  @override
  State<AddEditCarScreen> createState() => _AddEditCarScreenState();
}

class _AddEditCarScreenState extends State<AddEditCarScreen> {
  final _fk       = GlobalKey<FormState>();
  final _name     = TextEditingController();
  final _brand    = TextEditingController();
  final _year     = TextEditingController();
  final _price    = TextEditingController();
  final _km       = TextEditingController();
  final _extra    = TextEditingController();
  final _location = TextEditingController();
  final _desc     = TextEditingController();
  final _seats    = TextEditingController();

  String _fuel   = 'petrol';
  String _trans  = 'manual';
  String _status = 'available';

  // Store XFile + preloaded bytes for web-safe image preview
  final List<XFile>     _xFiles  = [];
  final List<Uint8List> _imgBytes = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.car != null) {
      final c = widget.car!;
      _name.text     = c.name;
      _brand.text    = c.brand;
      _year.text     = c.modelYear.toString();
      _price.text    = c.pricePerDay.toString();
      _km.text       = c.kmLimit.toString();
      _extra.text    = c.extraKmCharge.toString();
      _location.text = c.location;
      _desc.text     = c.description;
      _seats.text    = c.seats.toString();

      // Normalise fuel/trans to match dropdown items
      _fuel  = ['petrol','diesel','electric','hybrid'].contains(c.fuelType.toLowerCase())
               ? c.fuelType.toLowerCase() : 'petrol';
      _trans = ['manual','automatic'].contains(c.transmission.toLowerCase())
               ? c.transmission.toLowerCase() : 'manual';
      // 'booked' is not an editable status → map to 'available'
      _status = c.status == 'unavailable' ? 'unavailable' : 'available';
    }
  }

  // ─── Pick images (web-safe) ───────────────────────────────
  Future<void> _pickImages() async {
    final picked = await ImagePicker().pickMultiImage();
    if (picked.isEmpty) return;
    final bytes = await Future.wait(picked.map((x) => x.readAsBytes()));
    setState(() {
      _xFiles.addAll(picked);
      _imgBytes.addAll(bytes);
    });
  }

  // ─── Save ────────────────────────────────────────────────
  Future<void> _save() async {
    if (!_fk.currentState!.validate()) return;
    setState(() => _loading = true);

    final data = {
      'name': _name.text.trim(),
      'brand': _brand.text.trim(),
      'model_year': _year.text.trim(),
      'fuel_type': _fuel,
      'transmission': _trans,
      'seats': _seats.text.trim(),
      'price_per_day': _price.text.trim(),
      'km_limit': _km.text.trim(),
      'extra_km_charge': _extra.text.trim(),
      'location': _location.text.trim(),
      'description': _desc.text.trim(),
      'status': _status,
    };

    try {
      Map<String, dynamic> res;
      if (widget.car != null) {
        data['car_id'] = widget.car!.id.toString();
        res = await CarService.updateCar(data);
      } else {
        res = await CarService.addCar(data);
        // Upload images for new cars (skip on web — server upload needs multipart)
        if (res['status'] == true && _xFiles.isNotEmpty && !kIsWeb) {
          final carId = int.tryParse(res['data']['car_id']?.toString() ?? '0') ?? 0;
          for (int i = 0; i < _xFiles.length; i++) {
            // ignore: avoid_dynamic_calls
            await CarService.uploadCarImageWeb(
              carId: carId,
              xfile: _xFiles[i],
              isPrimary: i == 0,
            );
          }
        }
      }
      if (!mounted) return;
      final ok = res['status'] == true;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(res['message'] ?? (ok ? 'Saved!' : 'Error')),
        backgroundColor: ok ? AppColors.success : AppColors.error,
      ));
      if (ok) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppColors.error,
        ));
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  // ─── Helpers ─────────────────────────────────────────────
  Widget _field(TextEditingController c, String label, IconData icon,
      {TextInputType? kt, String? Function(String?)? validator}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: c,
          keyboardType: kt,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
          validator: validator ?? (v) => (v?.trim().isEmpty ?? true) ? '$label required' : null,
        ),
      );

  Widget _dd<T>(String label, T val, List<T> items, ValueChanged<T?> cb) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: DropdownButtonFormField<T>(
          value: val,
          dropdownColor: AppColors.surface,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: InputDecoration(labelText: label),
          items: items
              .map((i) => DropdownMenuItem(value: i, child: Text(i.toString())))
              .toList(),
          onChanged: cb,
        ),
      );

  // ─── Image preview widget (web-safe) ─────────────────────
  Widget _imagePreview() {
    if (_imgBytes.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_photo_alternate_rounded, color: AppColors.primary, size: 28),
            SizedBox(height: 4),
            Text('Tap to pick images', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ],
        ),
      );
    }
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      itemCount: _imgBytes.length,
      itemBuilder: (_, i) => Padding(
        padding: const EdgeInsets.all(6),
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              // ✅ Image.memory works on both web and mobile
              child: Image.memory(_imgBytes[i], width: 70, height: 70, fit: BoxFit.cover),
            ),
            Positioned(
              top: 0, right: 0,
              child: GestureDetector(
                onTap: () => setState(() { _xFiles.removeAt(i); _imgBytes.removeAt(i); }),
                child: Container(
                  width: 20, height: 20,
                  decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle),
                  child: const Icon(Icons.close, size: 13, color: Colors.white),
                ),
              ),
            ),
            if (i == 0)
              Positioned(
                bottom: 6, left: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
                  child: const Text('Cover', style: TextStyle(color: Colors.white, fontSize: 9)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.car != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Car' : 'Add New Car')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _fk,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _field(_name, 'Car Name', Icons.drive_file_rename_outline_rounded),
              _field(_brand, 'Brand', Icons.business_rounded),
              _field(_year, 'Model Year', Icons.calendar_today_rounded,
                  kt: TextInputType.number,
                  validator: (v) {
                    final yr = int.tryParse(v ?? '');
                    if (yr == null || yr < 1990 || yr > 2030) return 'Enter valid year (1990–2030)';
                    return null;
                  }),
              _field(_price, 'Price per Day (₹)', Icons.currency_rupee_rounded,
                  kt: TextInputType.number),
              _field(_km, 'KM Limit / Day', Icons.speed_rounded, kt: TextInputType.number),
              _field(_extra, 'Extra KM Charge (₹)', Icons.add_road_rounded,
                  kt: TextInputType.number),
              _field(_seats, 'Number of Seats', Icons.airline_seat_recline_normal_rounded,
                  kt: TextInputType.number),
              _field(_location, 'Location / City', Icons.location_on_outlined),
              _dd('Fuel Type', _fuel, ['petrol','diesel','electric','hybrid'],
                  (v) => setState(() => _fuel = v!)),
              _dd('Transmission', _trans, ['manual','automatic'],
                  (v) => setState(() => _trans = v!)),
              _dd('Status', _status, ['available','unavailable'],
                  (v) => setState(() => _status = v!)),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: TextFormField(
                  controller: _desc,
                  maxLines: 3,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                    prefixIcon: Icon(Icons.description_outlined),
                    alignLabelWithHint: true,
                  ),
                ),
              ),

              // ── Image picker (new cars only) ───────────────
              if (!isEdit) ...[
                const Text('Car Images',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 14,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _pickImages,
                  child: Container(
                    height: 90,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                    ),
                    child: _imagePreview(),
                  ),
                ),
                if (_imgBytes.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${_imgBytes.length} image(s) selected — first is cover photo',
                      style: const TextStyle(color: AppColors.success, fontSize: 12),
                    ),
                  ),
                const SizedBox(height: 14),
              ],

              const SizedBox(height: 8),
              GradientButton(
                label: isEdit ? 'Update Car' : 'Add Car',
                icon: isEdit ? Icons.save_rounded : Icons.add_rounded,
                loading: _loading,
                onTap: _save,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
