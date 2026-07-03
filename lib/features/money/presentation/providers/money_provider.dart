import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../gamification/presentation/providers/user_stats_provider.dart';

class Transaction {
  final String id;
  final String title;
  final String date;
  final double amount;
  final IconData icon;
  final Color color;
  final bool isExpense;

  Transaction({
    required this.id,
    required this.title,
    required this.date,
    required this.amount,
    required this.icon,
    required this.color,
    required this.isExpense,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    IconData getIcon(bool isExp) => isExp ? Icons.money_off_rounded : Icons.attach_money_rounded;
    
    return Transaction(
      id: json['id'],
      title: json['title'],
      date: json['date'],
      amount: json['amount'].toDouble(),
      icon: getIcon(json['is_expense']),
      color: Color(int.parse(json['color'].toString().replaceAll('#', '0xFF'))),
      isExpense: json['is_expense'],
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'date': date,
      'amount': amount,
      'color': '#${color.value.toRadixString(16).substring(2)}',
      'is_expense': isExpense,
    };
  }
}

class MoneyNotifier extends StateNotifier<List<Transaction>> {
  final Ref ref;
  final String? userId;

  MoneyNotifier(this.ref, this.userId) : super([]) {
    _loadFromCache();
    if (userId != null) {
      fetchTransactions();
    }
  }

  void _loadFromCache() {
    final data = LocalStorageService.getList('cached_transactions_v2');
    if (data != null) {
      state = data.map((item) => Transaction.fromJson(item as Map<String, dynamic>)).toList();
    }
  }

  void _saveToCache(List<Transaction> txs) {
    final data = txs.map((e) => e.toJson()).toList();
    LocalStorageService.saveList('cached_transactions_v2', data);
  }

  Future<void> fetchTransactions() async {
    if (userId == null) return;
    try {
      final response = await ApiClient.dio.get('/transactions/$userId');
      final List<dynamic> data = response.data;
      state = data.map((item) => Transaction.fromJson(item)).toList();
      _saveToCache(state);
    } catch (e) {
      debugPrint('Error fetching transactions: $e');
    }
  }

  Future<void> addTransaction(Transaction tx) async {
    if (userId == null) return;
    state = [tx, ...state];
    _saveToCache(state);
    
    // Award EXP for logging a transaction
    ref.read(userStatsProvider.notifier).addExp(5);

    try {
      final hexColor = '#${tx.color.value.toRadixString(16).substring(2)}';
      final response = await ApiClient.dio.post('/transactions', data: {
        'user_id': userId,
        'title': tx.title,
        'date': tx.date,
        'amount': tx.amount,
        'icon': tx.isExpense ? 'expense' : 'income',
        'color': hexColor,
        'is_expense': tx.isExpense,
      });
      final newTx = Transaction.fromJson(response.data);
      state = state.map((t) => t.id == tx.id ? newTx : t).toList();
      _saveToCache(state);
    } catch (e) {
      debugPrint('Error adding transaction: $e');
      state = state.where((t) => t.id != tx.id).toList();
      _saveToCache(state);
    }
  }

  double getTotalBalance() {
    double balance = 0.0; // Removed dummy data
    for (final tx in state) {
      if (tx.isExpense) {
        balance -= tx.amount;
      } else {
        balance += tx.amount;
      }
    }
    return balance;
  }
}

final moneyProvider = StateNotifierProvider<MoneyNotifier, List<Transaction>>((ref) {
  final authState = ref.watch(authProvider);
  return MoneyNotifier(ref, authState?.id);
});
