import 'package:maak/models/trip_model.dart';

abstract class TripRepository {
  Future<List<TripModel>> getTrips({String? searchQuery, String? driverId});
  Future<void> saveTrip(TripModel trip);
  Future<void> updateTripStatus(String tripId, String status);
  Future<void> syncPendingTrips();
  Stream<List<TripModel>> watchTrips();
}
