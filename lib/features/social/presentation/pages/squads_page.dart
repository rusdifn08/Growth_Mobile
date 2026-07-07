import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/squads_provider.dart';
import '../../../../core/providers/auth_provider.dart';

class SquadsPage extends ConsumerStatefulWidget {
  const SquadsPage({super.key});

  @override
  ConsumerState<SquadsPage> createState() => _SquadsPageState();
}

class _SquadsPageState extends ConsumerState<SquadsPage> {
  @override
  Widget build(BuildContext context) {
    // In a real app, you would first check if the user is in a squad,
    // if so, fetch leaderboard. If not, show "Create/Join Squad" UI.
    // For this prototype, we'll just show a placeholder or creation UI.
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: const Text('My Squad', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.group_work_rounded, size: 80, color: Colors.blue),
            const SizedBox(height: 16),
            const Text('You are not in a squad yet.', style: TextStyle(fontSize: 18, color: Colors.grey)),
            const SizedBox(height: 24),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6B4EFF),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              ),
              onPressed: () {
                _showCreateSquadDialog();
              },
              child: const Text('Create Squad', style: TextStyle(color: Colors.white, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateSquadDialog() {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create New Squad'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Squad Name')),
            TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final user = ref.read(authProvider);
              if (user != null) {
                final squad = await ref.read(squadsProvider.notifier).createSquad(nameCtrl.text, descCtrl.text, user.id);
                if (squad != null && mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Squad ${squad.name} created!')));
                }
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}
