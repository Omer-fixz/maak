import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maak/core/database/local_database.dart';
import 'package:maak/features/delivery/data/datasources/local/delivery_local_datasource.dart';
import 'package:maak/features/delivery/data/datasources/remote/delivery_remote_datasource.dart';
import 'package:maak/features/delivery/data/repositories/delivery_repository_impl.dart';
import 'package:maak/features/delivery/data/repositories/transaction_repository_impl.dart';
import 'package:maak/features/delivery/data/repositories/trip_repository_impl.dart';
import 'package:maak/features/delivery/data/repositories/booking_repository_impl.dart';
import 'package:maak/features/delivery/data/repositories/chat_repository_impl.dart';
import 'package:maak/features/delivery/domain/repositories/delivery_repository.dart';
import 'package:maak/features/delivery/domain/repositories/transaction_repository.dart';
import 'package:maak/features/delivery/domain/repositories/trip_repository.dart';
import 'package:maak/features/delivery/domain/repositories/booking_repository.dart';
import 'package:maak/features/delivery/domain/repositories/chat_repository.dart';
import 'package:maak/models/trip_model.dart';
import 'package:maak/models/booking_model.dart';
import 'package:maak/models/message_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final isarProvider = Provider((ref) => LocalDatabase().isar);

// --- Delivery ---
final deliveryLocalDataSourceProvider = Provider((ref) {
  final isar = ref.watch(isarProvider);
  return DeliveryLocalDataSource(isar);
});

final deliveryRemoteDataSourceProvider = Provider((ref) {
  final client = Supabase.instance.client;
  return DeliveryRemoteDataSource(client);
});

final deliveryRepositoryProvider = Provider<DeliveryRepository>((ref) {
  final local = ref.watch(deliveryLocalDataSourceProvider);
  final remote = ref.watch(deliveryRemoteDataSourceProvider);
  return DeliveryRepositoryImpl(
    localDataSource: local,
    remoteDataSource: remote,
    connectivity: Connectivity(),
  );
});

// --- Transactions ---
final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final isar = ref.watch(isarProvider);
  final client = Supabase.instance.client;
  return TransactionRepositoryImpl(
    isar: isar,
    supabase: client,
    connectivity: Connectivity(),
  );
});

// --- Trips ---
final tripRepositoryProvider = Provider<TripRepository>((ref) {
  final isar = ref.watch(isarProvider);
  final client = Supabase.instance.client;
  return TripRepositoryImpl(
    isar: isar,
    supabase: client,
    connectivity: Connectivity(),
  );
});

// --- Bookings ---
final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  final isar = ref.watch(isarProvider);
  final client = Supabase.instance.client;
  return BookingRepositoryImpl(
    isar: isar,
    supabase: client,
    connectivity: Connectivity(),
  );
});

// --- Chat ---
final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  final isar = ref.watch(isarProvider);
  final client = Supabase.instance.client;
  return ChatRepositoryImpl(
    isar: isar,
    supabase: client,
    connectivity: Connectivity(),
  );
});

// --- Combined Providers ---
final userTripsProvider = FutureProvider.family<List<TripModel>, (String?, String?)>((ref, params) async {
  final repository = ref.watch(tripRepositoryProvider);
  return repository.getTrips(searchQuery: params.$1, driverId: params.$2);
});

final userBookingsProvider = FutureProvider.family<List<BookingModel>, String>((ref, userId) async {
  final repository = ref.watch(bookingRepositoryProvider);
  return repository.getBookings(userId);
});

// --- Streams ---
final deliveryTasksStreamProvider = StreamProvider((ref) {
  final repository = ref.watch(deliveryRepositoryProvider);
  return repository.watchTasks();
});

final transactionsStreamProvider = StreamProvider.family<List, String>((ref, userId) {
  final repository = ref.watch(transactionRepositoryProvider);
  return repository.watchTransactions(userId);
});

final tripsStreamProvider = StreamProvider((ref) {
  final repository = ref.watch(tripRepositoryProvider);
  return repository.watchTrips();
});

final bookingsStreamProvider = StreamProvider.family<List, String>((ref, userId) {
  final repository = ref.watch(bookingRepositoryProvider);
  return repository.watchBookings(userId);
});

final chatMessagesStreamProvider = StreamProvider.family<List<MessageModel>, (String, String?, String?)>((ref, params) {
  final repository = ref.watch(chatRepositoryProvider);
  return repository.watchMessages(params.$1, otherUserId: params.$2, bookingId: params.$3);
});
