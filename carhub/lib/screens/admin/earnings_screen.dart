import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:http/http.dart' as http;
import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common_widgets.dart';

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});
  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  Map _summary = {};
  List _monthly = [], _perCar = [];
  bool _loading = false;
  String _period = 'all';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final headers = await AuthService.authHeaders();
    final uri = Uri.parse(ApiConfig.adminEarnings).replace(queryParameters: {'period': _period});
    final res  = await http.get(uri, headers: headers);
    final body = jsonDecode(res.body);
    if (body['status'] == true) {
      setState(() {
        _summary = body['data']['summary'] ?? {};
        _monthly = body['data']['monthly'] ?? [];
        _perCar  = body['data']['per_car'] ?? [];
      });
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Earnings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : RefreshIndicator(
              onRefresh: _load,
              color: AppColors.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Period filter
                    Row(
                      children: ['all','month','year','week'].map((p) {
                        final sel = _period == p;
                        return GestureDetector(
                          onTap: () { setState(() => _period = p); _load(); },
                          child: Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: sel ? AppColors.primary : AppColors.surfaceAlt,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(p.toUpperCase(), style: TextStyle(color: sel ? Colors.white : AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w600)),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    // Summary cards
                    GridView.count(
                      shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.3,
                      children: [
                        StatCard(label: 'My Earnings', value: '₹${_summary['total_earning'] ?? 0}', icon: Icons.currency_rupee_rounded),
                        StatCard(label: 'Platform Cut', value: '₹${_summary['total_commission'] ?? 0}', icon: Icons.percent_rounded, color: AppColors.warning),
                        StatCard(label: 'Total Revenue', value: '₹${_summary['total_revenue'] ?? 0}', icon: Icons.bar_chart_rounded, color: AppColors.info),
                        StatCard(label: 'Paid Bookings', value: '${_summary['paid_bookings'] ?? 0}', icon: Icons.receipt_long_rounded, color: AppColors.success),
                      ],
                    ),
                    const SizedBox(height: 24),
                    if (_monthly.isNotEmpty) ...[
                      SectionHeader(title: 'Monthly Earnings'),
                      const SizedBox(height: 12),
                      Container(
                        height: 200,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
                        child: LineChart(LineChartData(
                          gridData: FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (v, _) {
                                final idx = v.toInt();
                                if (idx < 0 || idx >= _monthly.length) return const SizedBox();
                                return Text(_monthly[idx]['label']?.toString().split(' ').first ?? '',
                                    style: const TextStyle(color: AppColors.textHint, fontSize: 10));
                              },
                            )),
                          ),
                          lineBarsData: [LineChartBarData(
                            spots: List.generate(_monthly.length, (i) => FlSpot(i.toDouble(),
                                double.tryParse(_monthly[i]['earning']?.toString() ?? '0') ?? 0)),
                            isCurved: true,
                            color: AppColors.primary,
                            barWidth: 3,
                            belowBarData: BarAreaData(show: true, color: AppColors.primary.withOpacity(0.15)),
                            dotData: FlDotData(show: false),
                          )],
                        )),
                      ),
                    ],
                    if (_perCar.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      SectionHeader(title: 'Per Car Earnings'),
                      const SizedBox(height: 12),
                      ..._perCar.map((car) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${car['car_name']}', style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                                Text('${car['trips']} trips', style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
                              ],
                            ),
                            Text('₹${car['earning']}', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 16)),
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
