import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:isar_community/isar.dart';
import 'package:maak/features/delivery/domain/repositories/transaction_repository.dart';
import 'package:maak/models/transaction_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  final Isar isar;
  final SupabaseClient supabase;
  final Connectivity connectivity;

  TransactionRepositoryImpl({
    required this.isar,
    required this.supabase,
    required this.connectivity,
  });

  @override
  Future<List<TransactionModel>> getTransactions(String userId) async {
    // 1. Get from local first
    final localTransactions = await isar.transactionModels
        .filter()
        .userIdEqualTo(userId)
        .sortByCreatedAtDesc()
        .findAll();

    // 2. Sync from remote in background
    _syncFromRemote(userId).ignore();

    return localTransactions;
  }

  Future<void> _syncFromRemote(String userId) async {
    final status = await connectivity.checkConnectivity();
    if (status == ConnectivityResult.none) return;

    try {
      final response = await supabase
          .from('transactions')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      final remoteTransactions = (response as List).map((json) {
        return TransactionModel()
          ..transactionId = json['transaction_id']
          ..userId = json['user_id']
          ..amount = (json['amount'] as num).toDouble()
          ..type = json['type']
          ..status = json['status']
          ..tripId = json['trip_id']
          ..description = json['description']
          ..isSynced = true
          ..createdAt = DateTime.parse(json['created_at']);
      }).toList();

      await isar.writeTxn(() async {
        for (var tx in remoteTransactions) {
          await isar.transactionModels.put(tx);
        }
      });
    } catch (e) {
      print('Error syncing transactions: $e');
    }
  }

  @override
  Future<void> saveTransaction(TransactionModel transaction) async {
    // 1. Save locally
    await isar.writeTxn(() async {
      await isar.transactionModels.put(transaction);
    });

    // 2. Attempt remote sync
    _uploadTransaction(transaction).ignore();
  }

  Future<void> _uploadTransaction(TransactionModel transaction) async {
    final status = await connectivity.checkConnectivity();
    if (status == ConnectivityResult.none) return;

    try {
      await supabase.from('transactions').upsert(transaction.toJson());
      
      transaction.isSynced = true;
      await isar.writeTxn(() async {
        await isar.transactionModels.put(transaction);
      });
    } catch (e) {
      print('Failed to upload transaction: $e');
    }
  }

  @override
  Future<void> syncPendingTransactions() async {
    final unsynced = await isar.transactionModels.filter().isSyncedEqualTo(false).findAll();
    for (var tx in unsynced) {
      await _uploadTransaction(tx);
    }
  }

  @override
  Stream<List<TransactionModel>> watchTransactions(String userId) {
    return isar.transactionModels
        .filter()
        .userIdEqualTo(userId)
        .sortByCreatedAtDesc()
        .watch(fireImmediately: true);
  }
}
