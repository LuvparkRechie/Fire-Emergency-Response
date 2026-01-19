import 'dart:async';
import 'dart:io';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hnhs_emergency_response/api/api_key.dart';
import 'package:hnhs_emergency_response/custom/notification_controller.dart';
import 'package:hnhs_emergency_response/custom/storage_data.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tz;

import 'pages/splash_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// 🔹 Background task (runs in separate isolate)
@pragma('vm:entry-point')
Future<void> backgroundFunc(int id, Map<String, dynamic> params) async {
  WidgetsFlutterBinding.ensureInitialized();

  final userId = params['userId'];
  debugPrint('Background task running for userId: $userId');

  callApi();
}

Future<void> callApi() async {
  final userData = await StorageData.getData("userData");

  final result = await ApiPhp(
    tableName: "bfp_latlng",
    whereClause: {"bfp_id": userData[0]["id"]},
  ).select();
  print("background result: $result");
  List resultData = result["data"];
  if (result.isEmpty) return;

  for (final item in resultData) {
    final bool isNew = await StorageData.saveNotifIfNotExists(
      notifId: item['bfp_id'].toString(),
      reportId: item['report_id'].toString(),
    );

    print("isNew notification: $isNew");
    // 🔥 ONLY CREATE NOTIFICATION IF NEW
    if (isNew) {
      int notificationId = int.parse('${item['bfp_id']}${item['report_id']}');
      await NotificationController.createInformationMessage(
        notificationId, // notification ID
        item['report_id'], // geoShareId or related
        item['title'] ?? 'New Update',
        item['message'] ?? 'You have a new notification',
        'message',
      );
    }
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb && Platform.isAndroid) {
    tz.initializeTimeZones();

    final status = await Permission.notification.status;
    if (status.isDenied) {
      await Permission.notification.request();
    }

    bool isAllowed = await AwesomeNotifications().isNotificationAllowed();
    if (!isAllowed) {
      AwesomeNotifications().requestPermissionToSendNotifications();
    }

    NotificationController.initializeLocalNotifications();
    NotificationController.initializeIsolateReceivePort();

    await AndroidAlarmManager.initialize();
    AwesomeNotifications().initialize(
      'resource://mipmap/ic_launcher', // default app icon
      [
        NotificationChannel(
          channelKey: 'basic_channel',
          channelName: 'Basic Notifications',
          channelDescription: 'Channel for simple notifications',
          defaultColor: Colors.red,
          importance: NotificationImportance.High,
          playSound: true,
        ),
      ],
      debug: true,
    );
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();

    if (!kIsWeb && Platform.isAndroid) {
      NotificationController.startListeningNotificationEvents();
    }
  }

  initializeApp() async {
    final userData = await StorageData.getData("userData");

    if (Platform.isAndroid) {
      await AndroidAlarmManager.initialize();
      if (userData != null && userData[0]["is_bfp"] == "Y") {
        await AndroidAlarmManager.periodic(
          const Duration(seconds: 5),
          0, // alarm ID (must be unique)
          backgroundFunc,
          params: {'userId': userData[0]["id"]},
          exact: true,
          wakeup: true,
        );
      }
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'HNHS Emergency',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.red,
        fontFamily: 'Inter',
        scaffoldBackgroundColor: const Color(0xFF0A0A0A),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          iconTheme: IconThemeData(color: Colors.white),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
