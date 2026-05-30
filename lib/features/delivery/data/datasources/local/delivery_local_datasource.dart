import 'package:isar_community/isar.dart';
import 'package:maak/features/delivery/domain/entities/delivery_task.dart';

class DeliveryLocalDataSource {
  final Isar isar;

  DeliveryLocalDataSource(this.isar);

  Future<List<DeliveryTask>> getAllTasks() async {
    return await isar.deliveryTasks.where().findAll();
  }

  Future<void> saveTask(DeliveryTask task) async {
    await isar.writeTxn(() async {
      await isar.deliveryTasks.put(task);
    });
  }

  Future<void> updateTaskStatus(String taskId, String status) async {
    final task = await isar.deliveryTasks.filter().taskIdEqualTo(taskId).findFirst();
    if (task != null) {
      task.status = status;
      task.updatedAt = DateTime.now();
      await isar.writeTxn(() async {
        await isar.deliveryTasks.put(task);
      });
    }
  }

  Future<List<DeliveryTask>> getUnsyncedTasks() async {
    return await isar.deliveryTasks.filter().isSyncedEqualTo(false).findAll();
  }

  Future<void> markAsSynced(String taskId) async {
    final task = await isar.deliveryTasks.filter().taskIdEqualTo(taskId).findFirst();
    if (task != null) {
      task.isSynced = true;
      await isar.writeTxn(() async {
        await isar.deliveryTasks.put(task);
      });
    }
  }

  Stream<List<DeliveryTask>> watchTasks() {
    return isar.deliveryTasks.where().watch(fireImmediately: true);
  }
}
