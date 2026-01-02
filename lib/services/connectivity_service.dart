import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Simple connectivity service to expose online/offline state.
class ConnectivityService {
  ConnectivityService._internal();
  static final ConnectivityService _instance = ConnectivityService._internal();
  static ConnectivityService get I => _instance;

  final Connectivity _connectivity = Connectivity();
  final StreamController<bool> _onlineController = StreamController<bool>.broadcast();
  bool _lastOnline = true;
  StreamSubscription<List<ConnectivityResult>>? _sub;

  void init() {
    _sub ??= _connectivity.onConnectivityChanged.listen((results) {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (online != _lastOnline) {
        _lastOnline = online;
        _onlineController.add(online);
      }
    });
    // Seed with current state
    _connectivity.checkConnectivity().then((result) {
      final online = result != ConnectivityResult.none;
      _lastOnline = online;
      _onlineController.add(online);
    }).catchError((_) {
      _onlineController.add(true); // optimistic default
    });
  }

  Stream<bool> get isOnline$ => _onlineController.stream;
  bool get lastOnline => _lastOnline;

  void dispose() {
    _sub?.cancel();
    _onlineController.close();
  }
}
