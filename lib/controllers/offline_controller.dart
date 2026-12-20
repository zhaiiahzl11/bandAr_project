import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

class OfflineController extends ChangeNotifier {
  OfflineController({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool isOffline = false;
  bool _started = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      _apply(await _connectivity.checkConnectivity());
      _sub = _connectivity.onConnectivityChanged.listen(_apply);
    } catch (_) {
      isOffline = false;
      notifyListeners();
    }
  }

  void _apply(List<ConnectivityResult> results) {
    final bool next =
        results.isEmpty ||
        results.every(
          (ConnectivityResult result) => result == ConnectivityResult.none,
        );
    if (next == isOffline) return;
    isOffline = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
