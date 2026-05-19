import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ConnectivityStatus { online, offline, syncing }

class ConnectivityService {
  ConnectivityService() {
    Connectivity().checkConnectivity().then(_onResults);
    Connectivity().onConnectivityChanged.listen(_onResults);
  }

  final _controller = StreamController<ConnectivityStatus>.broadcast();
  Stream<ConnectivityStatus> get connectivityStream => _controller.stream;

  bool _wasOffline = false;
  Timer? _syncTimer;

  void _emit(ConnectivityStatus s) {
    if (!_controller.isClosed) _controller.add(s);
  }

  void _onResults(List<ConnectivityResult> results) {
    final offline = results.contains(ConnectivityResult.none);
    if (offline) {
      _syncTimer?.cancel();
      _wasOffline = true;
      _emit(ConnectivityStatus.offline);
      return;
    }

    if (_wasOffline) {
      _emit(ConnectivityStatus.syncing);
      _wasOffline = false;
      _syncTimer?.cancel();
      _syncTimer = Timer(const Duration(seconds: 3), () {
        _emit(ConnectivityStatus.online);
      });
    } else {
      _emit(ConnectivityStatus.online);
    }
  }

  Future<bool> get isConnected async {
    final result = await Connectivity().checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  void dispose() {
    _syncTimer?.cancel();
    _controller.close();
  }
}

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  final svc = ConnectivityService();
  ref.onDispose(svc.dispose);
  return svc;
});

final connectivityStatusProvider = StreamProvider<ConnectivityStatus>((ref) {
  return ref.watch(connectivityServiceProvider).connectivityStream;
});
