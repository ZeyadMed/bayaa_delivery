import 'package:bayaa_delivery/core/data_source/generic_data_source.dart';
import 'package:bayaa_delivery/core/helpers/connectivity_service.dart';
import 'package:bayaa_delivery/core/helpers/sync_manager.dart';
import 'package:bayaa_delivery/feature/freelance/freelance_di.dart';
import 'package:bayaa_delivery/feature/shared/driver_di.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';

import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import '../http/api_consumer.dart';
import '../http/interceptors.dart';
import '../http/endpoints.dart';
import 'hive_service_locator/hive_service_locator.dart';

final GetIt getIt = GetIt.instance;

abstract interface class DI {
  static Future<void> init() async {
    getIt.registerLazySingleton<Dio>(() {
      final dio = Dio(
        BaseOptions(
          baseUrl: Endpoints.baseUrl,
          // A healthy connect takes ~0.15s; the server sometimes drops
          // connection attempts, so fail fast and let the retry kick in.
          connectTimeout: const Duration(seconds: 15),
          headers: {
            'Accept': 'application/json',
            // 'Accept-Language':
            // navigatorKey.currentContext?.isArabic??true ? 'ar' : 'en',
          },
        ),
      );
      return dio
        ..interceptors.addAll([
          const AuthInterceptor(),
          if (kDebugMode)
            PrettyDioLogger(
              requestHeader: true,
              requestBody: true,
              responseBody: true,
              responseHeader: false,
              error: true,
              compact: true,
              enabled: true,
              request: true,
              maxWidth: 90,
            ),
          // Keep last: see RetryOnConnectionFailureInterceptor docs.
          RetryOnConnectionFailureInterceptor(dio: dio),
        ]);
    });
    getIt.registerLazySingleton<ApiConsumer>(
      () => BaseApiConsumer(dio: getIt<Dio>()),
    );
    getIt.registerLazySingleton<GenericDataSource>(
      () => GenericDataSource(getIt<ApiConsumer>()),
    );
    getIt.registerLazySingleton<SyncManager>(() => SyncManager());
    getIt.registerLazySingleton<ConnectivityService>(
      () => ConnectivityService.instance,
    );
    await HiveServiceLocator.init(getIt: getIt);
    DriverDI.init(getIt);
    FreelanceDI.init(getIt);
  }
}
