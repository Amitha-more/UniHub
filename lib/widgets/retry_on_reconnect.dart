import 'dart:async';
import 'package:flutter/material.dart';
import '../services/connectivity_service.dart';

/// Listens for offline->online transition and triggers [onReconnect] once.
class RetryOnReconnect extends StatefulWidget {
  final Widget child;
  final VoidCallback onReconnect;

  const RetryOnReconnect({super.key, required this.child, required this.onReconnect});

  @override
  State<RetryOnReconnect> createState() => _RetryOnReconnectState();
}

class _RetryOnReconnectState extends State<RetryOnReconnect> {
  StreamSubscription<bool>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = ConnectivityService.I.isOnline$.listen((online) {
      if (online) {
        widget.onReconnect();
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
