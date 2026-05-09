class ApiConfig {
  // ✅ Change this to your machine's local IP when testing on physical device
  // For emulator: use 10.0.2.2 instead of localhost
  static const String baseUrl = 'http://localhost/Car/carhub_server';

  // Auth
  static const String register = '$baseUrl/auth/register.php';
  static const String login    = '$baseUrl/auth/login.php';

  // Super Admin
  static const String superAdminDashboard  = '$baseUrl/superadmin/dashboard.php';
  static const String superAdminAdmins     = '$baseUrl/superadmin/admins.php';
  static const String superAdminUsers      = '$baseUrl/superadmin/users.php';
  static const String superAdminAllCars    = '$baseUrl/superadmin/all_cars.php';
  static const String superAdminAllBookings= '$baseUrl/superadmin/all_bookings.php';
  static const String superAdminCommission = '$baseUrl/superadmin/commission.php';
  static const String superAdminDisputes   = '$baseUrl/superadmin/disputes.php';

  // Admin
  static const String adminDashboard   = '$baseUrl/admin/dashboard.php';
  static const String adminCars        = '$baseUrl/admin/cars.php';
  static const String adminUploadImage = '$baseUrl/admin/upload_image.php';
  static const String adminBookings    = '$baseUrl/admin/bookings.php';
  static const String adminEarnings    = '$baseUrl/admin/earnings.php';

  // User
  static const String searchCars  = '$baseUrl/user/search_cars.php';
  static const String carDetail   = '$baseUrl/user/car_detail.php';
  static const String bookCar     = '$baseUrl/user/book_car.php';
  static const String myBookings  = '$baseUrl/user/my_bookings.php';
  static const String payment     = '$baseUrl/user/payment.php';
  static const String userProfile = '$baseUrl/user/profile.php';
  static const String review      = '$baseUrl/user/review.php';
  static const String dispute     = '$baseUrl/user/dispute.php';
  static const String uploadId    = '$baseUrl/user/upload_id.php';

  // Uploads base URL
  static const String uploadsUrl = '$baseUrl/uploads';
}
