class CarModel {
  final int id;
  final int adminId;
  final String name;
  final String brand;
  final int modelYear;
  final String fuelType;
  final String transmission;
  final int seats;
  final double pricePerDay;
  final int kmLimit;
  final double extraKmCharge;
  final String location;
  final String description;
  final String status;
  final bool isActive;
  final String? primaryImage;
  final double avgRating;
  final int reviewCount;
  final List<String> images;
  // Vendor info (from search)
  final String? vendorName;
  final String? vendorPhone;
  final String? businessName;

  const CarModel({
    required this.id,
    required this.adminId,
    required this.name,
    required this.brand,
    required this.modelYear,
    required this.fuelType,
    required this.transmission,
    required this.seats,
    required this.pricePerDay,
    required this.kmLimit,
    required this.extraKmCharge,
    required this.location,
    this.description = '',
    this.status = 'available',
    this.isActive = true,
    this.primaryImage,
    this.avgRating = 0.0,
    this.reviewCount = 0,
    this.images = const [],
    this.vendorName,
    this.vendorPhone,
    this.businessName,
  });

  factory CarModel.fromJson(Map<String, dynamic> j) {
    final imgList = j['images'] as List?;
    return CarModel(
      id: int.tryParse(j['id']?.toString() ?? '0') ?? 0,
      adminId: int.tryParse(j['admin_id']?.toString() ?? '0') ?? 0,
      name: j['name'] ?? '',
      brand: j['brand'] ?? '',
      modelYear: int.tryParse(j['model_year']?.toString() ?? '0') ?? 0,
      fuelType: j['fuel_type'] ?? 'petrol',
      transmission: j['transmission'] ?? 'manual',
      seats: int.tryParse(j['seats']?.toString() ?? '5') ?? 5,
      pricePerDay: double.tryParse(j['price_per_day']?.toString() ?? '0') ?? 0,
      kmLimit: int.tryParse(j['km_limit']?.toString() ?? '200') ?? 200,
      extraKmCharge: double.tryParse(j['extra_km_charge']?.toString() ?? '0') ?? 0,
      location: j['location'] ?? '',
      description: j['description'] ?? '',
      status: j['status'] ?? 'available',
      isActive: (j['is_active']?.toString() ?? '1') == '1',
      primaryImage: j['primary_image'],
      avgRating: double.tryParse(j['avg_rating']?.toString() ?? '0') ?? 0,
      reviewCount: int.tryParse(j['review_count']?.toString() ?? '0') ?? 0,
      images: imgList?.map((e) => e['image_path']?.toString() ?? '').toList() ?? [],
      vendorName: j['vendor_name'],
      vendorPhone: j['vendor_phone'],
      businessName: j['business_name'],
    );
  }
}
