import 'dart:math';
import 'package:geolocator/geolocator.dart';

class DeliveryLogicService {
  /// Geofencing: Filters orders within a specific radius (in km)
  bool isWithinRadius({
    required double agentLat,
    required double agentLng,
    required double orderLat,
    required double orderLng,
    double radiusKm = 10.0,
  }) {
    double distanceInMeters = Geolocator.distanceBetween(
      agentLat,
      agentLng,
      orderLat,
      orderLng,
    );
    return (distanceInMeters / 1000) <= radiusKm;
  }

  /// Dynamic Pricing: Calculates fee based on distance and zone difficulty
  /// Sudanese Context: Zones like "Industrial Area" or "Crowded Market" might have multipliers
  double calculateDeliveryFee({
    required double distanceKm,
    double baseFee = 1000.0, // Base fee in SDG
    double ratePerKm = 200.0,
    double zoneMultiplier = 1.0,
  }) {
    double distanceFee = distanceKm * ratePerKm;
    return (baseFee + distanceFee) * zoneMultiplier;
  }

  /// Helper to calculate distance between two points in KM
  double getDistanceKm(double startLat, double startLng, double endLat, double endLng) {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng) / 1000;
  }
}
