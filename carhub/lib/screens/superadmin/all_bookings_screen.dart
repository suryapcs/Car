import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common_widgets.dart';

class AllBookingsScreen extends StatefulWidget {
  const AllBookingsScreen({super.key});
  @override
  State<AllBookingsScreen> createState() => _AllBookingsScreenState();
}

class _AllBookingsScreenState extends State<AllBookingsScreen> {
  List _bookings = [];
  bool _loading  = false;
  String _status = 'all';

  final _statuses = ['all','pending','confirmed','delivered','returned','rejected','cancelled'];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final headers = await AuthService.authHeaders();
    final uri = Uri.parse(ApiConfig.superAdminAllBookings).replace(queryParameters: {'status': _status});
    final res  = await http.get(uri, headers: headers);
    final body = jsonDecode(res.body);
    setState(() {
      _bookings = body['data']?['bookings'] ?? [];
      _loading  = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('All Bookings')),
      body: Column(
        children: [
          // Status filter chips
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: _statuses.length,
              itemBuilder: (_, i) {
                final s = _statuses[i];
                final selected = _status == s;
                return GestureDetector(
                  onTap: () { setState(() => _status = s); _load(); },
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(s.toUpperCase(),
                        style: TextStyle(
                          color: selected ? Colors.white : AppColors.textSecondary,
                          fontSize: 11, fontWeight: FontWeight.w600,
                        )),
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
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('#${b['id']} - ${b['car_name'] ?? ''}',
                                          style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                                      BookingStatusBadge(status: b['status'] ?? ''),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text('User: ${b['user_name']} | Vendor: ${b['admin_name']}',
                                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                  Text('${b['start_date']} → ${b['end_date']}  •  ${b['total_days']} days',
                                      style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('₹${b['total_amount']}', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                                      Text('Commission: ₹${b['commission_amount']}',
                                          style: const TextStyle(color: AppColors.secondary, fontSize: 12)),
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
}
