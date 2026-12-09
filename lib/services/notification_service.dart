import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  Future<void> initialize() async {
    await _plugin.initialize(settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
    await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
  }
  Future<void> submissionCreated(String item) => _plugin.show(id: 1, title: 'EcoShield submission received', body: '$item is pending review.', notificationDetails: const NotificationDetails(android: AndroidNotificationDetails('submissions', 'Submissions', channelDescription: 'Updates for submitted recycling items', importance: Importance.defaultImportance)));
}
