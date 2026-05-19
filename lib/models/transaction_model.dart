import 'package:isar_community/isar.dart';
import 'package:ulid/ulid.dart';

part 'transaction_model.g.dart';

@collection
class TransactionModel {
  Id id = Isar.autoIncrement; // معرف Isar الداخلي

  @Index(unique: true, replace: true)
  late String transactionId; // ULID
  
  late String userId;
  late double amount;
  late String type; // 'topup' | 'commission' | 'payment'
  late String status; // 'pending' | 'completed' | 'failed'
  
  String? tripId;
  String? description;
  
  @Index()
  bool isSynced = false;

  DateTime? createdAt;

  TransactionModel();

  // إنشاء عملية جديدة بـ ULID
  static TransactionModel createNew({
    required String userId,
    required double amount,
    required String type,
    String? tripId,
    String? description,
  }) {
    return TransactionModel()
      ..transactionId = Ulid().toString()
      ..userId = userId
      ..amount = amount
      ..type = type
      ..status = 'pending'
      ..tripId = tripId
      ..description = description
      ..isSynced = false
      ..createdAt = DateTime.now();
  }

  Map<String, dynamic> toJson() => {
    'transaction_id': transactionId,
    'user_id': userId,
    'amount': amount,
    'type': type,
    'status': status,
    'trip_id': tripId,
    'description': description,
    'created_at': createdAt?.toIso8601String(),
  };
}
