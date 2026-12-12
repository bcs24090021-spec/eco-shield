import 'package:flutter/foundation.dart';
import '../data/app_data.dart';
import '../models/waste.dart';
import '../services/auth_repository.dart';
import '../services/cache_service.dart';
import '../services/notification_service.dart';
import '../services/reference_data_service.dart';

class AppViewModel extends ChangeNotifier {
  AppViewModel({AuthRepository? auth, CacheService? cache, NotificationService? notifications}) : _auth = auth ?? AuthRepository(), _cache = cache ?? CacheService(), _notifications = notifications ?? NotificationService();
  final AuthRepository _auth;
  final CacheService _cache;
  final NotificationService _notifications;
  final _referenceData = ReferenceDataService();
  bool signedIn = false;
  bool loading = true;
  String userName = '';
  String userEmail = '';
  final submissions = <Submission>[];

  Future<void> initialize() async {
    try {
      signedIn = await _auth.hasSession();

      if (signedIn) {
        await _loadProfile();
      }

      try {
        wasteItems = await _referenceData.fetchWasteItems();
      } catch (error) {
        debugPrint('Waste guide fetch failed: $error');
      }

      try {
        recyclingPoints =
        await _referenceData.fetchRecyclingPoints();
      } catch (error) {
        debugPrint('Recycling point fetch failed: $error');
      }

      await _cache.cacheReferenceData();
      await _notifications.initialize();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> authenticate(String email, String password, {bool register = false, String? name}) async { await _auth.login(email, password, register: register, name: name); signedIn = true; await _loadProfile(); notifyListeners(); }
  Future<void> signOut() async { await _auth.logout(); signedIn = false; userName = ''; userEmail = ''; notifyListeners(); }
  Future<void> submit(String item, String? imagePath) async { submissions.insert(0, Submission(item, 'Pending review', 'Our recycling team will review your item shortly.', false, imagePath: imagePath)); notifyListeners(); await _notifications.submissionCreated(item); }
  Future<void> _loadProfile() async { final profile = await _auth.profile(); userName = profile.name; userEmail = profile.email; }
}
