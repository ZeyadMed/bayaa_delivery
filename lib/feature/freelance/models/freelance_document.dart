import '../../shared/models/driver_model.dart';

/// The 7 photos a freelance driver uploads. [field] is the multipart field
/// name, the same for `register` and `PUT documents`.
enum FreelanceDocument {
  personalPhoto('Image', 'صورة شخصية'),
  vehicleImage('VehicleImage', 'صورة المكنة'),
  nationalIdFront('NationalIdFront', 'البطاقة - وش'),
  nationalIdBack('NationalIdBack', 'البطاقة - ظهر'),
  drivingLicense('DrivingLicense', 'رخصة القيادة - وش'),
  vehicleLicenseFront('VehicleLicenseFront', 'رخصة المكنة - وش'),
  vehicleLicenseBack('VehicleLicenseBack', 'رخصة المكنة - ظهر');

  const FreelanceDocument(this.field, this.label);

  final String field;
  final String label;

  /// The uploaded photo's URL on [driver], if any.
  String? urlOf(DriverModel? driver) {
    final docs = driver?.documents;
    return switch (this) {
      personalPhoto => driver?.imageUrl,
      vehicleImage => docs?.vehicleImageUrl,
      nationalIdFront => docs?.nationalIdFrontUrl,
      nationalIdBack => docs?.nationalIdBackUrl,
      drivingLicense => docs?.drivingLicenseUrl,
      vehicleLicenseFront => docs?.vehicleLicenseFrontUrl,
      vehicleLicenseBack => docs?.vehicleLicenseBackUrl,
    };
  }
}

/// The vehicle types offered in the dropdown.
const List<String> freelanceVehicleTypes = ['موتوسيكل', 'عربية', 'عجلة'];
