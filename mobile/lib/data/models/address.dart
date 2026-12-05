class UserAddress {
  final String id;
  final String recipientName;
  final String phone;
  final String province;
  final String city;
  final String district;
  final String subdistrict;
  final String postalCode;
  final String addressDetail;
  final String? landmark;
  final bool isPrimary;

  const UserAddress({
    required this.id,
    required this.recipientName,
    required this.phone,
    required this.province,
    required this.city,
    required this.district,
    required this.subdistrict,
    required this.postalCode,
    required this.addressDetail,
    this.landmark,
    this.isPrimary = false,
  });

  String get formattedLine =>
      '$addressDetail, $subdistrict, $district, $city, $province $postalCode';

  UserAddress copyWith({
    String? id,
    String? recipientName,
    String? phone,
    String? province,
    String? city,
    String? district,
    String? subdistrict,
    String? postalCode,
    String? addressDetail,
    String? landmark,
    bool? isPrimary,
  }) {
    return UserAddress(
      id: id ?? this.id,
      recipientName: recipientName ?? this.recipientName,
      phone: phone ?? this.phone,
      province: province ?? this.province,
      city: city ?? this.city,
      district: district ?? this.district,
      subdistrict: subdistrict ?? this.subdistrict,
      postalCode: postalCode ?? this.postalCode,
      addressDetail: addressDetail ?? this.addressDetail,
      landmark: landmark ?? this.landmark,
      isPrimary: isPrimary ?? this.isPrimary,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'recipientName': recipientName,
        'phone': phone,
        'province': province,
        'city': city,
        'district': district,
        'subdistrict': subdistrict,
        'postalCode': postalCode,
        'addressDetail': addressDetail,
        'landmark': landmark,
        'isPrimary': isPrimary,
      };

  factory UserAddress.fromJson(Map<String, dynamic> json) {
    return UserAddress(
      id: (json['id'] ?? '').toString(),
      recipientName:
          (json['recipientName'] ?? json['recipient_name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      province: (json['province'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      district: (json['district'] ?? '').toString(),
      subdistrict: (json['subdistrict'] ?? '').toString(),
      postalCode: (json['postalCode'] ?? json['postal_code'] ?? '').toString(),
      addressDetail:
          (json['addressDetail'] ?? json['address_detail'] ?? '').toString(),
      landmark: json['landmark'] as String?,
      isPrimary: json['isPrimary'] == true || json['is_primary'] == true,
    );
  }
}
