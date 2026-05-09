import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:http/http.dart' as http;
import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common_widgets.dart';
import '../auth/login_screen.dart';
import 'my_cars_screen.dart';
import 'admin_bookings_screen.dart';
import 'earnings_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});
  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  Map _stats = {};
  List _chart = [];
  List _recent = [];
  bool _loading = true;
  int _selectedIndex = 0;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final headers = await AuthService.authHeaders();
      final res  = await http.get(Uri.parse(ApiConfig.adminDashboard), headers: headers);
      final body = jsonDecode(res.body);
      if (body['status'] == true) {
        setState(() {
          _stats  = body['data']['stats'] ?? {};
          _chart  = body['data']['chart'] ?? [];
          _recent = body['data']['recent_bookings'] ?? [];
        });
      }
    } catch (_) {}
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vendor Dashboard'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              await AuthService.logout();
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
            },
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (i) {
          setState(() => _selectedIndex = i);
          if (i == 1) Navigator.push(context, MaterialPageRoute(builder: (_) => const MyCarsScreen()));
          if (i == 2) Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminBookingsScreen()));
          if (i == 3) Navigator.push(context, MaterialPageRoute(builder: (_) => const EarningsScreen()));
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.directions_car_rounded), label: 'My Cars'),
          BottomNavigationBarItem(icon: Icon(Icons.book_rounded), label: 'Bookings'),
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet_rounded), label: 'Earnings'),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Earnings hero card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [AppColors.primary, Color(0xFFFF9A6C)]),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total Earnings', style: TextStyle(color: Colors.white70, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text('₹${_stats['total_earning'] ?? 0}',
                              style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 12),
                          Text('This month: ₹${_stats['monthly_earning'] ?? 0}',
                              style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    GridView.count(
                      shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.4,
                      children: [
                        StatCard(label: 'My Cars', value: '${_stats['total_cars'] ?? 0}', icon: Icons.directions_car_rounded),
                        StatCard(label: 'Available', value: '${_stats['available_cars'] ?? 0}', icon: Icons.check_circle_rounded, color: AppColors.success),
                        StatCard(label: 'Pending', value: '${_stats['pending_bookings'] ?? 0}', icon: Icons.pending_rounded, color: AppColors.warning),
                        StatCard(label: 'Total Trips', value: '${_stats['total_bookings'] ?? 0}', icon: Icons.map_rounded, color: AppColors.info),
                      ],
                    ),
                    const SizedBox(height: 24),
                    if (_chart.isNotEmpty) ...[
                      SectionHeader(title: 'Earnings (6 months)'),
                      const SizedBox(height: 12),
                      Container(
                        height: 180,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
                        child: BarChart(BarChartData(
                          gridData: FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (v, _) {
                                final idx = v.toInt();
                                if (idx < 0 || idx >= _chart.length) return const SizedBox();
                                return Text(_chart[idx]['month']?.toString() ?? '',
                                    style: const TextStyle(color: AppColors.textHint, fontSize: 9));
                              },
                            )),
                          ),
                          barGroups: List.generate(_chart.length, (i) => BarChartGroupData(
                            x: i,
                            barRods: [BarChartRodData(
                              toY: double.tryParse(_chart[i]['earning']?.toString() ?? '0') ?? 0,
                              color: AppColors.primary,
                              width: 20,
                              borderRadius: BorderRadius.circular(6),
                            )],
                          )),
                        )),
                      ),
                    ],
                    const SizedBox(height: 24),
                    if (_recent.isNotEmpty) ...[
                      SectionHeader(title: 'Recent Bookings',
                          actionLabel: 'See All',
                          onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminBookingsScreen()))),
                      const SizedBox(height: 12),
                      ..._recent.map((b) => Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14)),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(b['car_name'] ?? '', style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                                      Text('${b['user_name']} • ${b['start_date']}→${b['end_date']}',
                                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('₹${b['total_amount']}', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                                    BookingStatusBadge(status: b['status'] ?? ''),
                                  ],
                                ),
                              ],
                            ),
                          )),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}
