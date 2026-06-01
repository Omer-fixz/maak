import 'package:isar_community/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:maak/features/delivery/domain/entities/delivery_task.dart';
import 'package:maak/models/transaction_model.dart';
import 'package:maak/models/booking_model.dart';
import 'package:maak/models/trip_model.dart';
import 'package:maak/models/message_model.dart';

class LocalDatabase {
  late Isar isar;

  Future<void> initialize() async {
    final dir = await getApplicationDocumentsDirectory();
    isar = await Isar.open(
      [
        DeliveryTaskSchema,
        TransactionModelSchema,
        BookingModelSchema,
        TripModelSchema,
        MessageModelSchema,
        // VehicleModel, ReviewModel, NotificationModel are plain classes
        // They will be added to Isar once isar_community_generator is enabled
      ],
      directory: dir.path,
    );
  }

  // Singleton pattern
  static final LocalDatabase _instance = LocalDatabase._internal();
  factory LocalDatabase() => _instance;
  LocalDatabase._internal();
}
