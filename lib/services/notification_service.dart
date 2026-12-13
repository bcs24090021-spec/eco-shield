import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  Future<void> initialize() async {
    await _plugin.initialize(settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
    await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
  }
  Future<void> submissionCreated(String item) => _plugin.show(id: 1, title: 'EcoShield submission received', body: '$item is pending review.', notificationDetails: const NotificationDetails(android: AndroidNotificationDetails('submissions', 'Submissions', channelDescription: 'Updates for submitted recycling items', importance: Importance.defaultImportance)));


  bool _checkingReviews = false;

  Future<bool> checkReviewNotifications() async {
    if (_checkingReviews) return false;

    final client = Supabase.instance.client;
    final user = client.auth.currentUser;

    if (user == null) return false;

    _checkingReviews = true;
    bool received = false;

    try {
      final rows = await client
          .from('notifications')
          .select()
          .eq('user_id', user.id)
          .eq('is_read', false)
          .order('created_at');

      for (final row in rows) {
        if (client.auth.currentUser?.id != user.id) break;

        final id = row['id'] as String;

        await _plugin.show(
          id: id.hashCode & 0x7fffffff,
          title: row['title'] as String,
          body: row['message'] as String,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'review_updates',
              'Review Updates',
              channelDescription:
              'Recycling submission review results',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
        );

        await client
            .from('notifications')
            .update({'is_read': true})
            .eq('id', id)
            .eq('user_id', user.id);

        received = true;
      }

      return received;
    } finally {
      _checkingReviews = false;
    }
  }
}
