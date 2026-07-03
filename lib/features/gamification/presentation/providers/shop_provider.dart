import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../data/models/shop_model.dart';
import 'user_stats_provider.dart';

final shopItemsProvider = FutureProvider<List<ShopItem>>((ref) async {
  try {
    final response = await ApiClient.dio.get('/shop/items');
    if (response.statusCode == 200 && response.data['success']) {
      final List data = response.data['data'];
      return data.map((e) => ShopItem.fromJson(e)).toList();
    }
  } catch (e) {
    print('Failed to fetch shop items: $e');
  }
  return [];
});

final inventoryProvider = FutureProvider<List<InventoryItem>>((ref) async {
  final user = ref.watch(authProvider);
  if (user == null) return [];

  try {
    final response = await ApiClient.dio.get('/shop/inventory/${user.id}');
    if (response.statusCode == 200 && response.data['success']) {
      final List data = response.data['data'];
      return data.map((e) => InventoryItem.fromJson(e)).toList();
    }
  } catch (e) {
    print('Failed to fetch inventory: $e');
  }
  return [];
});

class ShopNotifier extends StateNotifier<bool> {
  final Ref ref;
  ShopNotifier(this.ref) : super(false);

  Future<bool> buyItem(String itemId, int quantity, int totalCost) async {
    final user = ref.read(authProvider);
    if (user == null) return false;

    // Check frontend stats first
    final stats = ref.read(userStatsProvider);
    if (stats.coins < totalCost) return false;

    state = true;
    try {
      final response = await ApiClient.dio.post('/shop/buy', data: {
        'user_id': user.id,
        'item_id': itemId,
        'quantity': quantity,
      });

      if (response.statusCode == 200 && response.data['success']) {
        // Refresh stats & inventory
        ref.read(userStatsProvider.notifier).reload();
        ref.invalidate(inventoryProvider);
        state = false;
        return true;
      }
    } catch (e) {
      print('Buy failed: $e');
    }
    state = false;
    return false;
  }

  Future<bool> equipItem(String inventoryId) async {
    state = true;
    try {
      final response = await ApiClient.dio.post('/shop/equip/$inventoryId');
      if (response.statusCode == 200 && response.data['success']) {
        ref.invalidate(inventoryProvider);
        state = false;
        return true;
      }
    } catch (e) {
      print('Equip failed: $e');
    }
    state = false;
    return false;
  }
}

final shopProvider = StateNotifierProvider<ShopNotifier, bool>((ref) {
  return ShopNotifier(ref);
});
