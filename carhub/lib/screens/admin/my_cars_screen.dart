import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/car_service.dart';
import '../../models/car_model.dart';
import '../../widgets/common_widgets.dart';
import '../../config/api_config.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'add_edit_car_screen.dart';

class MyCarsScreen extends StatefulWidget {
  const MyCarsScreen({super.key});
  @override
  State<MyCarsScreen> createState() => _MyCarsScreenState();
}

class _MyCarsScreenState extends State<MyCarsScreen> {
  List<CarModel> _cars = [];
  bool _loading = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    _cars = await CarService.getAdminCars();
    setState(() => _loading = false);
  }

  Future<void> _delete(int carId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Remove Car', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('Are you sure you want to remove this car?', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await CarService.deleteCar(carId);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Cars')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddEditCarScreen()));
          _load();
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Car'),
        backgroundColor: AppColors.primary,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _cars.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.directions_car_outlined, size: 64, color: AppColors.textHint),
                      const SizedBox(height: 16),
                      const Text('No cars added yet', style: TextStyle(color: AppColors.textSecondary)),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () async {
                          await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddEditCarScreen()));
                          _load();
                        },
                        child: const Text('Add Your First Car'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _cars.length,
                    itemBuilder: (_, i) {
                      final c = _cars[i];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(18)),
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                              child: AspectRatio(
                                aspectRatio: 16 / 7,
                                child: c.primaryImage != null
                                    ? CachedNetworkImage(
                                        imageUrl: '${ApiConfig.uploadsUrl}/../${c.primaryImage}',
                                        fit: BoxFit.cover,
                                        errorWidget: (_, __, ___) => Container(color: AppColors.surfaceAlt, child: const Icon(Icons.directions_car_rounded, size: 48, color: AppColors.textHint)),
                                      )
                                    : Container(color: AppColors.surfaceAlt, child: const Icon(Icons.directions_car_rounded, size: 48, color: AppColors.textHint)),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('${c.brand} ${c.name}', style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
                                      BookingStatusBadge(status: c.status),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text('₹${c.pricePerDay}/day • ${c.location}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                                  Text('${c.totalBookings ?? 0} bookings • ⭐ ${c.avgRating.toStringAsFixed(1)}', style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: () async {
                                            await Navigator.push(context, MaterialPageRoute(builder: (_) => AddEditCarScreen(car: c)));
                                            _load();
                                          },
                                          icon: const Icon(Icons.edit_rounded, size: 16),
                                          label: const Text('Edit'),
                                          style: OutlinedButton.styleFrom(foregroundColor: AppColors.primary, side: const BorderSide(color: AppColors.primary)),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: () => _delete(c.id),
                                          icon: const Icon(Icons.delete_outline_rounded, size: 16),
                                          label: const Text('Remove'),
                                          style: OutlinedButton.styleFrom(foregroundColor: AppColors.error, side: const BorderSide(color: AppColors.error)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

extension on CarModel {
  int? get totalBookings => null; // loaded from API field
}
