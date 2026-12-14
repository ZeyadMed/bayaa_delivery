import 'package:bayaa_delivery/feature/shared/services/driver_push_handler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const freelance = 'TalabatFreelanceDriver';
  const store = 'TalabatDriver';

  DriverPushType parse(Map<String, dynamic> data, {String? userType}) =>
      DriverPushType.parse(data, userType: userType);

  test('reads every documented driver type', () {
    const expected = {
      'DriverOrderAssigned': DriverPushType.orderAssigned,
      'DriverOrderUnassigned': DriverPushType.orderUnassigned,
      'OrderReadyForPickup': DriverPushType.orderReadyForPickup,
      'OrderCancelled': DriverPushType.orderCancelled,
      'FreelanceOrderAvailable': DriverPushType.freelanceOrderAvailable,
      'FreelanceAccountApproved': DriverPushType.freelanceAccountApproved,
      'FreelanceAccountRejected': DriverPushType.freelanceAccountRejected,
      'FreelanceAccountSuspended': DriverPushType.freelanceAccountSuspended,
      'FreelanceAccountReactivated': DriverPushType.freelanceAccountReactivated,
      'FreelanceBalanceUpdated': DriverPushType.freelanceBalanceUpdated,
    };
    for (final MapEntry(:key, :value) in expected.entries) {
      expect(
        parse({'type': key, 'userType': freelance}, userType: freelance),
        value,
        reason: key,
      );
    }
  });

  test('unknown type → no action', () {
    expect(
      parse({'type': 'SomethingNew', 'userType': store}, userType: store),
      DriverPushType.unknown,
    );
    expect(parse({}, userType: store), DriverPushType.unknown);
  });

  test('a push for another account type is ignored', () {
    expect(
      parse({
        'type': 'DriverOrderAssigned',
        'userType': store,
      }, userType: freelance),
      DriverPushType.unknown,
    );
  });

  test('no title guessing: an Arabic title alone means nothing', () {
    expect(
      parse({'_title': 'الطلب جاهز للاستلام'}, userType: store),
      DriverPushType.unknown,
    );
  });

  test('account status types', () {
    expect(DriverPushType.freelanceAccountRejected.isAccountStatus, isTrue);
    expect(DriverPushType.orderAssigned.isAccountStatus, isFalse);
  });
}
