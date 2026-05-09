import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/car_service.dart';
import '../../models/car_model.dart';
import '../../widgets/common_widgets.dart';
import '../../config/api_config.dart';
import 'package:cached_network_image/cached_network_image.dart';

class SaAllCarsScreen extends StatefulWidget {
  const SaAllCarsScreen({super.key});
  @override
  State<SaAllCarsScreen> createState() => _SaAllCarsScreenState();
}

class _SaAllCarsScreenState extends State<SaAllCarsScreen> {
  List<CarModel> _cars = [];
  bool _loading = false;
  final _searchCtrl = TextEditingController();

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load({String search = ''}) async {
    setState(() => _loading = true);
    _cars = await CarService.getAllCars(search: search);
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('All Cars')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => _load(search: v),
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                hintText: 'Search cars by name, brand, vendor...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _cars.isEmpty
                    ? const Center(child: Text('No cars found', style: TextStyle(color: AppColors.textSecondary)))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _cars.length,
                        itemBuilder: (_, i) {
                          final c = _cars[i];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(12),
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: c.primaryImage != null
                                    ? CachedNetworkImage(
                                        imageUrl: '${ApiConfig.uploadsUrl}/../${c.primaryImage}',
                                        width: 60, height: 60, fit: BoxFit.cover,
                                        errorWidget: (_, __, ___) => const Icon(Icons.directions_car_rounded, size: 40, color: AppColors.textHint),
                                      )
                                    : const Icon(Icons.directions_car_rounded, size: 40, color: AppColors.textHint),
                              ),
                              title: Text('${c.brand} ${c.name}',
                                  style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c.location, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                  Text('Vendor: ${c.vendorName ?? '-'}', style: const TextStyle(color: AppColors.textHint, fontSize: 11)),
                                ],
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('₹${c.pricePerDay.toStringAsFixed(0)}/d',
                                      style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                                  BookingStatusBadge(status: c.status),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
