import 'package:bayaa_delivery/core/local/session_manager.dart';
import 'package:bayaa_delivery/feature/freelance/models/available_order_model.dart';
import 'package:bayaa_delivery/feature/freelance/models/freelance_document.dart';
import 'package:bayaa_delivery/feature/freelance/presentation/logic/freelance_form_cubit.dart';
import 'package:bayaa_delivery/feature/shared/data/driver_endpoints.dart';
import 'package:bayaa_delivery/feature/shared/models/driver_model.dart';
import 'package:bayaa_delivery/feature/shared/models/order_model.dart';
import 'package:bayaa_delivery/feature/shared/models/paged_result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DriverModel (freelance)', () {
    test('parses status, reason and documents', () {
      final d = DriverModel.fromJson({
        'id': 7,
        'fullName': 'أحمد سمير',
        'phoneNumber': '01012345678',
        'nationalId': '29001011234567',
        'vehicleType': 'موتوسيكل',
        'vehiclePlate': 'س ط ر 123',
        'imageUrl': '/uploads/me.jpg',
        'status': 'Rejected',
        'statusReason': 'صورة البطاقة مش واضحة',
        'reviewedAt': '2026-12-01T10:00:00',
        'isAvailable': false,
        'documents': {
          'vehicleImageUrl': 'https://x.test/v.jpg',
          'nationalIdFrontUrl': '/uploads/f.jpg',
        },
      });
      expect(d.status, FreelanceStatus.rejected);
      expect(d.statusReason, 'صورة البطاقة مش واضحة');
      expect(d.nationalId, '29001011234567');
      expect(d.reviewedAt, isNotNull);
      expect(d.documents?.vehicleImageUrl, 'https://x.test/v.jpg');
      expect(d.documents?.nationalIdFrontUrl, endsWith('/uploads/f.jpg'));
      expect(d.documents?.nationalIdFrontUrl, startsWith('http'));
      expect(FreelanceDocument.personalPhoto.urlOf(d), endsWith('/me.jpg'));
      expect(FreelanceDocument.drivingLicense.urlOf(d), isNull);
      // copyWith keeps the freelance fields.
      expect(d.copyWith(isAvailable: true).status, FreelanceStatus.rejected);
    });

    test('store driver has no freelance status', () {
      final d = DriverModel.fromJson({
        'id': 1,
        'vendorId': 3,
        'fullName': 'x',
        'phoneNumber': 'y',
        'status': null,
      });
      expect(d.status, isNull);
      expect(d.documents, isNull);
    });

    test('every status value maps', () {
      for (final s in ['Pending', 'Approved', 'Rejected', 'Suspended']) {
        expect(FreelanceStatus.fromApi(s), isNotNull, reason: s);
      }
      expect(FreelanceStatus.fromApi('approved'), FreelanceStatus.approved);
      expect(FreelanceStatus.fromApi('Other'), isNull);
    });
  });

  group('AvailableOrderModel', () {
    final json = {
      'id': 55,
      'storeName': 'كشري التحرير',
      'branchName': 'المعادي',
      'branchLatitude': 29.96,
      'branchLongitude': 31.25,
      'deliveryAddress': '15 شارع 9 - الدور التالت',
      'distanceKm': 2.4,
      'pickupDistanceKm': 0.8,
      'status': 'Preparing',
      'paymentMethod': 'CashOnDelivery',
      'deliveryFee': 20,
      'total': '185.5',
      'itemsCount': 3,
      'createdAt': '2026-12-13T12:00:00',
    };

    test('parses an item', () {
      final o = AvailableOrderModel.fromJson(json);
      expect(o.id, 55);
      expect(o.pickupDistanceKm, 0.8);
      expect(o.distanceKm, 2.4);
      expect(o.status, OrderStatus.preparing);
      expect(o.isCash, isTrue);
      expect(o.total, 185.5);
      expect(o.itemsCount, 3);
      expect(o.hasBranchLocation, isTrue);
      expect(o.shortAddress, '15 شارع 9');
    });

    test('list comes as a bare array or a page', () {
      final bare = PagedResult.fromJson([json], AvailableOrderModel.fromJson);
      final paged = PagedResult.fromJson({
        'items': [json],
        'page': 1,
        'pageSize': 20,
        'totalItems': 1,
        'totalPages': 1,
      }, AvailableOrderModel.fromJson);
      expect(bare.items.single.id, 55);
      expect(paged.items.single.id, 55);
    });
  });

  group('DriverEndpoints follow the account type', () {
    test('store, then freelance', () async {
      expect(SessionManager.isLoggedIn, isFalse);
      await SessionManager.selectAccountType(AccountType.store);
      expect(DriverEndpoints.sendOtp, 'TalabatDriver/auth/sendOtp');
      expect(DriverEndpoints.orders, 'TalabatDriver/orders');

      await SessionManager.selectAccountType(AccountType.freelance);
      expect(SessionManager.isFreelance, isTrue);
      expect(DriverEndpoints.sendOtp, 'TalabatFreelanceDriver/auth/sendOtp');
      expect(DriverEndpoints.profile, 'TalabatFreelanceDriver/profile');
      expect(
        DriverEndpoints.orderStatus(9),
        'TalabatFreelanceDriver/orders/9/status',
      );
      expect(
        DriverEndpoints.acceptOrder(9),
        'TalabatFreelanceDriver/orders/9/accept',
      );
      expect(
        DriverEndpoints.releaseOrder(9),
        'TalabatFreelanceDriver/orders/9/release',
      );
      expect(
        DriverEndpoints.availableOrders,
        'TalabatFreelanceDriver/orders/available',
      );
    });
  });

  group('Registration validation', () {
    test('national ID is exactly 14 digits, Arabic digits accepted', () {
      expect(FreelanceFormCubit.validateNationalId('29001011234567'), isNull);
      expect(FreelanceFormCubit.validateNationalId('٢٩٠٠١٠١١٢٣٤٥٦٧'), isNull);
      expect(FreelanceFormCubit.validateNationalId('2900101123456'), isNotNull);
      expect(
        FreelanceFormCubit.validateNationalId('290010112345678'),
        isNotNull,
      );
      expect(FreelanceFormCubit.validateNationalId(''), isNotNull);
    });

    test('name, plate and vehicle type limits', () {
      expect(FreelanceFormCubit.validateName('  '), isNotNull);
      expect(FreelanceFormCubit.validateName('ا' * 201), isNotNull);
      expect(FreelanceFormCubit.validateName('أحمد'), isNull);
      expect(FreelanceFormCubit.validatePlate('1' * 51), isNotNull);
      expect(FreelanceFormCubit.validatePlate('س ط ر 1'), isNull);
      expect(FreelanceFormCubit.validateVehicleType(null), isNotNull);
      expect(FreelanceFormCubit.validateVehicleType('عجلة'), isNull);
    });

    test('the 7 multipart field names', () {
      expect(FreelanceDocument.values.map((d) => d.field).toList(), [
        'Image',
        'VehicleImage',
        'NationalIdFront',
        'NationalIdBack',
        'DrivingLicense',
        'VehicleLicenseFront',
        'VehicleLicenseBack',
      ]);
    });
  });
}
