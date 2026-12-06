import 'package:get_it/get_it.dart';

import '../../core/http/api_consumer.dart';
import '../../core/local/session_manager.dart';
import 'data/driver_api.dart';
import 'services/driver_push_handler.dart';
import 'services/location_tracker.dart';

/// Registers the driver feature's singletons. Called from `DI.init`.
abstract final class DriverDI {
  static void init(GetIt getIt) {
    getIt.registerLazySingleton<DriverApi>(
      () => DriverApi(getIt<ApiConsumer>()),
    );
    getIt.registerLazySingleton<DriverLocationTracker>(
      () => DriverLocationTracker(getIt<DriverApi>()),
    );

    SessionManager.addLogoutListener(() async {
      getIt<DriverLocationTracker>().stop();
      DriverPushHandler.dispose();
    });
  }
}
