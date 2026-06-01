import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:isar_community/isar.dart';
import 'package:maak/features/delivery/domain/repositories/trip_repository.dart';
import 'package:maak/models/trip_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TripRepositoryImpl implements TripRepository {
  final Isar isar;
  final SupabaseClient supabase;
  final Connectivity connectivity;

  TripRepositoryImpl({
    required this.isar,
    required this.supabase,
    required this.connectivity,
  });

  @override
  Future<List<TripModel>> getTrips({String? searchQuery, String? driverId}) async {
    // Sync from remote first, then return local
    await _syncFromRemote();

    var query = isar.tripModels.filter().statusEqualTo('active');

    if (driverId != null) {
      query = query.driverIdEqualTo(driverId);
    }

    if (searchQuery != null && searchQuery.isNotEmpty) {
      query = query.endLocationNameContains(searchQuery, caseSensitive: false);
    }

    return query.sortByCreatedAtDesc().findAll();
  }

  Future<void> _syncFromRemote() async {
    final status = await connectivity.checkConnectivity();
    if (status == ConnectivityResult.none) return;

    try {
      final response = await supabase
          .from('trips')
          .select('*, profiles!driver_id(full_name, avatar_url)')
          .eq('status', 'active');

      final remoteTrips = (response as List).map((json) => TripModel.fromJson(json)).toList();

      await isar.writeTxn(() async {
        for (var trip in remoteTrips) {
          trip.isSynced = true;
          await isar.tripModels.put(trip);
        }
      });
    } catch (e) {
      print('Error syncing trips: $e');
    }
  }

  @override
  Future<void> saveTrip(TripModel trip) async {
    // 1. Save locally
    await isar.writeTxn(() async {
      await isar.tripModels.put(trip);
    });

    // 2. Attempt remote sync
    _uploadTrip(trip).ignore();
  }

  Future<void> _uploadTrip(TripModel trip) async {
    final status = await connectivity.checkConnectivity();
    if (status == ConnectivityResult.none) return;

    try {
      await supabase.from('trips').upsert(trip.toJson());

      trip.isSynced = true;
      await isar.writeTxn(() async {
        await isar.tripModels.put(trip);
      });
    } catch (e) {
      print('Failed to upload trip: $e');
    }
  }

  @override
  Future<void> updateTripStatus(String tripId, String status) async {
    final trip = await isar.tripModels.filter().idEqualTo(tripId).findFirst();
    if (trip != null) {
      trip.status = status;
      trip.updatedAt = DateTime.now().toIso8601String();
      trip.isSynced = false;

      await isar.writeTxn(() async {
        await isar.tripModels.put(trip);
      });

      _uploadTrip(trip).ignore();
    }
  }

  @override
  Future<void> syncPendingTrips() async {
    final unsynced = await isar.tripModels.filter().isSyncedEqualTo(false).findAll();
    for (var trip in unsynced) {
      await _uploadTrip(trip);
    }
  }

  @override
  Stream<List<TripModel>> watchTrips() {
    // CRITICAL FIX: Kick off a remote sync every time watchTrips is called,
    // so the Isar stream gets seeded with fresh Supabase data.
    _syncFromRemote().ignore();

    return isar.tripModels
        .filter()
        .statusEqualTo('active')
        .sortByCreatedAtDesc()
        .watch(fireImmediately: true);
  }
}
