import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import '../../config/app_theme.dart';
import '../../models/booking_model.dart';
import '../../services/booking_service.dart';
import '../../widgets/common_widgets.dart';

class ReviewScreen extends StatefulWidget {
  final BookingModel booking;
  const ReviewScreen({super.key, required this.booking});
  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  int _rating = 5;
  final _ctrl = TextEditingController();
  bool _loading = false;

  Future<void> _submit() async {
    if (_ctrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please write a comment'), backgroundColor: AppColors.warning));
      return;
    }
    setState(() => _loading = true);
    final res = await BookingService.submitReview(bookingId: widget.booking.id, rating: _rating, comment: _ctrl.text.trim());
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
      appBar: AppBar(title: const Text('Write a Review')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
              child: Column(
                children: [
                  const Icon(Icons.star_rounded, color: AppColors.secondary, size: 48),
                  const SizedBox(height: 12),
                  Text('Rate your experience with\n${widget.booking.carName ?? 'this car'}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 20),
                  RatingBar.builder(
                    initialRating: 5,
                    minRating: 1,
                    itemCount: 5,
                    itemSize: 40,
                    itemBuilder: (_, __) => const Icon(Icons.star_rounded, color: AppColors.secondary),
                    onRatingUpdate: (r) => setState(() => _rating = r.toInt()),
                  ),
                  const SizedBox(height: 8),
                  Text('$_rating / 5 stars', style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _ctrl,
              maxLines: 4,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                labelText: 'Your Review',
                hintText: 'Share your experience with this car and vendor...',
                prefixIcon: Icon(Icons.rate_review_rounded),
              ),
            ),
            const SizedBox(height: 24),
            GradientButton(label: 'Submit Review', icon: Icons.send_rounded, loading: _loading, onTap: _submit),
          ],
        ),
      ),
    );
  }
}
