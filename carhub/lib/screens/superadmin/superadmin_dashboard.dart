import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:http/http.dart' as http;
import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common_widgets.dart';
import '../auth/login_screen.dart';
import 'admin_approvals_screen.dart';
import 'all_bookings_screen.dart';
import 'commission_screen.dart';
import 'disputes_screen.dart';
import 'users_management_screen.dart';
import 'sa_all_cars_screen.dart';

class SuperAdminDashboard extends StatefulWidget {
  const SuperAdminDashboard({super.key});
  @override
  State<SuperAdminDashboard> createState() => _SuperAdminDashboardState();
}

class _SuperAdminDashboardState extends State<SuperAdminDashboard> {
  Map<String, dynamic> _stats = {};
  List _monthly = [];
  bool _loading = true;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() => _loading = true);
    try {
      final headers = await AuthService.authHeaders();
      final res     = await http.get(Uri.parse(ApiConfig.superAdminDashboard), headers: headers);
      final body    = jsonDecode(res.body);
      if (body['status'] == true) {
        setState(() {
          _stats   = body['data']['stats'] ?? {};
          _monthly = body['data']['monthly_chart'] ?? [];
        });
      }
    } catch (_) {}
    setState(() => _loading = false);
  }

  void _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  Widget _buildNav() {
    final items = [
      const BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: 'Dashboard'),
      const BottomNavigationBarItem(icon: Icon(Icons.people_alt_rounded), label: 'Vendors'),
      const BottomNavigationBarItem(icon: Icon(Icons.book_rounded), label: 'Bookings'),
      const BottomNavigationBarItem(icon: Icon(Icons.gavel_rounded), label: 'Disputes'),
    ];
    return BottomNavigationBar(
      currentIndex: _selectedIndex,
      onTap: (i) {
        setState(() => _selectedIndex = i);
        if (i == 1) Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminApprovalsScreen()));
        if (i == 2) Navigator.push(context, MaterialPageRoute(builder: (_) => const AllBookingsScreen()));
        if (i == 3) Navigator.push(context, MaterialPageRoute(builder: (_) => const DisputesScreen()));
      },
      items: items,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Super Admin'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadDashboard),
          IconButton(icon: const Icon(Icons.logout_rounded), onPressed: _logout),
        ],
      ),
      bottomNavigationBar: _buildNav(),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _loadDashboard,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    const Text('Platform Overview',
                        style: TextStyle(color: AppColors.textPrimary, fontSize: 22, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('Commission: ${_stats['commission_rate'] ?? 10}%',
                        style: const TextStyle(color: AppColors.primary, fontSize: 13)),
                    const SizedBox(height: 20),

                    // Stats Grid
                    GridView.count(
                      shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12,
                      childAspectRatio: 1.3,
                      children: [
                        StatCard(label: 'Total Earnings', value: '₹${_stats['total_earnings'] ?? 0}', icon: Icons.currency_rupee_rounded, color: AppColors.primary),
                        StatCard(label: 'Total Users', value: '${_stats['total_users'] ?? 0}', icon: Icons.person_rounded, color: AppColors.info),
                        StatCard(label: 'Total Vendors', value: '${_stats['total_admins'] ?? 0}', icon: Icons.business_rounded, color: AppColors.secondary),
                        StatCard(label: 'Pending Approvals', value: '${_stats['pending_admins'] ?? 0}', icon: Icons.pending_actions_rounded, color: AppColors.warning),
                        StatCard(label: 'Total Cars', value: '${_stats['total_cars'] ?? 0}', icon: Icons.directions_car_rounded, color: Colors.tealAccent.shade400),
                        StatCard(label: 'Open Disputes', value: '${_stats['open_disputes'] ?? 0}', icon: Icons.gavel_rounded, color: AppColors.error),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Quick Actions
                    SectionHeader(title: 'Quick Actions'),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _actionBtn(Icons.percent_rounded, 'Commission', AppColors.primary,
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CommissionScreen()))),
                        const SizedBox(width: 12),
                        _actionBtn(Icons.people_rounded, 'Users', AppColors.info,
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UsersManagementScreen()))),
                        const SizedBox(width: 12),
                        _actionBtn(Icons.directions_car_rounded, 'All Cars', AppColors.secondary,
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SaAllCarsScreen()))),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // Earnings chart
                    if (_monthly.isNotEmpty) ...[
                      SectionHeader(title: 'Monthly Commission'),
                      const SizedBox(height: 16),
                      Container(
                        height: 200,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: LineChart(
                          LineChartData(
                            gridData: FlGridData(show: false),
                            titlesData: FlTitlesData(
                              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (v, meta) {
                                    final idx = v.toInt();
                                    if (idx < 0 || idx >= _monthly.length) return const SizedBox();
                                    final label = _monthly[idx]['month']?.toString().split(' ').first ?? '';
                                    return Text(label, style: const TextStyle(color: AppColors.textHint, fontSize: 10));
                                  },
                                ),
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            lineBarsData: [
                              LineChartBarData(
                                spots: List.generate(_monthly.length, (i) {
                                  final v = double.tryParse(_monthly[i]['commission']?.toString() ?? '0') ?? 0;
                                  return FlSpot(i.toDouble(), v);
                                }),
                                isCurved: true,
                                color: AppColors.primary,
                                barWidth: 3,
                                belowBarData: BarAreaData(
                                  show: true,
                                  color: AppColors.primary.withOpacity(0.15),
                                ),
                                dotData: FlDotData(show: false),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _actionBtn(IconData icon, String label, Color color, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 6),
              Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
