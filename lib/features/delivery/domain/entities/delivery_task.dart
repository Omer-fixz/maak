import 'package:isar_community/isar.dart';
import 'package:ulid/ulid.dart';

part 'delivery_task.g.dart';

@collection
class DeliveryTask {
  Id id = Isar.autoIncrement; // معرف Isar الداخلي (Integer)

  @Index(unique: true, replace: true)
  late String taskId; // ULID للاستخدام في المزامنة والأمان
  
  late String customerName;
  late String pickupAddress;
  late String deliveryAddress;
  late double pickupLat;
  late double pickupLng;
  late double deliveryLat;
  late double deliveryLng;
  late String status; // pending, picked_up, delivered
  late double amount;
  
  // حقل جديد لتتبع حالة المزامنة مع السحابة
  @Index()
  bool isSynced = false;

  DateTime? createdAt;
  DateTime? updatedAt;

  // دالة مساعدة لإنشاء مهمة جديدة بـ ULID
  static DeliveryTask createNew({
    required String customerName,
    required String pickupAddress,
    required String deliveryAddress,
    required double pickupLat,
    required double pickupLng,
    required double deliveryLat,
    required double deliveryLng,
    required double amount,
  }) {
    return DeliveryTask()
      ..taskId = Ulid().toString()
      ..customerName = customerName
      ..pickupAddress = pickupAddress
      ..deliveryAddress = deliveryAddress
      ..pickupLat = pickupLat
      ..pickupLng = pickupLng
      ..deliveryLat = deliveryLat
      ..deliveryLng = deliveryLng
      ..status = 'pending'
      ..amount = amount
      ..isSynced = false
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();
  }
}
