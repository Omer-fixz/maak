import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:maak/features/delivery/data/datasources/local/delivery_local_datasource.dart';
import 'package:maak/features/delivery/data/datasources/remote/delivery_remote_datasource.dart';
import 'package:maak/features/delivery/domain/entities/delivery_task.dart';
import 'package:maak/features/delivery/domain/repositories/delivery_repository.dart';

class DeliveryRepositoryImpl implements DeliveryRepository {
  final DeliveryLocalDataSource localDataSource;
  final DeliveryRemoteDataSource remoteDataSource;
  final Connectivity connectivity;

  DeliveryRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.connectivity,
  });

  @override
  Future<List<DeliveryTask>> getTasks() async {
    // 1. Get local tasks immediately for UI responsiveness
    final localTasks = await localDataSource.getAllTasks();
    
    // 2. Try to fetch from remote and update local
    _refreshRemoteTasks().ignore(); 
    
    return localTasks;
  }

  Future<void> _refreshRemoteTasks() async {
    final status = await connectivity.checkConnectivity();
    if (status != ConnectivityResult.none) {
      try {
        final remoteTasks = await remoteDataSource.fetchTasks();
        for (var task in remoteTasks) {
          await localDataSource.saveTask(task);
        }
      } catch (e) {
        // Log error or handle gracefully
        print('Error refreshing remote tasks: $e');
      }
    }
  }

  @override
  Future<void> saveTask(DeliveryTask task) async {
    // 1. Save locally first (Always Local-First)
    await localDataSource.saveTask(task);

    // 2. Attempt to sync to cloud
    _syncTask(task).ignore();
  }

  Future<void> _syncTask(DeliveryTask task) async {
    final status = await connectivity.checkConnectivity();
    if (status != ConnectivityResult.none) {
      try {
        await remoteDataSource.uploadTask(task);
        await localDataSource.markAsSynced(task.taskId);
      } catch (e) {
        print('Sync failed for task ${task.taskId}: $e');
      }
    }
  }

  @override
  Future<void> updateTaskStatus(String taskId, String status) async {
    // 1. Update local
    await localDataSource.updateTaskStatus(taskId, status);

    // 2. Attempt remote update
    final connection = await connectivity.checkConnectivity();
    if (connection != ConnectivityResult.none) {
      try {
        await remoteDataSource.updateStatus(taskId, status);
        await localDataSource.markAsSynced(taskId);
      } catch (e) {
        print('Remote status update failed: $e');
      }
    }
  }

  @override
  Future<void> syncPendingTasks() async {
    final unsynced = await localDataSource.getUnsyncedTasks();
    for (var task in unsynced) {
      await _syncTask(task);
    }
  }

  @override
  Stream<List<DeliveryTask>> watchTasks() {
    return localDataSource.watchTasks();
  }
}
