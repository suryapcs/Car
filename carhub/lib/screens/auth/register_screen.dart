import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common_widgets.dart';
import '../admin/pending_approval_screen.dart';
import '../user/user_home_screen.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  final _userForm  = GlobalKey<FormState>();
  final _adminForm = GlobalKey<FormState>();

  // User fields
  final _uName  = TextEditingController();
  final _uEmail = TextEditingController();
  final _uPhone = TextEditingController();
  final _uPass  = TextEditingController();

  // Admin fields
  final _aName  = TextEditingController();
  final _aEmail = TextEditingController();
  final _aPhone = TextEditingController();
  final _aPass  = TextEditingController();
  final _aBiz   = TextEditingController();
  final _aAddr  = TextEditingController();

  bool _uObscure = true, _aObscure = true, _loading = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _register({required bool isAdmin}) async {
    final valid = isAdmin ? _adminForm.currentState!.validate() : _userForm.currentState!.validate();
    if (!valid) return;
    setState(() => _loading = true);

    try {
      final res = await AuthService.register(
        name: isAdmin ? _aName.text.trim() : _uName.text.trim(),
        email: isAdmin ? _aEmail.text.trim() : _uEmail.text.trim(),
        phone: isAdmin ? _aPhone.text.trim() : _uPhone.text.trim(),
        password: isAdmin ? _aPass.text : _uPass.text,
        role: isAdmin ? 'admin' : 'user',
        businessName: _aBiz.text.trim(),
        address: _aAddr.text.trim(),
      );

      if (!mounted) return;
      if (res['status'] == true) {
        if (isAdmin) {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const PendingApprovalScreen()));
        } else {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const UserHomeScreen()));
        }
      } else {
        _snack(res['message'] ?? 'Registration failed', isError: true);
      }
    } catch (e) {
      _snack('Connection error. Check server.', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.error : AppColors.success,
    ));
  }

  Widget _field(TextEditingController c, String label, IconData icon,
      {bool obscure = false, VoidCallback? toggle, TextInputType? type, String? Function(String?)? validator}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        obscureText: obscure,
        keyboardType: type,
        style: const TextStyle(color: AppColors.textPrimary),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: toggle != null
              ? IconButton(
                  icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      color: AppColors.textHint),
                  onPressed: toggle,
                )
              : null,
        ),
        validator: validator ?? (v) => (v?.isEmpty ?? true) ? '$label required' : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
        ),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textHint,
          tabs: const [
            Tab(text: 'Rent a Car  🚗', icon: Icon(Icons.person_outline)),
            Tab(text: 'List My Car  🏢', icon: Icon(Icons.business_outlined)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          // ── User Registration ──────────────────────────────
          SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _userForm,
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  _field(_uName, 'Full Name', Icons.person_outline),
                  _field(_uEmail, 'Email', Icons.email_outlined, type: TextInputType.emailAddress,
                      validator: (v) => (!v!.contains('@')) ? 'Valid email required' : null),
                  _field(_uPhone, 'Phone Number', Icons.phone_outlined, type: TextInputType.phone),
                  _field(_uPass, 'Password', Icons.lock_outline, obscure: _uObscure,
                      toggle: () => setState(() => _uObscure = !_uObscure),
                      validator: (v) => (v!.length < 6) ? 'Min 6 characters' : null),
                  const SizedBox(height: 8),
                  GradientButton(
                    label: 'Create Account',
                    icon: Icons.person_add_rounded,
                    loading: _loading,
                    onTap: () => _register(isAdmin: false),
                  ),
                ],
              ),
            ),
          ),

          // ── Admin Registration ─────────────────────────────
          SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _adminForm,
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.warning.withOpacity(0.3)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline, color: AppColors.warning, size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Vendor registration requires Super Admin approval before you can list cars.',
                            style: TextStyle(color: AppColors.warning, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _field(_aName, 'Your Name', Icons.person_outline),
                  _field(_aEmail, 'Email', Icons.email_outlined, type: TextInputType.emailAddress,
                      validator: (v) => (!v!.contains('@')) ? 'Valid email required' : null),
                  _field(_aPhone, 'Phone Number', Icons.phone_outlined, type: TextInputType.phone),
                  _field(_aBiz, 'Business / Brand Name', Icons.business_outlined),
                  _field(_aAddr, 'Business Address', Icons.location_on_outlined),
                  _field(_aPass, 'Password', Icons.lock_outline, obscure: _aObscure,
                      toggle: () => setState(() => _aObscure = !_aObscure),
                      validator: (v) => (v!.length < 6) ? 'Min 6 characters' : null),
                  const SizedBox(height: 8),
                  GradientButton(
                    label: 'Submit for Approval',
                    icon: Icons.send_rounded,
                    loading: _loading,
                    onTap: () => _register(isAdmin: true),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
