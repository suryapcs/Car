import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../models/car_model.dart';
import '../../services/car_service.dart';
import '../../widgets/common_widgets.dart';
import 'booking_form_screen.dart';

class CarDetailScreen extends StatefulWidget {
  final int carId;
  const CarDetailScreen({super.key, required this.carId});
  @override
  State<CarDetailScreen> createState() => _CarDetailScreenState();
}

class _CarDetailScreenState extends State<CarDetailScreen> {
  CarModel? _car;
  bool _loading = true;
  int _imgIdx = 0;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    _car = await CarService.getCarDetail(widget.carId);
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primary)));
    if (_car == null) return const Scaffold(body: Center(child: Text('Car not found')));
    final c = _car!;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Image gallery
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: c.images.isNotEmpty
                  ? PageView.builder(
                      itemCount: c.images.length,
                      onPageChanged: (i) => setState(() => _imgIdx = i),
                      itemBuilder: (_, i) => CachedNetworkImage(
                        imageUrl: '${ApiConfig.uploadsUrl}/../${c.images[i]}',
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => Container(color: AppColors.surfaceAlt, child: const Icon(Icons.directions_car_rounded, size: 64, color: AppColors.textHint)),
                      ),
                    )
                  : Container(color: AppColors.surfaceAlt, child: const Icon(Icons.directions_car_rounded, size: 80, color: AppColors.textHint)),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Page indicator
                  if (c.images.length > 1)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(c.images.length, (i) => Container(
                        width: i == _imgIdx ? 20 : 6, height: 6, margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: i == _imgIdx ? AppColors.primary : AppColors.textHint,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      )),
                    ),
                  const SizedBox(height: 16),
                  // Name + rating
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text('${c.brand} ${c.name}',
                          style: const TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.w700))),
                      Column(
                        children: [
                          Row(children: [
                            const Icon(Icons.star_rounded, color: AppColors.secondary, size: 18),
                            Text('${c.avgRating}', style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                          ]),
                          Text('${c.reviewCount} reviews', style: const TextStyle(color: AppColors.textHint, fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    const Icon(Icons.location_on_outlined, size: 16, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(c.location, style: const TextStyle(color: AppColors.textSecondary)),
                  ]),
                  const SizedBox(height: 16),

                  // Price
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AppColors.primary, Color(0xFFFF9A6C)]),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('Price per day', style: TextStyle(color: Colors.white70, fontSize: 12)),
                          Text('₹${c.pricePerDay.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                        ]),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text('KM Limit: ${c.kmLimit}/day', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          Text('Extra: ₹${c.extraKmCharge}/km', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        ]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Specs grid
                  SectionHeader(title: 'Car Specs'),
                  const SizedBox(height: 12),
                  GridView.count(
                    shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2, childAspectRatio: 2.5, mainAxisSpacing: 8, crossAxisSpacing: 8,
                    children: [
                      _spec(Icons.local_gas_station_rounded, 'Fuel', c.fuelType.toUpperCase()),
                      _spec(Icons.settings_rounded, 'Gear', c.transmission.toUpperCase()),
                      _spec(Icons.airline_seat_recline_normal_rounded, 'Seats', '${c.seats}'),
                      _spec(Icons.calendar_today_rounded, 'Year', '${c.modelYear}'),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Description
                  if (c.description.isNotEmpty) ...[
                    SectionHeader(title: 'About this Car'),
                    const SizedBox(height: 8),
                    Text(c.description, style: const TextStyle(color: AppColors.textSecondary, height: 1.6)),
                    const SizedBox(height: 20),
                  ],

                  // Vendor
                  SectionHeader(title: 'Vendor'),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.primary.withOpacity(0.15),
                          child: Text((c.vendorName ?? 'V')[0], style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(width: 12),
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(c.vendorName ?? '', style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                          Text(c.businessName ?? '', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                        ]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: c.status == 'available'
          ? Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              color: AppColors.surface,
              child: GradientButton(
                label: 'Book Now',
                icon: Icons.calendar_month_rounded,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BookingFormScreen(car: c))),
              ),
            )
          : Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              color: AppColors.surface,
              child: Container(
                height: 52, alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(14)),
                child: Text('Not Available', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w600, fontSize: 16)),
              ),
            ),
    );
  }

  Widget _spec(IconData icon, String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Icon(icon, color: AppColors.primary, size: 18),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(color: AppColors.textHint, fontSize: 10)),
            Text(value, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 13)),
          ]),
        ]),
      );
}
