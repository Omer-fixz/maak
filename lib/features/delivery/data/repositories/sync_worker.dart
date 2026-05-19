import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:maak/features/delivery/domain/repositories/delivery_repository.dart';
import 'package:maak/features/delivery/domain/repositories/trip_repository.dart';
import 'package:maak/features/delivery/domain/repositories/booking_repository.dart';
import 'package:maak/features/delivery/domain/repositories/transaction_repository.dart';
import 'package:maak/features/delivery/domain/repositories/chat_repository.dart';

class SyncWorker {
  final DeliveryRepository _deliveryRepository;
  final TripRepository _tripRepository;
  final BookingRepository _bookingRepository;
  final TransactionRepository _transactionRepository;
  final ChatRepository _chatRepository;
  final Connectivity _connectivity;
  StreamSubscription? _subscription;

  SyncWorker(
    this._deliveryRepository,
    this._tripRepository,
    this._bookingRepository,
    this._transactionRepository,
    this._chatRepository,
    this._connectivity,
  );

  void start() {
    _subscription = _connectivity.onConnectivityChanged.listen((List<ConnectivityResult> results) {
      if (results.isNotEmpty && !results.contains(ConnectivityResult.none)) {
        _syncAll();
      }
    });

    // Initial sync
    _syncAll();
    
    // Periodic sync every 5 minutes
    Timer.periodic(const Duration(minutes: 5), (_) {
      _syncAll();
    });
  }

  Future<void> _syncAll() async {
    await Future.wait([
      _deliveryRepository.syncPendingTasks(),
      _tripRepository.syncPendingTrips(),
      _bookingRepository.syncPendingBookings(),
      _transactionRepository.syncPendingTransactions(),
      _chatRepository.syncMessages(),
    ]);
  }

  void stop() {
    _subscription?.cancel();
  }
}
