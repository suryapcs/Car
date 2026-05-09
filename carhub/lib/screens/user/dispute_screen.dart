import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/booking_model.dart';
import '../../services/booking_service.dart';
import '../../widgets/common_widgets.dart';

class DisputeScreen extends StatefulWidget {
  final BookingModel booking;
  const DisputeScreen({super.key, required this.booking});
  @override
  State<DisputeScreen> createState() => _DisputeScreenState();
}

class _DisputeScreenState extends State<DisputeScreen> {
  final _ctrl = TextEditingController();
  bool _loading = false;

  Future<void> _submit() async {
    if (_ctrl.text.trim().length < 20) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please describe the issue in at least 20 characters'),
        backgroundColor: AppColors.warning,
      ));
      return;
    }
    setState(() => _loading = true);
    final res = await BookingService.raiseDispute(bookingId: widget.booking.id, description: _ctrl.text.trim());
    setState(() => _loading = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res['message'] ?? ''),
      backgroundColor: res['status'] == true ? AppColors.success : AppColors.error,
    ));
    if (res['status'] == true) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Raise a Dispute')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.error.withOpacity(0.1), borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.error.withOpacity(0.3))),
              child: const Row(children: [
                Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 24),
                SizedBox(width: 12),
                Expanded(child: Text(
                  'Disputes are reviewed by Super Admin. Please provide clear details of the issue.',
                  style: TextStyle(color: AppColors.error, fontSize: 13, height: 1.5),
                )),
              ]),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Booking Details', style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text('${widget.booking.carName ?? ''} — Booking #${widget.booking.id}',
                    style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                Text('${widget.booking.startDate} → ${widget.booking.endDate}',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                Text('Amount: ₹${widget.booking.totalAmount}',
                    style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
              ]),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _ctrl,
              maxLines: 6,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                labelText: 'Describe the Issue',
                hintText: 'Explain what went wrong with your booking or car experience...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),
            GradientButton(label: 'Submit Dispute', icon: Icons.gavel_rounded, loading: _loading, onTap: _submit),
          ],
        ),
      ),
    );
  }
}
