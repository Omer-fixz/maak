import 'dart:async';
import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  // Channels
  static const AndroidNotificationChannel driverChannel = AndroidNotificationChannel(
    'trip_requests_channel',
    'Trip Requests',
    description: 'Priority notifications for new trip requests',
    importance: Importance.max,
    playSound: true,
    sound: RawResourceAndroidNotificationSound('new_request_sound'),
  );

  static const AndroidNotificationChannel passengerChannel = AndroidNotificationChannel(
    'passenger_channel',
    'Passenger Updates',
    description: 'Standard notifications for passengers',
    importance: Importance.high,
  );

  Future<void> initialize() async {
    // Request permission
    await _fcm.requestPermission(alert: true, badge: true, sound: true);

    // Initialize Local Notifications
    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Create Channels
    final platform = _localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (platform != null) {
      await platform.createNotificationChannel(driverChannel);
      await platform.createNotificationChannel(passengerChannel);
    }

    // Listeners
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    
    // Save Token
    await updateToken();
  }

  Future<void> updateToken() async {
    final token = await _fcm.getToken();
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (token != null && userId != null) {
      await Supabase.instance.client.from('profiles').update({'fcm_token': token}).eq('id', userId);
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    RemoteNotification? notification = message.notification;
    AndroidNotification? android = message.notification?.android;

    if (notification != null && android != null) {
      final type = message.data['type'];
      final channel = type == 'new_trip' ? driverChannel : passengerChannel;

      _localNotifications.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            importance: channel.importance,
            priority: Priority.high,
            icon: android.smallIcon,
            sound: channel.sound,
            actions: type == 'new_trip' ? [
              const AndroidNotificationAction('accept', 'Accept', showsUserInterface: true),
              const AndroidNotificationAction('decline', 'Decline'),
            ] : null,
          ),
        ),
        payload: jsonEncode(message.data),
      );
    }
  }

  static void _onNotificationTapped(NotificationResponse response) {
    if (response.payload != null) {
      final data = jsonDecode(response.payload!);
      final tripId = data['trip_id'];
      // Navigate to trip screen based on ID
      debugPrint('Navigate to trip: $tripId');
      
      if (response.actionId == 'accept') {
        _acceptTrip(tripId);
      }
    }
  }

  static Future<void> _acceptTrip(String tripId) async {
    // Call Supabase service or edge function to accept trip
    debugPrint('Accepting trip: $tripId');
  }
}

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint("Handling a background message: ${message.messageId}");
}
