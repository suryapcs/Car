import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common_widgets.dart';

class CommissionScreen extends StatefulWidget {
  const CommissionScreen({super.key});
  @override
  State<CommissionScreen> createState() => _CommissionScreenState();
}

class _CommissionScreenState extends State<CommissionScreen> {
  Map? _current;
  List  _history = [];
  bool  _loading = false;
  double _selectedRate = 10;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final headers = await AuthService.authHeaders();
    final res  = await http.get(Uri.parse(ApiConfig.superAdminCommission), headers: headers);
    final body = jsonDecode(res.body);
    setState(() {
      _current  = body['data']?['current_rate'];
      _history  = body['data']?['history'] ?? [];
      _selectedRate = double.tryParse(_current?['rate']?.toString() ?? '10') ?? 10;
      _loading  = false;
    });
  }

  Future<void> _setCommission(double rate) async {
    final headers = await AuthService.authHeaders();
    final res  = await http.post(
      Uri.parse(ApiConfig.superAdminCommission),
      headers: headers,
      body: jsonEncode({'rate': rate}),
    );
    final body = jsonDecode(res.body);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(body['message'] ?? ''),
      backgroundColor: body['status'] == true ? AppColors.success : AppColors.error,
    ));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Commission Settings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Current rate card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AppColors.primary, Color(0xFFFF9A6C)]),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.percent_rounded, color: Colors.white, size: 40),
                        const SizedBox(height: 8),
                        Text('${_current?['rate'] ?? 10}%',
                            style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w800)),
                        const Text('Current Commission Rate',
                            style: TextStyle(color: Colors.white70, fontSize: 14)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text('Set New Rate', style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [5.0, 10.0, 15.0, 20.0].map((r) {
                      final sel = _selectedRate == r;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedRate = r),
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: sel ? AppColors.primary : AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: sel ? AppColors.primary : Colors.transparent, width: 2),
                          ),
                          child: Center(
                            child: Text('$r%',
                                style: TextStyle(
                                  color: sel ? Colors.white : AppColors.textSecondary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                )),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  GradientButton(
                    label: 'Apply Commission Rate',
                    icon: Icons.check_circle_rounded,
                    onTap: () => _setCommission(_selectedRate),
                  ),
                  const SizedBox(height: 28),
                  SectionHeader(title: 'History'),
                  const SizedBox(height: 12),
                  ..._history.map((h) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${h['rate']}%', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 18)),
                            Text('Set by ${h['set_by']}\n${h['created_at']}',
                                textAlign: TextAlign.right,
                                style: const TextStyle(color: AppColors.textHint, fontSize: 11)),
                          ],
                        ),
                      )),
                ],
              ),
            ),
    );
  }
}
