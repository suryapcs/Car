class UserModel {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String role;
  final String status;
  final String? profilePic;
  final String? idProof;
  final String? token;
  // Admin extra
  final String? businessName;
  final String? address;
  final String? approvalStatus;
  final String? rejectionReason;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.status,
    this.profilePic,
    this.idProof,
    this.token,
    this.businessName,
    this.address,
    this.approvalStatus,
    this.rejectionReason,
  });

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        id: int.tryParse(j['user_id']?.toString() ?? j['id']?.toString() ?? '0') ?? 0,
        name: j['name'] ?? '',
        email: j['email'] ?? '',
        phone: j['phone'] ?? '',
        role: j['role'] ?? 'user',
        status: j['status'] ?? 'active',
        profilePic: j['profile_pic'],
        idProof: j['id_proof'],
        token: j['token'],
        businessName: j['business_name'],
        address: j['address'],
        approvalStatus: j['approval_status'],
        rejectionReason: j['rejection_reason'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'role': role,
        'status': status,
        'profile_pic': profilePic,
        'id_proof': idProof,
        'token': token,
        'business_name': businessName,
        'address': address,
        'approval_status': approvalStatus,
      };

  bool get isSuperAdmin  => role == 'superadmin';
  bool get isAdmin       => role == 'admin';
  bool get isUser        => role == 'user';
  bool get isPending     => approvalStatus == 'pending';
  bool get isApproved    => approvalStatus == 'approved';
}
