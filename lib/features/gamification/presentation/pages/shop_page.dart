import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:ui';
import '../providers/shop_provider.dart';
import '../providers/user_stats_provider.dart';

class ShopPage extends ConsumerStatefulWidget {
  const ShopPage({super.key});

  @override
  ConsumerState<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends ConsumerState<ShopPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<String> categories = ['All', 'Pet', 'Theme', 'Emblem', 'UICustom', 'Consumable'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: categories.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shopItemsAsync = ref.watch(shopItemsProvider);
    final userStats = ref.watch(userStatsProvider);
    final isBuying = ref.watch(shopProvider);
    final inventoryAsync = ref.watch(inventoryProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FD), // Light premium background
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 160.0,
            floating: false,
            pinned: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF6B4EFF), Color(0xFF9C27B0)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Store',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.monetization_on_rounded, color: Colors.amber, size: 20),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${userStats.coins}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(60),
              child: Container(
                color: Colors.white,
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  labelColor: const Color(0xFF6B4EFF),
                  unselectedLabelColor: Colors.grey.shade500,
                  indicatorColor: const Color(0xFF6B4EFF),
                  indicatorWeight: 3,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  tabs: categories.map((c) => Tab(text: c == 'UICustom' ? 'UI' : c)).toList(),
                  onTap: (index) {
                    setState(() {});
                  },
                ),
              ),
            ),
          ),
          
          SliverFillRemaining(
            child: shopItemsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) => Center(child: Text('Error: $e')),
              data: (items) {
                final currentCat = categories[_tabController.index];
                final filteredItems = currentCat == 'All' 
                    ? items 
                    : items.where((i) => i.category == currentCat).toList();

                if (filteredItems.isEmpty) {
                  return const Center(child: Text('No items found.'));
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.75,
                  ),
                  itemCount: filteredItems.length,
                  itemBuilder: (context, index) {
                    final item = filteredItems[index];
                    
                    // Check if owned (for max purchases check)
                    bool isOwned = false;
                    bool isEquipped = false;
                    inventoryAsync.whenData((inv) {
                      final ownedItem = inv.where((i) => i.itemId == item.id).firstOrNull;
                      if (ownedItem != null && item.maxPurchases == 1) {
                        isOwned = true;
                        isEquipped = ownedItem.isEquipped;
                      }
                    });

                    return _buildShopItemCard(item, isOwned, isEquipped, isBuying);
                  },
                ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShopItemCard(item, bool isOwned, bool isEquipped, bool isBuying) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image / Icon
          Expanded(
            flex: 4,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: item.imageUrl != null 
                  ? ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                      child: Image.network(item.imageUrl, fit: BoxFit.cover),
                    )
                  : Icon(_getIconForCategory(item.category), size: 60, color: Colors.grey.shade400),
            ),
          ),
          
          // Details
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.description ?? '',
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Spacer(),
                  
                  // Action Button
                  GestureDetector(
                    onTap: (isOwned || isBuying) ? null : () async {
                      // Buy logic
                      final success = await ref.read(shopProvider.notifier).buyItem(item.id, 1, item.price);
                      if (success) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Bought ${item.name}!')));
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Not enough coins or error.')));
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        gradient: isOwned 
                            ? const LinearGradient(colors: [Colors.grey, Colors.grey])
                            : const LinearGradient(
                                colors: [Color(0xFF6B4EFF), Color(0xFF9C27B0)],
                              ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (!isOwned) const Icon(Icons.monetization_on_rounded, color: Colors.amber, size: 16),
                          if (!isOwned) const SizedBox(width: 4),
                          Text(
                            isOwned ? (isEquipped ? 'Equipped' : 'Owned') : '${item.price}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getIconForCategory(String cat) {
    switch(cat) {
      case 'Pet': return Icons.pets_rounded;
      case 'Theme': return Icons.color_lens_rounded;
      case 'Emblem': return Icons.shield_rounded;
      case 'UICustom': return Icons.dashboard_customize_rounded;
      case 'Consumable': return Icons.local_drink_rounded;
      default: return Icons.star_rounded;
    }
  }
}
