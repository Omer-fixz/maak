import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/features/delivery/domain/entities/delivery_task.dart';

class DeliveryRemoteDataSource {
  final SupabaseClient _client;

  DeliveryRemoteDataSource(this._client);

  Future<List<DeliveryTask>> fetchTasks() async {
    final response = await _client
        .from('delivery_tasks')
        .select()
        .order('created_at', ascending: false);
    
    return (response as List).map((json) => _mapJsonToEntity(json)).toList();
  }

  Future<void> uploadTask(DeliveryTask task) async {
    final data = _mapEntityToMap(task);
    await _client.from('delivery_tasks').upsert(data);
  }

  Future<void> updateStatus(String taskId, String status) async {
    await _client
        .from('delivery_tasks')
        .update({'status': status})
        .eq('task_id', taskId);
  }

  DeliveryTask _mapJsonToEntity(Map<String, dynamic> json) {
    return DeliveryTask()
      ..taskId = json['task_id']
      ..customerName = json['customer_name']
      ..pickupAddress = json['pickup_address']
      ..deliveryAddress = json['delivery_address']
      ..pickupLat = (json['pickup_lat'] as num).toDouble()
      ..pickupLng = (json['pickup_lng'] as num).toDouble()
      ..deliveryLat = (json['delivery_lat'] as num).toDouble()
      ..deliveryLng = (json['delivery_lng'] as num).toDouble()
      ..status = json['status']
      ..amount = (json['amount'] as num).toDouble()
      ..isSynced = true
      ..createdAt = DateTime.parse(json['created_at'])
      ..updatedAt = json['updated_at'] != null ? DateTime.parse(json['updated_at']) : null;
  }

  Map<String, dynamic> _mapEntityToMap(DeliveryTask task) {
    return {
      'task_id': task.taskId,
      'customer_name': task.customerName,
      'pickup_address': task.pickupAddress,
      'delivery_address': task.deliveryAddress,
      'pickup_lat': task.pickupLat,
      'pickup_lng': task.pickupLng,
      'delivery_lat': task.deliveryLat,
      'delivery_lng': task.deliveryLng,
      'status': task.status,
      'amount': task.amount,
      'created_at': task.createdAt?.toIso8601String(),
      'updated_at': task.updatedAt?.toIso8601String(),
    };
  }
}
