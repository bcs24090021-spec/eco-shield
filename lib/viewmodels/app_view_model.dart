import 'dart:async';

import 'package:flutter/foundation.dart';
import '../data/app_data.dart';
import '../models/waste.dart';
import '../services/auth_repository.dart';
import '../services/cache_service.dart';
import '../services/notification_service.dart';
import '../services/reference_data_service.dart';
import '../services/submission_service.dart';

class AppViewModel extends ChangeNotifier {
  AppViewModel({AuthRepository? auth, CacheService? cache, NotificationService? notifications}) : _auth = auth ?? AuthRepository(), _cache = cache ?? CacheService(), _notifications = notifications ?? NotificationService();
  final AuthRepository _auth;
  final CacheService _cache;
  final NotificationService _notifications;
  final _referenceData = ReferenceDataService();
  final _submissionService = SubmissionService();
  bool signedIn = false;
  bool loading = true;
  String userName = '';
  String userEmail = '';
  final submissions = <Submission>[];
  int _accountRevision = 0;

  Future<void> initialize() async {
    try {
      signedIn = await _auth.hasSession();

      if (signedIn) {
        await _loadProfile();
      }

      await refreshReferenceData();

      try {
        await _notifications.initialize();
      } catch (error) {
        debugPrint('Notification initialization failed: $error');
      }

      if (signedIn) {
        try {
          await loadSubmissions();
        } catch (error) {
          debugPrint('Submission history failed: $error');
        }
      }
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> checkNotifications() async {
    if (!signedIn || loading) return;

    try {
      final received =
      await _notifications.checkReviewNotifications();

      if (received && signedIn) {
        await loadSubmissions();
      }
    } catch (error) {
      debugPrint('Notification check failed: $error');
    }
  }

  Future<void> loadSubmissions() async {
    if (!signedIn) return;
    final accountRevision = _accountRevision;
    final owner = CacheService.activeOwnerId;
    final items = await _submissionService.fetchSubmissions();
    if (!signedIn ||
        accountRevision != _accountRevision ||
        owner != CacheService.activeOwnerId) {
      return;
    }

    submissions
      ..clear()
      ..addAll(items);

    notifyListeners();
  }

  Future<AuthenticationResult> authenticate(
      String email,
      String password, {
        bool register = false,
        String? name,
      }) async {
    final result = await _auth.login(
      email,
      password,
      register: register,
      name: name,
    );
    if (result == AuthenticationResult.emailConfirmationRequired) return result;

    _accountRevision++;
    signedIn = true;
    submissions.clear();

    await _loadProfile();

    try {
      await loadSubmissions();
    } catch (error) {
      debugPrint('Submission history failed: $error');
    }

    notifyListeners();
    return result;
  }

  Future<void> signOut() async {
    await _auth.logout();

    _accountRevision++;
    signedIn = false;
    userName = '';
    userEmail = '';
    submissions.clear();

    notifyListeners();
  }

  Future<void> submit(String item, String? imagePath) async {
    await _submissionService.createSubmission(item, imagePath);

    try {
      await loadSubmissions();
    } catch (error) {
      debugPrint('Submission refresh failed: $error');
    }

    try {
      await _notifications.submissionCreated(item);
    } catch (error) {
      debugPrint('Local notification failed: $error');
    }
  }

  Future<String> reportRecycled(String id, String material) async {
    final date = await _submissionService.reportRecycled(id, material);
    unawaited(loadSubmissions().catchError((Object error) {
      debugPrint('Submission refresh failed: $error');
    }));
    return date;
  }

  Future<void> _loadProfile() async { final profile = await _auth.profile(); userName = profile.name; userEmail = profile.email; }

  bool _refreshingReferenceData = false;

  Future<void> refreshReferenceData() async {
    if (_refreshingReferenceData) return;
    _refreshingReferenceData = true;

    try {
      final latestWaste =
      await _referenceData.fetchWasteItems();

      final latestPoints =
      await _referenceData.fetchRecyclingPoints();

      wasteItems = latestWaste;
      recyclingPoints = latestPoints;

      await _cache.cacheReferenceData();
    } catch (error) {
      debugPrint('Online reference data unavailable: $error');

      try {
        await _cache.loadReferenceData();
      } catch (cacheError) {
        debugPrint('Offline cache unavailable: $cacheError');
      }
    } finally {
      _refreshingReferenceData = false;
      notifyListeners();
    }
  }
}
