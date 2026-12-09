import 'package:flutter/foundation.dart';
import '../models/waste.dart';
import '../services/auth_repository.dart';
import '../services/cache_service.dart';
import '../services/notification_service.dart';

class AppViewModel extends ChangeNotifier {
  AppViewModel({AuthRepository? auth, CacheService? cache, NotificationService? notifications}) : _auth = auth ?? AuthRepository(), _cache = cache ?? CacheService(), _notifications = notifications ?? NotificationService();
  final AuthRepository _auth;
  final CacheService _cache;
  final NotificationService _notifications;
  bool signedIn = false;
  bool loading = true;
  String userName = '';
  String userEmail = '';
  final submissions = <Submission>[];

  Future<void> initialize() async { signedIn = await _auth.hasSession(); if (signedIn) await _loadProfile(); await _cache.cacheReferenceData(); await _notifications.initialize(); loading = false; notifyListeners(); }
  Future<void> authenticate(String email, String password, {bool register = false, String? name}) async { await _auth.login(email, password, register: register, name: name); signedIn = true; await _loadProfile(); notifyListeners(); }
  Future<void> signOut() async { await _auth.logout(); signedIn = false; userName = ''; userEmail = ''; notifyListeners(); }
  Future<void> submit(String item, String? imagePath) async { submissions.insert(0, Submission(item, 'Pending review', 'Our recycling team will review your item shortly.', false, imagePath: imagePath)); notifyListeners(); await _notifications.submissionCreated(item); }
  Future<void> _loadProfile() async { final profile = await _auth.profile(); userName = profile.name; userEmail = profile.email; }
}
