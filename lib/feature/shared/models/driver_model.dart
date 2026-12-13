import 'package:equatable/equatable.dart';

import '../utils/formatters.dart';

/// Review status of a freelance account. Store drivers have none.
enum FreelanceStatus {
  pending('Pending', 'تحت المراجعة'),
  approved('Approved', 'مفعّل'),
  rejected('Rejected', 'مرفوض'),
  suspended('Suspended', 'موقوف');

  const FreelanceStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static FreelanceStatus? fromApi(dynamic value) {
    final s = value?.toString().toLowerCase() ?? '';
    for (final status in values) {
      if (status.apiValue.toLowerCase() == s) return status;
    }
    return null;
  }
}

/// The freelance driver's uploaded documents (full URLs).
class FreelanceDocuments extends Equatable {
  final String? vehicleImageUrl;
  final String? nationalIdFrontUrl;
  final String? nationalIdBackUrl;
  final String? drivingLicenseUrl;
  final String? vehicleLicenseFrontUrl;
  final String? vehicleLicenseBackUrl;

  const FreelanceDocuments({
    this.vehicleImageUrl,
    this.nationalIdFrontUrl,
    this.nationalIdBackUrl,
    this.drivingLicenseUrl,
    this.vehicleLicenseFrontUrl,
    this.vehicleLicenseBackUrl,
  });

  factory FreelanceDocuments.fromJson(
    Map<String, dynamic> json,
  ) => FreelanceDocuments(
    vehicleImageUrl: resolveImageUrl(parseString(json['vehicleImageUrl'])),
    nationalIdFrontUrl: resolveImageUrl(
      parseString(json['nationalIdFrontUrl']),
    ),
    nationalIdBackUrl: resolveImageUrl(parseString(json['nationalIdBackUrl'])),
    drivingLicenseUrl: resolveImageUrl(parseString(json['drivingLicenseUrl'])),
    vehicleLicenseFrontUrl: resolveImageUrl(
      parseString(json['vehicleLicenseFrontUrl']),
    ),
    vehicleLicenseBackUrl: resolveImageUrl(
      parseString(json['vehicleLicenseBackUrl']),
    ),
  );

  @override
  List<Object?> get props => [
    vehicleImageUrl,
    nationalIdFrontUrl,
    nationalIdBackUrl,
    drivingLicenseUrl,
    vehicleLicenseFrontUrl,
    vehicleLicenseBackUrl,
  ];
}

/// The driver account: `DriverDto` (store driver) or the freelance driver
/// object. The freelance-only fields are null for a store driver, and
/// [vendorId]/[vendorName] are empty for a freelance one.
class DriverModel extends Equatable {
  final int id;
  final int vendorId;
  final String? vendorName;
  final String fullName;
  final String phoneNumber;
  final String? vehicleType;
  final String? vehiclePlate;
  final String? imageUrl;
  final bool isActive;
  final bool isAvailable;
  final double? latitude;
  final double? longitude;
  final DateTime? locationUpdatedAt;
  final DateTime? createdAt;
  final DateTime? lastLoginAt;
  final int activeOrdersCount;

  /// Only returned by `auth/login` (and freelance `register`).
  final String? token;

  // Freelance only.
  final String? nationalId;
  final FreelanceStatus? status;

  /// Why the account was rejected or suspended.
  final String? statusReason;
  final DateTime? reviewedAt;
  final FreelanceDocuments? documents;

  const DriverModel({
    required this.id,
    required this.vendorId,
    required this.fullName,
    required this.phoneNumber,
    this.vendorName,
    this.vehicleType,
    this.vehiclePlate,
    this.imageUrl,
    this.isActive = true,
    this.isAvailable = false,
    this.latitude,
    this.longitude,
    this.locationUpdatedAt,
    this.createdAt,
    this.lastLoginAt,
    this.activeOrdersCount = 0,
    this.token,
    this.nationalId,
    this.status,
    this.statusReason,
    this.reviewedAt,
    this.documents,
  });

  factory DriverModel.fromJson(Map<String, dynamic> json) => DriverModel(
    id: parseInt(json['id']),
    vendorId: parseInt(json['vendorId']),
    vendorName: parseString(json['vendorName']),
    fullName: parseString(json['fullName']) ?? '',
    phoneNumber: parseString(json['phoneNumber']) ?? '',
    vehicleType: parseString(json['vehicleType']),
    vehiclePlate: parseString(json['vehiclePlate']),
    imageUrl: resolveImageUrl(parseString(json['imageUrl'])),
    isActive: json['isActive'] != false,
    isAvailable: json['isAvailable'] == true,
    latitude: parseDouble(json['latitude']),
    longitude: parseDouble(json['longitude']),
    locationUpdatedAt: parseApiDate(json['locationUpdatedAt']),
    createdAt: parseApiDate(json['createdAt']),
    lastLoginAt: parseApiDate(json['lastLoginAt']),
    activeOrdersCount: parseInt(json['activeOrdersCount']),
    token: parseString(json['token']),
    nationalId: parseString(json['nationalId']),
    status: FreelanceStatus.fromApi(json['status']),
    statusReason: parseString(json['statusReason']),
    reviewedAt: parseApiDate(json['reviewedAt']),
    documents: json['documents'] is Map
        ? FreelanceDocuments.fromJson(
            Map<String, dynamic>.from(json['documents'] as Map),
          )
        : null,
  );

  /// `أ` from `أحمد سمير`, for the avatar placeholder.
  String get initial => fullName.trim().isEmpty ? '؟' : fullName.trim()[0];

  /// `أحمد` from `أحمد سمير`.
  String get firstName => fullName.trim().split(' ').first;

  DriverModel copyWith({
    bool? isAvailable,
    String? imageUrl,
    int? activeOrdersCount,
  }) => DriverModel(
    id: id,
    vendorId: vendorId,
    vendorName: vendorName,
    fullName: fullName,
    phoneNumber: phoneNumber,
    vehicleType: vehicleType,
    vehiclePlate: vehiclePlate,
    imageUrl: imageUrl ?? this.imageUrl,
    isActive: isActive,
    isAvailable: isAvailable ?? this.isAvailable,
    latitude: latitude,
    longitude: longitude,
    locationUpdatedAt: locationUpdatedAt,
    createdAt: createdAt,
    lastLoginAt: lastLoginAt,
    activeOrdersCount: activeOrdersCount ?? this.activeOrdersCount,
    token: token,
    nationalId: nationalId,
    status: status,
    statusReason: statusReason,
    reviewedAt: reviewedAt,
    documents: documents,
  );

  @override
  List<Object?> get props => [
    id,
    vendorId,
    vendorName,
    fullName,
    phoneNumber,
    vehicleType,
    vehiclePlate,
    imageUrl,
    isActive,
    isAvailable,
    activeOrdersCount,
    lastLoginAt,
    nationalId,
    status,
    statusReason,
    reviewedAt,
    documents,
  ];
}
