import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import '../../config/api_config.dart';
import '../../config/app_theme.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/booking_service.dart';
import '../../widgets/common_widgets.dart';
import '../auth/login_screen.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});
  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  UserModel? _user;
  List _notifs = [];
  bool _loading = true;
  int _unread = 0;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final headers = await AuthService.authHeaders();
    final res  = await http.get(Uri.parse(ApiConfig.userProfile), headers: headers);
    final body = jsonDecode(res.body);
    if (body['status'] == true) {
      setState(() {
        _user   = UserModel.fromJson(body['data']);
        _notifs = body['data']['notifications'] ?? [];
        _unread = body['data']['unread_notifications'] ?? 0;
      });
    }
    setState(() => _loading = false);
  }

  Future<void> _uploadId() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final res = await BookingService.uploadIdProof(File(picked.path));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(res['message'] ?? ''),
        backgroundColor: res['status'] == true ? AppColors.success : AppColors.error,
      ));
    }
    if (res['status'] == true) _load();
  }

  Future<void> _markRead() async {
    final headers = await AuthService.authHeaders();
    await http.delete(Uri.parse(ApiConfig.userProfile), headers: headers);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          if (_unread > 0)
            IconButton(
              icon: Badge(label: Text('$_unread'), child: const Icon(Icons.notifications_rounded)),
              onPressed: () => _showNotifications(),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // Avatar
                  Container(
                    width: 90, height: 90,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AppColors.primary, Color(0xFFFF9A6C)]),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        (_user?.name ?? 'U')[0].toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(_user?.name ?? '', style: const TextStyle(color: AppColors.textPrimary, fontSize: 22, fontWeight: FontWeight.w700)),
                  Text(_user?.email ?? '', style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                  Text(_user?.phone ?? '', style: const TextStyle(color: AppColors.textHint, fontSize: 13)),
                  const SizedBox(height: 24),

                  // ID Proof
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
                    child: Row(
                      children: [
                        Icon(
                          _user?.idProof != null ? Icons.verified_rounded : Icons.badge_outlined,
                          color: _user?.idProof != null ? AppColors.success : AppColors.warning,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _user?.idProof != null ? 'ID Verified' : 'Upload ID Proof',
                                style: TextStyle(
                                  color: _user?.idProof != null ? AppColors.success : AppColors.warning,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                _user?.idProof != null ? 'Your identity has been verified' : 'Upload your Aadhaar / Driving License',
                                style: const TextStyle(color: AppColors.textHint, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        if (_user?.idProof == null)
                          TextButton(onPressed: _uploadId, child: const Text('Upload')),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Menu items
                  _menuItem(Icons.book_rounded, 'My Bookings', () => Navigator.pushNamed(context, '/bookings')),
                  _menuItem(Icons.notifications_rounded, 'Notifications ($_unread unread)', _showNotifications),
                  _menuItem(Icons.help_outline_rounded, 'Help & Support', () {}),
                  _menuItem(Icons.privacy_tip_outlined, 'Privacy Policy', () {}),
                  const SizedBox(height: 8),
                  _menuItem(Icons.logout_rounded, 'Logout', () async {
                    await AuthService.logout();
                    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                  }, color: AppColors.error),
                ],
              ),
            ),
    );
  }

  Widget _menuItem(IconData icon, String label, VoidCallback onTap, {Color? color}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: Icon(icon, color: color ?? AppColors.textSecondary, size: 22),
        title: Text(label, style: TextStyle(color: color ?? AppColors.textPrimary, fontSize: 15)),
        trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
        onTap: onTap,
      ),
    );
  }

  void _showNotifications() {
    _markRead();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text('Notifications', style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            Expanded(
              child: _notifs.isEmpty
                  ? const Center(child: Text('No notifications', style: TextStyle(color: AppColors.textSecondary)))
                  : ListView.builder(
                      itemCount: _notifs.length,
                      itemBuilder: (_, i) {
                        final n = _notifs[i];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(n['title'] ?? '', style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 4),
                              Text(n['message'] ?? '', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                              Text(n['created_at'] ?? '', style: const TextStyle(color: AppColors.textHint, fontSize: 11)),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
