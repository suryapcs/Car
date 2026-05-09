import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../config/app_theme.dart';
import '../../models/car_model.dart';
import '../../services/booking_service.dart';
import '../../widgets/common_widgets.dart';
import 'payment_screen.dart';

class BookingFormScreen extends StatefulWidget {
  final CarModel car;
  const BookingFormScreen({super.key, required this.car});
  @override
  State<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends State<BookingFormScreen> {
  DateTime? _start, _end;
  String _payMethod = 'cash';
  final _notesCtrl = TextEditingController();
  bool _loading = false;

  int get _days {
    if (_start == null || _end == null) return 0;
    return _end!.difference(_start!).inDays;
  }

  double get _total => _days * widget.car.pricePerDay;

  Future<void> _book() async {
    if (_start == null || _end == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please select start and end dates'),
        backgroundColor: AppColors.warning,
      ));
      return;
    }
    if (_days < 1) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Minimum 1 day booking required'),
        backgroundColor: AppColors.warning,
      ));
      return;
    }
    setState(() => _loading = true);
    try {
      final res = await BookingService.bookCar(
        carId: widget.car.id,
        startDate: _start!.toIso8601String().split('T').first,
        endDate: _end!.toIso8601String().split('T').first,
        paymentMethod: _payMethod,
        notes: _notesCtrl.text.trim(),
      );
      if (!mounted) return;
      if (res['status'] == true) {
        final bookingId = int.tryParse(res['data']['booking_id']?.toString() ?? '0') ?? 0;
        Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => PaymentScreen(bookingId: bookingId, amount: _total, method: _payMethod),
        ));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(res['message'] ?? 'Booking failed'),
          backgroundColor: AppColors.error,
        ));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Error: ${e.toString()}'),
        backgroundColor: AppColors.error,
      ));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Book Car')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Car summary
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  const Icon(Icons.directions_car_rounded, color: AppColors.primary, size: 36),
                  const SizedBox(width: 12),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${widget.car.brand} ${widget.car.name}',
                          style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                      Text('₹${widget.car.pricePerDay}/day • ${widget.car.location}',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    ],
                  )),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SectionHeader(title: 'Select Dates'),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
              child: TableCalendar(
                firstDay: DateTime.now(),
                lastDay: DateTime.now().add(const Duration(days: 365)),
                focusedDay: _start ?? DateTime.now(),
                rangeStartDay: _start,
                rangeEndDay: _end,
                rangeSelectionMode: RangeSelectionMode.toggledOn,
                calendarStyle: const CalendarStyle(
                  defaultTextStyle: TextStyle(color: AppColors.textPrimary),
                  weekendTextStyle: TextStyle(color: AppColors.textSecondary),
                  todayDecoration: BoxDecoration(color: AppColors.surfaceAlt, shape: BoxShape.circle),
                  rangeHighlightColor: Color(0x33FF6B35),
                  rangeStartDecoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                  rangeEndDecoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                  outsideDaysVisible: false,
                ),
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                  titleTextStyle: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                  leftChevronIcon: Icon(Icons.chevron_left, color: AppColors.primary),
                  rightChevronIcon: Icon(Icons.chevron_right, color: AppColors.primary),
                ),
                onRangeSelected: (start, end, _) => setState(() { _start = start; _end = end; }),
              ),
            ),
            const SizedBox(height: 20),
            SectionHeader(title: 'Payment Method'),
            const SizedBox(height: 12),
            Row(
              children: ['cash','card','upi','wallet'].map((m) {
                final sel = _payMethod == m;
                final icons = {'cash': Icons.money_rounded, 'card': Icons.credit_card_rounded, 'upi': Icons.qr_code_rounded, 'wallet': Icons.account_balance_wallet_rounded};
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _payMethod = m),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: sel ? AppColors.primary.withOpacity(0.15) : AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: sel ? AppColors.primary : Colors.transparent, width: 1.5),
                      ),
                      child: Column(children: [
                        Icon(icons[m], color: sel ? AppColors.primary : AppColors.textHint, size: 22),
                        const SizedBox(height: 4),
                        Text(m.toUpperCase(), style: TextStyle(color: sel ? AppColors.primary : AppColors.textHint, fontSize: 10, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notesCtrl,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(labelText: 'Notes (optional)', prefixIcon: Icon(Icons.note_outlined)),
            ),
            const SizedBox(height: 24),
            // Summary
            if (_days > 0)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Duration', style: TextStyle(color: AppColors.textSecondary)),
                    Text('$_days days', style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                  ]),
                  const SizedBox(height: 8),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Total Amount', style: TextStyle(color: AppColors.textSecondary)),
                    Text('₹${_total.toStringAsFixed(0)}', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 20)),
                  ]),
                ]),
              ),
            const SizedBox(height: 20),
            GradientButton(label: 'Confirm Booking', icon: Icons.check_circle_rounded, loading: _loading, onTap: _book),
          ],
        ),
      ),
    );
  }
}
