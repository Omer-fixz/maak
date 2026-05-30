import 'package:isar_community/isar.dart';
import 'package:path_provider/path_provider.dart';
import '../../features/delivery/domain/entities/delivery_task.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class IsarService {
  late Future<Isar> db;

  IsarService() {
    db = openDB();
  }

  Future<Isar> openDB() async {
    if (Isar.instanceNames.isEmpty) {
      final dir = await getApplicationDocumentsDirectory();
      return await Isar.open(
        [DeliveryTaskSchema],
        directory: dir.path,
      );
    }
    return Isar.getInstance()!;
  }

  Future<void> saveTask(DeliveryTask task) async {
    final isar = await db;
    await isar.writeTxn(() async {
      await isar.deliveryTasks.put(task);
    });
  }

  Future<DeliveryTask?> getCurrentTask() async {
    final isar = await db;
    return await isar.deliveryTasks.filter()
        .statusEqualTo("picked_up")
        .findFirst();
  }

  Future<List<DeliveryTask>> getAllTasks() async {
    final isar = await db;
    return await isar.deliveryTasks.where().findAll();
  }

  Future<void> clearTasks() async {
    final isar = await db;
    await isar.writeTxn(() => isar.deliveryTasks.clear());
  }
}

final isarServiceProvider = Provider<IsarService>((ref) {
  return IsarService();
});
