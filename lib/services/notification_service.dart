import 'dart:async';
import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final _supabase = Supabase.instance.client;

  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    // 1. Request permissions
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      if (kDebugMode) {
        print('User granted permission');
      }
      
      // 2. Get and save token
      await updateToken();

      // 3. Setup Local Notifications for Foreground
      await _initLocalNotifications();

      // 4. Handle Foreground Messages
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // 5. Handle Background/Terminated Clicks
      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);
      
      _isInitialized = true;
    }
  }

  Future<void> updateToken() async {
    String? token = await _fcm.getToken();
    if (token != null) {
      final user = _supabase.auth.currentUser;
      if (user != null) {
        try {
          await _supabase
              .from('profiles')
              .update({'fcm_token': token})
              .eq('id', user.id);
          if (kDebugMode) print('FCM Token updated for user: ${user.id}');
        } catch (e) {
          if (kDebugMode) print('Error updating FCM token: $e');
        }
      }
    }

    // Listen to token refreshes
    _fcm.onTokenRefresh.listen((newToken) async {
      final user = _supabase.auth.currentUser;
      if (user != null) {
        try {
          await _supabase
              .from('profiles')
              .update({'fcm_token': newToken})
              .eq('id', user.id);
        } catch (e) {
          if (kDebugMode) print('Error updating refreshed FCM token: $e');
        }
      }
    });
  }

  Future<void> _initLocalNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: DarwinInitializationSettings(),
    );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        // Handle local notification click
      },
    );

    if (Platform.isAndroid) {
      await _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(const AndroidNotificationChannel(
            'high_importance_channel',
            'High Importance Notifications',
            description: 'This channel is used for important notifications.',
            importance: Importance.max,
          ));
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    RemoteNotification? notification = message.notification;
    AndroidNotification? android = message.notification?.android;

    if (notification != null && android != null) {
      _localNotifications.show(
        notification.hashCode,
        notification.title,
        notification.body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'high_importance_channel',
            'High Importance Notifications',
            channelDescription: 'This channel is used for important notifications.',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(),
        ),
        payload: message.data['screen'],
      );
    }
  }

  void _handleMessageOpenedApp(RemoteMessage message) {
    // Navigate based on message data
    final screen = message.data['screen'];
    if (screen != null) {
      // Implement navigation logic here or via a stream
      if (kDebugMode) {
        print('Should navigate to: $screen');
      }
    }
  }
}
