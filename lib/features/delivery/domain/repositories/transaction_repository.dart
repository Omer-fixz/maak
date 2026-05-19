import 'package:maak/models/transaction_model.dart';

abstract class TransactionRepository {
  Future<List<TransactionModel>> getTransactions(String userId);
  Future<void> saveTransaction(TransactionModel transaction);
  Future<void> syncPendingTransactions();
  Stream<List<TransactionModel>> watchTransactions(String userId);
}
