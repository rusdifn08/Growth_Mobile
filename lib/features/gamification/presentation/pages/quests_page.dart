import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/quests_provider.dart';

class QuestsPage extends ConsumerWidget {
  const QuestsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questsState = ref.watch(questsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: const Text('Daily Quests', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: questsState.when(
        data: (quests) {
          if (quests.isEmpty) {
            return const Center(child: Text('No quests available right now.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: quests.length,
            itemBuilder: (context, index) {
              final quest = quests[index];
              final isCompleted = quest.isCompleted;
              final isClaimed = quest.isClaimed;

              return Card(
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                margin: const EdgeInsets.only(bottom: 12),
                color: isClaimed ? Colors.green.shade50 : Colors.white,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: CircleAvatar(
                    backgroundColor: isClaimed ? Colors.green : (isCompleted ? Colors.orange : Colors.blue.shade100),
                    child: Icon(
                      isClaimed ? Icons.check : (isCompleted ? Icons.card_giftcard : Icons.star),
                      color: isClaimed || isCompleted ? Colors.white : Colors.blue.shade800,
                    ),
                  ),
                  title: Text(quest.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${quest.progress} / ${quest.targetCount}'),
                  trailing: isClaimed
                      ? const Text('Claimed', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold))
                      : (isCompleted
                          ? ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                              onPressed: () async {
                                final success = await ref.read(questsProvider.notifier).claimQuest(quest.id);
                                if (success && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Claimed ${quest.rewardExp} EXP & ${quest.rewardCoins} Coins!')));
                                }
                              },
                              child: const Text('Claim'),
                            )
                          : Text('+${quest.rewardExp} EXP', style: const TextStyle(color: Colors.grey))),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }
}
