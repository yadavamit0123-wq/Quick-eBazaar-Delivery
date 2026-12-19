import 'dart:async';
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:sixvalley_delivery_boy/features/notification/domain/models/notification_body.dart';
import 'package:sixvalley_delivery_boy/theme/dark_theme.dart';
import 'package:sixvalley_delivery_boy/theme/light_theme.dart';
import 'package:sixvalley_delivery_boy/utill/app_constants.dart';
import 'package:sixvalley_delivery_boy/utill/messages.dart';
import 'package:sixvalley_delivery_boy/features/splash/screens/splash_screen.dart';
import 'common/controllers/localization_controller.dart';
import 'features/splash/controllers/splash_controller.dart';
import 'theme/controllers/theme_controller.dart';
import 'helper/get_di.dart' as di;
import 'package:url_strategy/url_strategy.dart';
import 'helper/notification_helper.dart';


final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
AndroidNotificationChannel? channel;
bool _latePluginsReady = false;

bool hasDefaultFirebase() {
  try {
    Firebase.app();
    return true;
  } catch (_) {
    return false;
  }
}

Future<void> initDeliveryLatePlugins() async {
  if (_latePluginsReady) return;
  _latePluginsReady = true;
  try {
    await FlutterDownloader.initialize(
      debug: kDebugMode,
      ignoreSsl: kDebugMode,
    );
  } catch (e) {
    debugPrint('FlutterDownloader init failed: $e');
  }
  if (!hasDefaultFirebase()) return;
  try {
    channel = const AndroidNotificationChannel(
      'high_importance_channel',
      'High Importance Notifications',
      importance: Importance.high,
    );
    await NotificationHelper.initialize(flutterLocalNotificationsPlugin);
    FirebaseMessaging.onBackgroundMessage(myBackgroundMessageHandler);
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel!);
  } catch (e) {
    debugPrint('Notification init failed: $e');
  }
}

void _guardUncaughtErrors() {
  FlutterError.onError = (details) {
    FlutterError.dumpErrorToConsole(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught: $error\n$stack');
    return true;
  };
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _guardUncaughtErrors();

  if (kIsWeb) {
    setPathUrlStrategy();
  }

  try {
    if (Firebase.apps.isEmpty) {
      if (Platform.isAndroid) {
        try {
          await Firebase.initializeApp(
            name: 'quick-ebazaar-delivery',
            options: const FirebaseOptions(
              apiKey: 'AIzaSyAlI-belpcPswFr4iVD5Vt0T_ZGSUIE1zk',
              projectId: 'quick-ebazaar',
              messagingSenderId: '92438126207',
              appId: '1:92438126207:android:a80a164b02363641f2a94a',
              storageBucket: 'quick-ebazaar.firebasestorage.app',
            ),
          );
        } finally {
          await Firebase.initializeApp();
        }
      } else {
        await Firebase.initializeApp();
      }
    }
  } catch (e, st) {
    debugPrint('Firebase init failed: $e\n$st');
  }

  if (defaultTargetPlatform == TargetPlatform.iOS && hasDefaultFirebase()) {
    try {
      await FirebaseMessaging.instance.requestPermission();
    } catch (_) {}
  }

  late final Map<String, Map<String, String>> languages;
  try {
    languages = await di.init();
  } catch (e, st) {
    debugPrint('di.init failed: $e\n$st');
    runApp(const MaterialApp(
      home: Scaffold(body: Center(child: Text('App failed to start'))),
    ));
    return;
  }

  NotificationBody? body;

  if (hasDefaultFirebase()) {
    try {
      final RemoteMessage? remoteMessage =
          await FirebaseMessaging.instance.getInitialMessage();
      if (remoteMessage != null) {
        body = NotificationBody.fromJson(remoteMessage.data);
      }
    } catch (_) {}
  }


  runApp(MyApp(languages: languages, body: body));
}

class MyApp extends StatelessWidget {
  final Map<String, Map<String, String>> languages;
  final NotificationBody? body;
  const MyApp({super.key, required this.languages, this.body});
  @override
  Widget build(BuildContext context) {

    return GetBuilder<ThemeController>(builder: (themeController) {
      return GetBuilder<LocalizationController>(builder: (localizeController) {
        return GetBuilder<SplashController>(builder: (splashController) {
          return  GetMaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            navigatorKey: Get.key,
            theme: themeController.darkTheme ? dark : light,
            locale: localizeController.locale,
            translations: Messages(languages: languages),
            fallbackLocale: Locale(AppConstants.languages[0].languageCode!, AppConstants.languages[0].countryCode),
            home: SplashScreen(body: body),
            defaultTransition: Transition.topLevel,
            transitionDuration: const Duration(milliseconds: 500),
              builder: (context, child) {
                if (child == null) {
                  return const SizedBox.shrink();
                }
                return MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
                  child: SafeArea(top: false, child: child),
                );
              }
          );
        });
      });
    });
  }
}

