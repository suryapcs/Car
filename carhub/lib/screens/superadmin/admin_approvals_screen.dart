import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common_widgets.dart';

class AdminApprovalsScreen extends StatefulWidget {
  const AdminApprovalsScreen({super.key});
  @override
  State<AdminApprovalsScreen> createState() => _AdminApprovalsScreenState();
}

class _AdminApprovalsScreenState extends State<AdminApprovalsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  List _admins = [];
  bool _loading = false;
  String _status = 'pending';

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _tab.addListener(() {
      final statuses = ['pending', 'approved', 'rejected'];
      _status = statuses[_tab.index];
      _load();
    });
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final headers = await AuthService.authHeaders();
    final uri = Uri.parse(ApiConfig.superAdminAdmins)
        .replace(queryParameters: {'status': _status});
    final res = await http.get(uri, headers: headers);
    final body = jsonDecode(res.body);
    setState(() {
      _admins = body['status'] == true ? body['data'] : [];
      _loading = false;
    });
  }

  Future<void> _action(int adminId, String action, {String reason = ''}) async {
    final headers = await AuthService.authHeaders();
    await http.put(
      Uri.parse(ApiConfig.superAdminAdmins),
      headers: headers,
      body: jsonEncode({'admin_id': adminId, 'action': action, 'reason': reason}),
    );
    _load();
  }

  void _showRejectDialog(int adminId) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Reject Vendor', style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: ctrl,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(hintText: 'Reason for rejection'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              Navigator.pop(context);
              _action(adminId, 'reject', reason: ctrl.text);
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vendor Management'),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textHint,
          tabs: const [Tab(text: 'Pending'), Tab(text: 'Approved'), Tab(text: 'Rejected')],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _admins.isEmpty
              ? const Center(child: Text('No vendors found', style: TextStyle(color: AppColors.textSecondary)))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _admins.length,
                    itemBuilder: (_, i) {
                      final a = _admins[i];
                      final adminId = int.tryParse(a['id']?.toString() ?? '0') ?? 0;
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
                                Expanded(child: Text(a['name'] ?? '', style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 16))),
                                BookingStatusBadge(status: a['approval_status'] ?? 'pending'),
                              ],
                            ),
                            Text(a['email'] ?? '', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                            if (a['business_name'] != null)
                              Text('Biz: ${a['business_name']}', style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
                            if (_status == 'pending') ...[
                              const SizedBox(height: 12),
                              Row(children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => _showRejectDialog(adminId),
                                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.error, side: const BorderSide(color: AppColors.error)),
                                    child: const Text('Reject'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () => _action(adminId, 'approve'),
                                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                                    child: const Text('Approve'),
                                  ),
                                ),
                              ]),
                            ],
                            if (_status == 'approved')
                              TextButton.icon(
                                onPressed: () => _action(adminId, 'block'),
                                icon: const Icon(Icons.block_rounded, size: 16),
                                label: const Text('Block'),
                                style: TextButton.styleFrom(foregroundColor: AppColors.error),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
