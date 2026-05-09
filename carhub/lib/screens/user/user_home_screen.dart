import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/car_model.dart';
import '../../services/car_service.dart';
import '../../services/auth_service.dart';
import '../../widgets/common_widgets.dart';
import '../auth/login_screen.dart';
import 'car_detail_screen.dart';
import 'my_bookings_screen.dart';
import 'user_profile_screen.dart';

class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});
  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  List<CarModel> _cars = [];
  bool _loading = false;
  int _navIdx = 0;

  final _searchCtrl = TextEditingController();
  String _location = '', _fuel = '', _trans = '', _sort = 'price_asc';
  double _maxPrice = 0;

  @override
  void initState() { super.initState(); _search(); }

  Future<void> _search() async {
    setState(() => _loading = true);
    _cars = await CarService.searchCars(
      search: _searchCtrl.text.trim(),
      location: _location,
      fuelType: _fuel,
      transmission: _trans,
      maxPrice: _maxPrice,
      sortBy: _sort,
    );
    setState(() => _loading = false);
  }

  void _showFilters() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Filters', style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              TextField(
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(labelText: 'Location', prefixIcon: Icon(Icons.location_on_outlined)),
                onChanged: (v) => setS(() => _location = v),
              ),
              const SizedBox(height: 12),
              const Text('Fuel Type', style: TextStyle(color: AppColors.textSecondary)),
              Wrap(
                spacing: 8,
                children: ['','petrol','diesel','electric','hybrid'].map((f) => ChoiceChip(
                  label: Text(f.isEmpty ? 'All' : f),
                  selected: _fuel == f,
                  onSelected: (_) => setS(() => _fuel = f),
                )).toList(),
              ),
              const SizedBox(height: 8),
              const Text('Transmission', style: TextStyle(color: AppColors.textSecondary)),
              Wrap(
                spacing: 8,
                children: ['','manual','automatic'].map((t) => ChoiceChip(
                  label: Text(t.isEmpty ? 'All' : t),
                  selected: _trans == t,
                  onSelected: (_) => setS(() => _trans = t),
                )).toList(),
              ),
              const SizedBox(height: 8),
              const Text('Sort By', style: TextStyle(color: AppColors.textSecondary)),
              Wrap(
                spacing: 8,
                children: [
                  ['price_asc','Price ↑'],['price_desc','Price ↓'],['rating','Rating'],['newest','Newest']
                ].map((o) => ChoiceChip(
                  label: Text(o[1]),
                  selected: _sort == o[0],
                  onSelected: (_) => setS(() => _sort = o[0]),
                )).toList(),
              ),
              const SizedBox(height: 16),
              GradientButton(label: 'Apply Filters', onTap: () { Navigator.pop(context); _search(); }),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CarHub', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(icon: const Icon(Icons.tune_rounded), onPressed: _showFilters),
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
        currentIndex: _navIdx,
        onTap: (i) {
          setState(() => _navIdx = i);
          if (i == 1) Navigator.push(context, MaterialPageRoute(builder: (_) => const MyBookingsScreen()));
          if (i == 2) Navigator.push(context, MaterialPageRoute(builder: (_) => const UserProfileScreen()));
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.search_rounded), label: 'Explore'),
          BottomNavigationBarItem(icon: Icon(Icons.book_rounded), label: 'My Trips'),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onSubmitted: (_) => _search(),
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search cars by name or brand...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search_rounded, color: AppColors.primary),
                  onPressed: _search,
                ),
              ),
            ),
          ),
          // Results
          Expanded(
            child: _loading
                ? const ShimmerLoader()
                : _cars.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.directions_car_outlined, size: 64, color: AppColors.textHint),
                            SizedBox(height: 12),
                            Text('No cars found', style: TextStyle(color: AppColors.textSecondary, fontSize: 16)),
                            Text('Try different filters', style: TextStyle(color: AppColors.textHint, fontSize: 13)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _search,
                        color: AppColors.primary,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          itemCount: _cars.length,
                          itemBuilder: (_, i) => CarCard(
                            car: _cars[i],
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => CarDetailScreen(carId: _cars[i].id)),
                            ),
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
