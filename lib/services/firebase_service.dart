import 'dart:developer';
import 'dart:io';

import 'package:fcm_notification/firebase_options.dart';
import 'package:fcm_notification/provider/notification_provider.dart';
import 'package:fcm_notification/services/local_notification_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class FirebaseService {
  FirebaseService._();

  static FirebaseService? _instance;
  FirebaseMessaging? _messaging;
  String? apnsToken;
  String? fcmToken;
  NotificationProvider? _provider;

  void setProvider(NotificationProvider provider) {
    _provider = provider;
  }

  static FirebaseService get instance {
    _instance ??= FirebaseService._();
    return _instance!;
  }

  Future<void> init() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    _messaging = FirebaseMessaging.instance;

    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  Future<void> checkPermission() async {
    if (_messaging == null) {
      throw Exception('FirebaseService.init() must be called first');
    }
    NotificationSettings settings = await _messaging!.requestPermission(
      alert: true,
      announcement: true,
      badge: true,
      carPlay: true,
      sound: true,
      criticalAlert: false,
      provisional: false,
    );

    print('Permission: ${settings.authorizationStatus}');

    if (settings.authorizationStatus != AuthorizationStatus.authorized) {
      return;
    }

    if (Platform.isIOS) {
      final newApnsToken = await _messaging!.getAPNSToken();
      if (newApnsToken == null) {
        print('APNs token not available yet');
        return;
      }

      apnsToken = newApnsToken;

      print('APNs Token: $apnsToken');
    } else {
      fcmToken = await _messaging!.getToken();
      print('FCM Token: $fcmToken');
    }
  }

  Future<void> onMessage() async {
    FirebaseMessaging.onMessage.listen((RemoteMessage remoteMessage) {
      if (remoteMessage.notification == null) return;

      final map = {
        'title': remoteMessage.notification?.title ?? '',
        'body': remoteMessage.notification?.body ?? '',
      };

      _provider?.onMessage(map);

      LocalNotificationService.instance.showNotification(
        title: map['title']!,
        body: map['body']!,
      );
    });
  }

  /* Handle notification tap */
  Future<void> onMessageOpenedApp() async {
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage remoteMessage) {
      if (remoteMessage.notification == null) return;

      final title = remoteMessage.notification?.title ?? '';
      final body = remoteMessage.notification?.body ?? '';

      _provider?.onMessage({'title': title, 'body': body});

      log('Opened from background notification',name: "BG");
    });
  }

  /*Handle terminated state (app killed)*/
  Future<void> handleInitialMessage() async {
    RemoteMessage? remoteMessage = await FirebaseMessaging.instance
        .getInitialMessage();
    if (remoteMessage?.notification == null) return;

    final title = remoteMessage?.notification?.title ?? '';
    final body = remoteMessage?.notification?.body ?? '';

    _provider?.onMessage({'title': title, 'body': body});

    log('Opened from terminated notification',name: "BG");
  }
}



/* Background handler (TOP-LEVEL) */
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
    RemoteMessage remoteMessage,
    ) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  if (remoteMessage.notification != null) {
    await LocalNotificationService.instance.showNotification(
      title: remoteMessage.notification?.title ?? "",
      body: remoteMessage.notification?.body ?? "",
    );
  }
}
