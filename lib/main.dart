import 'package:bayaa_delivery/core/helpers/logger.dart';
import 'package:bayaa_delivery/core/local/hive_service_impl.dart';
import 'package:bayaa_delivery/core/local/session_manager.dart';
import 'package:bayaa_delivery/core/notifications/messaging_config.dart';
import 'package:bayaa_delivery/core/routes/app_router.dart';
import 'package:bayaa_delivery/core/service_locator/service_locator.dart';
import 'package:bayaa_delivery/core/utils/colors.dart';
import 'package:bayaa_delivery/firebase_options.dart';
import 'package:device_preview/device_preview.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await ScreenUtil.ensureScreenSize();
  await HiveServiceImpl.init();
  await DI.init();
  await SessionManager.init();

  // Firebase project `bayyaa-supplier` (shared with the other Bayaa apps).
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (e) {
    loggerError('Firebase init failed, push notifications are off: $e');
  }
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]).then((value) {
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      final context =
          AppRouter.router.configuration.navigatorKey.currentContext;
      if (context != null) {
        MessagingConfig.initFirebaseMessaging();
      } else {
        loggerWarn("Navigator context is not available");
      }
    });
  });
  runApp(
    EasyLocalization(
      supportedLocales: [Locale('ar'), Locale('en')],
      path: 'assets/loclization',
      fallbackLocale: Locale('ar'),
      startLocale: Locale('ar'),
      child: DevicePreview(enabled: false, builder: (context) => MyApp()),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      child: MaterialApp.router(
        scaffoldMessengerKey: scaffoldMessengerKey,
        routerConfig: AppRouter.router,
        // routerDelegate: AppRouter.router.routerDelegate,
        // routeInformationParser: AppRouter.router.routeInformationParser,
        // routeInformationProvider: AppRouter.router.routeInformationProvider,
        builder: EasyLoading.init(),
        locale: context.locale,
        supportedLocales: context.supportedLocales,
        localizationsDelegates: context.localizationDelegates,
        debugShowCheckedModeBanner: false,
        // title: 'bayaaaclient',
        theme: ThemeData(
          primaryColor: AppColors.mainColor,
          useMaterial3: true,
          fontFamily: 'Alexandria',
          scaffoldBackgroundColor: Colors.white,
          textTheme: const TextTheme(
            displayLarge: TextStyle(fontFamily: 'Alexandria'),
            displayMedium: TextStyle(fontFamily: 'Alexandria'),
            displaySmall: TextStyle(fontFamily: 'Alexandria'),
            headlineLarge: TextStyle(fontFamily: 'Alexandria'),
            headlineMedium: TextStyle(fontFamily: 'Alexandria'),
            headlineSmall: TextStyle(fontFamily: 'Alexandria'),
            titleLarge: TextStyle(fontFamily: 'Alexandria'),
            titleMedium: TextStyle(fontFamily: 'Alexandria'),
            titleSmall: TextStyle(fontFamily: 'Alexandria'),
            bodyLarge: TextStyle(fontFamily: 'Alexandria'),
            bodyMedium: TextStyle(fontFamily: 'Alexandria'),
            bodySmall: TextStyle(fontFamily: 'Alexandria'),
            labelLarge: TextStyle(fontFamily: 'Alexandria'),
            labelMedium: TextStyle(fontFamily: 'Alexandria'),
            labelSmall: TextStyle(fontFamily: 'Alexandria'),
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: IconThemeData(color: Colors.black),
          ),
        ),
      ),
    );
  }
}

final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
