class BookingModel {
  final int id;
  final int carId;
  final int userId;
  final int adminId;
  final String startDate;
  final String endDate;
  final int totalDays;
  final double totalAmount;
  final double commissionRate;
  final double commissionAmount;
  final double adminEarning;
  final String paymentStatus;
  final String paymentMethod;
  final String status;
  final String? notes;
  final String? createdAt;
  // Joined fields
  final String? carName;
  final String? carBrand;
  final String? carLocation;
  final String? carImage;
  final String? userName;
  final String? userEmail;
  final String? userPhone;
  final String? vendorName;
  final String? vendorPhone;
  final int? reviewId;
  final int? disputeId;

  const BookingModel({
    required this.id,
    required this.carId,
    required this.userId,
    required this.adminId,
    required this.startDate,
    required this.endDate,
    required this.totalDays,
    required this.totalAmount,
    required this.commissionRate,
    required this.commissionAmount,
    required this.adminEarning,
    required this.paymentStatus,
    required this.paymentMethod,
    required this.status,
    this.notes,
    this.createdAt,
    this.carName,
    this.carBrand,
    this.carLocation,
    this.carImage,
    this.userName,
    this.userEmail,
    this.userPhone,
    this.vendorName,
    this.vendorPhone,
    this.reviewId,
    this.disputeId,
  });

  factory BookingModel.fromJson(Map<String, dynamic> j) => BookingModel(
        id: int.tryParse(j['id']?.toString() ?? '0') ?? 0,
        carId: int.tryParse(j['car_id']?.toString() ?? '0') ?? 0,
        userId: int.tryParse(j['user_id']?.toString() ?? '0') ?? 0,
        adminId: int.tryParse(j['admin_id']?.toString() ?? '0') ?? 0,
        startDate: j['start_date'] ?? '',
        endDate: j['end_date'] ?? '',
        totalDays: int.tryParse(j['total_days']?.toString() ?? '0') ?? 0,
        totalAmount: double.tryParse(j['total_amount']?.toString() ?? '0') ?? 0,
        commissionRate: double.tryParse(j['commission_rate']?.toString() ?? '0') ?? 0,
        commissionAmount: double.tryParse(j['commission_amount']?.toString() ?? '0') ?? 0,
        adminEarning: double.tryParse(j['admin_earning']?.toString() ?? '0') ?? 0,
        paymentStatus: j['payment_status'] ?? 'pending',
        paymentMethod: j['payment_method'] ?? 'cash',
        status: j['status'] ?? 'pending',
        notes: j['notes'],
        createdAt: j['created_at'],
        carName: j['car_name'],
        carBrand: j['brand'] ?? j['car_brand'],
        carLocation: j['location'] ?? j['car_location'],
        carImage: j['car_image'],
        userName: j['user_name'],
        userEmail: j['user_email'],
        userPhone: j['user_phone'],
        vendorName: j['admin_name'] ?? j['vendor_name'],
        vendorPhone: j['admin_phone'] ?? j['vendor_phone'],
        reviewId: int.tryParse(j['review_id']?.toString() ?? ''),
        disputeId: int.tryParse(j['dispute_id']?.toString() ?? ''),
      );

  bool get canReview   => status == 'returned' && reviewId == null;
  bool get canDispute  => (status == 'returned' || status == 'delivered') && disputeId == null;
  bool get canCancel   => status == 'pending' || status == 'confirmed';
  bool get isPaid      => paymentStatus == 'paid';
}
