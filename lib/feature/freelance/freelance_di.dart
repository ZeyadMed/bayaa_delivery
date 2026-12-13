import 'package:get_it/get_it.dart';

import '../../core/http/api_consumer.dart';
import '../../core/local/session_manager.dart';
import 'data/freelance_api.dart';
import 'services/freelance_session.dart';

/// Registers the freelance driver feature. Called from `DI.init`.
abstract final class FreelanceDI {
  static void init(GetIt getIt) {
    getIt.registerLazySingleton<FreelanceApi>(
      () => FreelanceApi(getIt<ApiConsumer>()),
    );
    SessionManager.onFreelanceForbidden = FreelanceSession.onForbidden;
    SessionManager.addLogoutListener(() async => FreelanceSession.clear());
  }
}
