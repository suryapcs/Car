import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/booking_model.dart';
import '../../services/booking_service.dart';
import '../../widgets/common_widgets.dart';
import 'review_screen.dart';
import 'dispute_screen.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});
  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  List<BookingModel> _bookings = [];
  bool _loading = false;
  String _status = 'all';
  final _statuses = ['all','pending','confirmed','delivered','returned','cancelled'];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    _bookings = await BookingService.getMyBookings(status: _status);
    setState(() => _loading = false);
  }

  Future<void> _cancel(int id) async {
    final res = await BookingService.cancelBooking(id);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res['message'] ?? ''),
      backgroundColor: res['status'] == true ? AppColors.success : AppColors.error,
    ));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Bookings')),
      body: Column(
        children: [
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: _statuses.length,
              itemBuilder: (_, i) {
                final s = _statuses[i];
                final sel = _status == s;
                return GestureDetector(
                  onTap: () { setState(() => _status = s); _load(); },
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(color: sel ? AppColors.primary : AppColors.surfaceAlt, borderRadius: BorderRadius.circular(20)),
                    child: Text(s.toUpperCase(), style: TextStyle(color: sel ? Colors.white : AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _bookings.isEmpty
                    ? const Center(child: Text('No bookings yet', style: TextStyle(color: AppColors.textSecondary)))
                    : RefreshIndicator(
                        onRefresh: _load,
                        color: AppColors.primary,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _bookings.length,
                          itemBuilder: (_, i) {
                            final b = _bookings[i];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 14),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(child: Text(b.carName ?? 'Car #${b.carId}',
                                          style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 16))),
                                      BookingStatusBadge(status: b.status),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text('${b.startDate} → ${b.endDate} (${b.totalDays} days)',
                                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                                  if (b.carLocation != null)
                                    Text(b.carLocation!, style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('₹${b.totalAmount.toStringAsFixed(0)}',
                                          style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 18)),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: (b.isPaid ? AppColors.success : AppColors.warning).withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(b.isPaid ? 'PAID' : 'UNPAID',
                                            style: TextStyle(color: b.isPaid ? AppColors.success : AppColors.warning, fontSize: 11, fontWeight: FontWeight.w700)),
                                      ),
                                    ],
                                  ),
                                  if (b.vendorName != null) ...[
                                    const SizedBox(height: 4),
                                    Text('Vendor: ${b.vendorName}  •  ${b.vendorPhone ?? ''}',
                                        style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
                                  ],
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8, runSpacing: 8,
                                    children: [
                                      if (b.canCancel) _btn('Cancel', AppColors.error, () => _cancel(b.id)),
                                      if (b.canReview) _btn('Write Review', AppColors.secondary,
                                          () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => ReviewScreen(booking: b))); _load(); }),
                                      if (b.canDispute) _btn('Raise Dispute', AppColors.error,
                                          () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => DisputeScreen(booking: b))); _load(); }),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _btn(String label, Color color, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    ),
  );
}
