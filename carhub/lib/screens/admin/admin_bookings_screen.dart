import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/booking_model.dart';
import '../../services/booking_service.dart';
import '../../widgets/common_widgets.dart';

class AdminBookingsScreen extends StatefulWidget {
  const AdminBookingsScreen({super.key});
  @override
  State<AdminBookingsScreen> createState() => _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends State<AdminBookingsScreen> {
  List<BookingModel> _bookings = [];
  bool _loading = false;
  String _status = 'all';
  final _statuses = ['all','pending','confirmed','delivered','returned','rejected'];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    _bookings = await BookingService.getAdminBookings(status: _status);
    setState(() => _loading = false);
  }

  Future<void> _doAction(int bookingId, String action, {String reason = ''}) async {
    final res = await BookingService.updateBookingStatus(bookingId: bookingId, action: action, reason: reason);
    final ok = res['status'] == true;
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(res['message'] ?? ''),
        backgroundColor: ok ? AppColors.success : AppColors.error,
      ));
    }
    _load();
  }

  Widget _actionButton(String label, Color color, VoidCallback onTap) {
    return Expanded(
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Text(label, style: const TextStyle(fontSize: 12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bookings')),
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
                    decoration: BoxDecoration(
                      color: sel ? AppColors.primary : AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(20),
                    ),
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
                    ? const Center(child: Text('No bookings found', style: TextStyle(color: AppColors.textSecondary)))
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
                                      Text('#${b.id} - ${b.carName ?? ''}',
                                          style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                                      BookingStatusBadge(status: b.status),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text('User: ${b.userName ?? ''} • ${b.userPhone ?? ''}',
                                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                                  Text('${b.startDate} → ${b.endDate} (${b.totalDays} days)',
                                      style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('₹${b.totalAmount}', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 18)),
                                      Text('Earning: ₹${b.adminEarning}', style: const TextStyle(color: AppColors.success, fontSize: 12)),
                                    ],
                                  ),
                                  if (b.notes?.isNotEmpty == true) ...[
                                    const SizedBox(height: 4),
                                    Text('Note: ${b.notes}', style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
                                  ],
                                  if (b.userPhone != null) ...[
                                    const SizedBox(height: 4),
                                    Text('Payment: ${b.paymentMethod.toUpperCase()} - ${b.paymentStatus.toUpperCase()}',
                                        style: const TextStyle(color: AppColors.textHint, fontSize: 11)),
                                  ],
                                  const SizedBox(height: 12),
                                  // Actions
                                  if (b.status == 'pending')
                                    Row(children: [
                                      _actionButton('Reject', AppColors.error, () => _doAction(b.id, 'reject')),
                                      const SizedBox(width: 10),
                                      _actionButton('Confirm', AppColors.success, () => _doAction(b.id, 'confirm')),
                                    ]),
                                  if (b.status == 'confirmed')
                                    _actionButton('Mark Delivered', AppColors.info, () => _doAction(b.id, 'delivered')),
                                  if (b.status == 'delivered')
                                    _actionButton('Mark Returned', AppColors.success, () => _doAction(b.id, 'returned')),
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
}
