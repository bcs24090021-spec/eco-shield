import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'data/app_data.dart';
import 'screens/auth_page.dart';
import 'screens/check_item_page.dart';
import 'screens/home_page.dart';
import 'screens/offline_saved_items_page.dart';
import 'screens/profile_page.dart';
import 'screens/recycling_page.dart';
import 'screens/submissions_page.dart';
import 'screens/waste_guide_page.dart';
import 'screens/welcome_page.dart';
import 'services/cache_service.dart';
import 'theme.dart';
import 'viewmodels/app_view_model.dart';
import 'widgets/offline_dialog.dart';

class EcoShieldApp extends StatefulWidget {
  const EcoShieldApp({super.key});
  @override State<EcoShieldApp> createState() => _EcoShieldAppState();
}

class _EcoShieldAppState extends State<EcoShieldApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _viewModel = AppViewModel();
  int _tab = 0;
  int _bookmarkRevision = 0;
  bool _showWelcome = true;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _offlineDialogShown = false;
  Timer? _notificationTimer;

  @override
  void initState() {
    super.initState();

    _viewModel.initialize().then((_) {
      if (!mounted) return;

      setState(() {
        _showWelcome = !_viewModel.signedIn;
      });

      _viewModel.checkNotifications();
    });

    _monitorConnectivity();

    _notificationTimer = Timer.periodic(
      const Duration(seconds: 15),
          (_) {
        if (mounted) {
          _viewModel.checkNotifications();
        }
      },
    );
  }

  @override
  void dispose() {
    _notificationTimer?.cancel();
    _connectivitySubscription?.cancel();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: _navigatorKey,
    debugShowCheckedModeBanner: false, title: 'EcoShield Sibu',
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: green), scaffoldBackgroundColor: paper, fontFamily: 'Arial'),
    home: AnimatedBuilder(
        animation: _viewModel,
        builder: (context, _) => _viewModel.loading
            ? const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        )
            : (_showWelcome && !_viewModel.signedIn)
            ? WelcomePage(
          onGetStarted: _openAuth,
          onGuest: () => setState(() {
            _showWelcome = false;
          }),
        )
            : Scaffold(
          body: SafeArea(
            child: _viewModel.loading
                ? const Center(
              child: CircularProgressIndicator(),
            )
                : KeyedSubtree(
              key: ValueKey(
                '${CacheService.activeOwnerId}-$_bookmarkRevision',
              ),
              child: _currentPage(),
            ),
          ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (value) => setState(() => _tab = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: 'Recycle'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'My Submissions'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'My Profile'),
        ],
      ),
    )),
  );

  Widget _currentPage() => switch (_tab) {
    1 => RecyclingPage(points: recyclingPoints),
    2 => SubmissionsPage(
      signedIn: _viewModel.signedIn,
      submissions: _viewModel.submissions,
      onSignIn: _openAuth,
      onCheckItem: _openCheck,
      onReportRecycled: _viewModel.reportRecycled,
    ),
    3 => ProfilePage(signedIn: _viewModel.signedIn, name: _viewModel.userName, email: _viewModel.userEmail, onSignIn: _openAuth, onSignOut: _viewModel.signOut),
    _ => HomePage(onGuide: () => _push(const WasteGuidePage()), onFinder: () => setState(() => _tab = 1), onCheck: _openCheck, onSavedItems: () => _push(const OfflineSavedItemsPage())),
  };

  Future<void> _push(Widget page) async {
    await _navigatorKey.currentState?.push(
      MaterialPageRoute(builder: (_) => page),
    );

    if (!mounted) return;

    setState(() {
      _bookmarkRevision++;
    });
  }

  Future<void> _monitorConnectivity() async {
    final connectivity = Connectivity();
    _handleConnectivity(await connectivity.checkConnectivity());
    _connectivitySubscription = connectivity.onConnectivityChanged.listen(_handleConnectivity);
  }
  void _handleConnectivity(List<ConnectivityResult> results) {
    if (!results.contains(ConnectivityResult.none)) {
      if (_offlineDialogShown) {
        _offlineDialogShown = false;
        _viewModel.refreshReferenceData();
      }
      return;
    }

    if (_offlineDialogShown || _navigatorKey.currentContext == null) return;
    _offlineDialogShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _navigatorKey.currentContext;
      if (context == null) return;
      showDialog<void>(context: context, barrierDismissible: true, builder: (dialogContext) => OfflineDialog(onViewSavedItems: () { Navigator.pop(dialogContext); _push(const OfflineSavedItemsPage()); }));
    });
  }
  void _openAuth() => _push(AuthPage(onSignedIn: () { _navigatorKey.currentState?.pop(); setState(() => _showWelcome = false); }, onAuthenticate: _viewModel.authenticate));
  void _openCheck() {
    if (!_viewModel.signedIn) { _openAuth(); return; }
    _push(CheckItemPage(onSubmitted: (item, imagePath) async { await _viewModel.submit(item, imagePath); if (mounted) setState(() => _tab = 2); }));
  }
}
