import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/booking_service.dart';
import '../../widgets/common_widgets.dart';
import 'my_bookings_screen.dart';

class PaymentScreen extends StatefulWidget {
  final int bookingId;
  final double amount;
  final String method;
  const PaymentScreen({super.key, required this.bookingId, required this.amount, required this.method});
  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String _method = '';
  bool _loading = false, _paid = false;
  String _txnId = '';
  final _cardName = TextEditingController();
  final _upiId = TextEditingController();

  @override
  void initState() { super.initState(); _method = widget.method; }

  Future<void> _pay() async {
    setState(() => _loading = true);
    final res = await BookingService.makePayment(
      bookingId: widget.bookingId,
      method: _method,
      cardName: _cardName.text.trim(),
      upiId: _upiId.text.trim(),
    );
    setState(() => _loading = false);
    if (res['status'] == true) {
      setState(() { _paid = true; _txnId = res['data']?['transaction_id'] ?? ''; });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? 'Payment failed'), backgroundColor: AppColors.error));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_paid) return _successScreen();
    return Scaffold(
      appBar: AppBar(title: const Text('Complete Payment')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.primary, Color(0xFFFF9A6C)]),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(children: [
                const Text('Amount to Pay', style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 8),
                Text('₹${widget.amount.toStringAsFixed(0)}',
                    style: const TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.w800)),
                Text('Booking #${widget.bookingId}', style: const TextStyle(color: Colors.white60, fontSize: 13)),
              ]),
            ),
            const SizedBox(height: 28),
            SectionHeader(title: 'Payment Method'),
            const SizedBox(height: 12),
            ...[
              ['cash', 'Cash on Delivery', Icons.money_rounded],
              ['card', 'Debit / Credit Card', Icons.credit_card_rounded],
              ['upi', 'UPI Payment', Icons.qr_code_rounded],
              ['wallet', 'Wallet', Icons.account_balance_wallet_rounded],
            ].map((m) {
              final sel = _method == m[0];
              return GestureDetector(
                onTap: () => setState(() => _method = m[0] as String),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: sel ? AppColors.primary.withOpacity(0.1) : AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: sel ? AppColors.primary : Colors.transparent, width: 1.5),
                  ),
                  child: Row(children: [
                    Icon(m[2] as IconData, color: sel ? AppColors.primary : AppColors.textHint, size: 24),
                    const SizedBox(width: 14),
                    Text(m[1] as String, style: TextStyle(color: sel ? AppColors.primary : AppColors.textPrimary, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    if (sel) const Icon(Icons.check_circle_rounded, color: AppColors.primary),
                  ]),
                ),
              );
            }),
            if (_method == 'card') ...[
              const SizedBox(height: 8),
              TextField(controller: _cardName, style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(labelText: 'Cardholder Name', prefixIcon: Icon(Icons.person_outline))),
              const SizedBox(height: 10),
              const TextField(style: TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(labelText: 'Card Number (Demo)', prefixIcon: Icon(Icons.credit_card_rounded))),
            ],
            if (_method == 'upi') ...[
              const SizedBox(height: 8),
              TextField(controller: _upiId, style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(labelText: 'UPI ID', prefixIcon: Icon(Icons.qr_code_rounded))),
            ],
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.info.withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.info.withOpacity(0.3))),
              child: const Row(children: [
                Icon(Icons.lock_outlined, color: AppColors.info, size: 16),
                SizedBox(width: 8),
                Expanded(child: Text('This is a simulated payment. No real money will be charged.', style: TextStyle(color: AppColors.info, fontSize: 12))),
              ]),
            ),
            const SizedBox(height: 20),
            GradientButton(label: 'Pay ₹${widget.amount.toStringAsFixed(0)}', icon: Icons.payment_rounded, loading: _loading, onTap: _pay),
          ],
        ),
      ),
    );
  }

  Widget _successScreen() => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(color: AppColors.success.withOpacity(0.15), shape: BoxShape.circle),
              child: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 56),
            ),
            const SizedBox(height: 24),
            const Text('Payment Successful!', style: TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text('₹${widget.amount.toStringAsFixed(0)} paid successfully', style: const TextStyle(color: AppColors.textSecondary)),
            if (_txnId.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(10)),
                child: Text('Transaction ID: $_txnId', style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
              ),
            ],
            const SizedBox(height: 32),
            GradientButton(
              label: 'View My Bookings',
              icon: Icons.book_rounded,
              onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MyBookingsScreen())),
            ),
          ],
        ),
      ),
    ),
  );
}
