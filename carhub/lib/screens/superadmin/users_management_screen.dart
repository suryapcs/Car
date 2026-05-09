import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common_widgets.dart';

class UsersManagementScreen extends StatefulWidget {
  const UsersManagementScreen({super.key});
  @override
  State<UsersManagementScreen> createState() => _UsersManagementScreenState();
}

class _UsersManagementScreenState extends State<UsersManagementScreen> {
  List _users = [];
  bool _loading = false;
  final _searchCtrl = TextEditingController();

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load({String search = ''}) async {
    setState(() => _loading = true);
    final headers = await AuthService.authHeaders();
    final uri = Uri.parse(ApiConfig.superAdminUsers).replace(queryParameters: {'search': search});
    final res  = await http.get(uri, headers: headers);
    final body = jsonDecode(res.body);
    setState(() { _users = body['status'] == true ? body['data'] : []; _loading = false; });
  }

  Future<void> _toggle(int userId, String currentStatus) async {
    final action = currentStatus == 'blocked' ? 'unblock' : 'block';
    final headers = await AuthService.authHeaders();
    await http.put(
      Uri.parse(ApiConfig.superAdminUsers),
      headers: headers,
      body: jsonEncode({'user_id': userId, 'action': action}),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Users Management')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => _load(search: v),
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                hintText: 'Search by name / email / phone',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _users.isEmpty
                    ? const Center(child: Text('No users found', style: TextStyle(color: AppColors.textSecondary)))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _users.length,
                        itemBuilder: (_, i) {
                          final u = _users[i];
                          final userId = int.tryParse(u['id']?.toString() ?? '0') ?? 0;
                          final isBlocked = u['status'] == 'blocked';
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14)),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: AppColors.primary.withOpacity(0.15),
                                  child: Text((u['name'] ?? 'U')[0].toUpperCase(),
                                      style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(u['name'] ?? '', style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                                      Text(u['email'] ?? '', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                      Text('Bookings: ${u['booking_count'] ?? 0}  •  Spent: ₹${u['total_spent'] ?? 0}',
                                          style: const TextStyle(color: AppColors.textHint, fontSize: 11)),
                                    ],
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => _toggle(userId, u['status'] ?? 'active'),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: isBlocked ? AppColors.success.withOpacity(0.1) : AppColors.error.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      isBlocked ? 'Unblock' : 'Block',
                                      style: TextStyle(
                                        color: isBlocked ? AppColors.success : AppColors.error,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
