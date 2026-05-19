import 'package:maak/features/delivery/domain/entities/delivery_task.dart';

abstract class DeliveryRepository {
  /// جلب كافة المهام (محلياً أولاً ثم تحديث من السحابة)
  Future<List<DeliveryTask>> getTasks();

  /// إضافة مهمة جديدة (حفظ محلي ثم محاولة المزامنة)
  Future<void> saveTask(DeliveryTask task);

  /// تحديث حالة المهمة
  Future<void> updateTaskStatus(String taskId, String status);

  /// تشغيل عملية المزامنة للمهام غير المتزامنة
  Future<void> syncPendingTasks();

  /// مراقبة المهام بشكل لحظي
  Stream<List<DeliveryTask>> watchTasks();
}
