import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common_widgets.dart';

class DisputesScreen extends StatefulWidget {
  const DisputesScreen({super.key});
  @override
  State<DisputesScreen> createState() => _DisputesScreenState();
}

class _DisputesScreenState extends State<DisputesScreen> {
  List _disputes = [];
  bool _loading  = false;
  String _status = 'open';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final headers = await AuthService.authHeaders();
    final uri = Uri.parse(ApiConfig.superAdminDisputes).replace(queryParameters: {'status': _status});
    final res  = await http.get(uri, headers: headers);
    final body = jsonDecode(res.body);
    setState(() { _disputes = body['status'] == true ? body['data'] : []; _loading = false; });
  }

  void _showResolveDialog(int disputeId) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Resolve Dispute', style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: ctrl,
          style: const TextStyle(color: AppColors.textPrimary),
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Resolution details...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final headers = await AuthService.authHeaders();
              await http.put(
                Uri.parse(ApiConfig.superAdminDisputes),
                headers: headers,
                body: jsonEncode({'dispute_id': disputeId, 'resolution': ctrl.text, 'status': 'resolved'}),
              );
              _load();
            },
            child: const Text('Resolve'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Disputes')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: ['open','in_review','resolved'].map((s) {
                final sel = _status == s;
                return GestureDetector(
                  onTap: () { setState(() => _status = s); _load(); },
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: sel ? AppColors.primary : AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(s.replaceAll('_', ' ').toUpperCase(),
                        style: TextStyle(color: sel ? Colors.white : AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _disputes.isEmpty
                    ? const Center(child: Text('No disputes', style: TextStyle(color: AppColors.textSecondary)))
                    : RefreshIndicator(
                        onRefresh: _load,
                        color: AppColors.primary,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _disputes.length,
                          itemBuilder: (_, i) {
                            final d = _disputes[i];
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
                                      Text('Booking #${d['booking_id']}',
                                          style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                                      BookingStatusBadge(status: d['status'] ?? 'open'),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text('Car: ${d['car_name'] ?? ''} | By: ${d['raised_by_name'] ?? ''}',
                                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                  const SizedBox(height: 8),
                                  Text(d['description'] ?? '', style: const TextStyle(color: AppColors.textHint, fontSize: 13)),
                                  if (d['resolution'] != null) ...[
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(color: AppColors.success.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                      child: Text('Resolution: ${d['resolution']}', style: const TextStyle(color: AppColors.success, fontSize: 12)),
                                    ),
                                  ],
                                  if (d['status'] != 'resolved') ...[
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton(
                                        onPressed: () => _showResolveDialog(int.tryParse(d['id']?.toString() ?? '0') ?? 0),
                                        child: const Text('Resolve Dispute'),
                                      ),
                                    ),
                                  ],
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
