import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:ui';
import '../providers/affinity_provider.dart';
import '../widgets/affinity_panel.dart';

class AffinityPage extends ConsumerStatefulWidget {
  const AffinityPage({super.key});

  @override
  ConsumerState<AffinityPage> createState() => _AffinityPageState();
}

class _AffinityPageState extends ConsumerState<AffinityPage> {
  @override
  void initState() {
    super.initState();
    // Refresh affinities when the page opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(affinityProvider.notifier).fetchAffinities();
    });
  }

  @override
  Widget build(BuildContext context) {
    final affinityState = ref.watch(affinityProvider);
    final currentUserId = ref.read(affinityProvider.notifier).currentUserId;

    final incomingPending = affinityState.connections
        .where((c) => c.status == 'pending' && c.receiverId == currentUserId)
        .toList();

    final sentPending = affinityState.connections
        .where((c) => c.status == 'pending' && c.requesterId == currentUserId)
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Affinity',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
            onPressed: () => ref.read(affinityProvider.notifier).fetchAffinities(),
          ),
        ],
      ),
      body: affinityState.isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : RefreshIndicator(
              onRefresh: () => ref.read(affinityProvider.notifier).fetchAffinities(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Stats
                    _buildHeader(affinityState.connections.where((c) => c.status == 'accepted').length),

                    const SizedBox(height: 24),

                    // Incoming Requests
                    if (incomingPending.isNotEmpty) ...[
                      _sectionTitle('📬 Permintaan Masuk', Colors.amber),
                      const SizedBox(height: 12),
                      ...incomingPending.map((req) => _IncomingCard(req: req)),
                      const SizedBox(height: 24),
                    ],

                    // Sent Requests
                    if (sentPending.isNotEmpty) ...[
                      _sectionTitle('📤 Permintaan Terkirim', Colors.blue.shade300),
                      const SizedBox(height: 12),
                      ...sentPending.map((req) => _SentCard(req: req)),
                      const SizedBox(height: 24),
                    ],

                    // Slot Cards
                    _sectionTitle('💎 Slot Afinitas', Colors.white),
                    const SizedBox(height: 12),
                    AffinityPanel(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildHeader(int totalConnections) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.5), blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      child: Row(
        children: [
          const Text('🌟', style: TextStyle(fontSize: 40)),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Jaringan Afinitas', style: TextStyle(color: Colors.white70, fontSize: 12)),
              Text(
                '$totalConnections Koneksi Aktif',
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const Text('Bangun hubungan spesial yang bermakna', style: TextStyle(color: Colors.white60, fontSize: 11)),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1, end: 0);
  }

  Widget _sectionTitle(String title, Color color) {
    return Text(title, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.bold));
  }
}

class _IncomingCard extends ConsumerWidget {
  final dynamic req; // AffinityConnection
  const _IncomingCard({required this.req});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Map<String, Map<String, dynamic>> typeInfo = {
      'partner':  {'label': 'Pasangan 💑', 'color': const Color(0xFFFF6B9D)},
      'bro':      {'label': 'Saudara 🤝',  'color': const Color(0xFF4776E6)},
      'bestie':   {'label': 'Sahabat 👯',  'color': const Color(0xFF11998E)},
      'confidant':{'label': 'Kepercayaan 🤫', 'color': const Color(0xFFB24592)},
    };
    final info = typeInfo[req.affinityType] ?? {'label': req.affinityType, 'color': Colors.grey};
    final Color color = info['color'] as Color;
    final name = req.requesterUsername ?? 'Seseorang';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5), width: 1.5),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.2), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [color, color.withOpacity(0.5)]),
            ),
            child: CircleAvatar(
              backgroundImage: NetworkImage(
                req.requesterAvatar ?? 'https://api.dicebear.com/7.x/avataaars/png?seed=$name',
              ),
              radius: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                Text(
                  'Ingin menjadi ${info['label']} Anda',
                  style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          Row(
            children: [
              _actionBtn(
                icon: Icons.close_rounded,
                color: Colors.red.shade300,
                onTap: () async {
                  final ok = await ref.read(affinityProvider.notifier).respondAffinity(req.id, 'rejected');
                  if (ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ditolak')));
                  }
                },
              ),
              const SizedBox(width: 8),
              _actionBtn(
                icon: Icons.check_rounded,
                color: Colors.green,
                onTap: () async {
                  final ok = await ref.read(affinityProvider.notifier).respondAffinity(req.id, 'accepted');
                  if (ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Diterima! 🎉')));
                  }
                },
              ),
            ],
          )
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideX(begin: 0.1, end: 0);
  }

  Widget _actionBtn({required IconData icon, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          shape: BoxShape.circle,
          border: Border.all(color: color.withOpacity(0.5), width: 1.5),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }
}

class _SentCard extends StatelessWidget {
  final dynamic req;
  const _SentCard({required this.req});

  @override
  Widget build(BuildContext context) {
    final Map<String, String> labels = {
      'partner': 'Pasangan 💑', 'bro': 'Saudara 🤝', 'bestie': 'Sahabat 👯', 'confidant': 'Kepercayaan 🤫',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          const Icon(Icons.hourglass_top_rounded, color: Colors.amber, size: 20),
          const SizedBox(width: 12),
          Text(
            'Permintaan ${labels[req.affinityType] ?? req.affinityType} menunggu balasan...',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
