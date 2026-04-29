import 'package:maak/models/trip_model.dart';

class TripWithRating {
  final TripModel trip;
  final double driverRating;
  final double distance;
  final bool isTopRated;
  final bool isNearest;

  TripWithRating({
    required this.trip,
    required this.driverRating,
    this.distance = 0.0,
    this.isTopRated = false,
    this.isNearest = false,
  });
}
