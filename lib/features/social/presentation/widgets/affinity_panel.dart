import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:ui';
import '../../data/models/affinity_model.dart';
import '../providers/affinity_provider.dart';
import '../../../../core/providers/auth_provider.dart';

/// A full-featured, beautifully designed Affinity panel
class AffinityPanel extends ConsumerWidget {
  const AffinityPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final affinityState = ref.watch(affinityProvider);
    final currentUserId = ref.read(affinityProvider.notifier).currentUserId;

    final incomingPending = affinityState.connections
        .where((c) => c.status == 'pending' && c.receiverId == currentUserId)
        .toList();

    final accepted = affinityState.connections.where((c) => c.status == 'accepted').toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // -- Incoming Requests Banner
        if (incomingPending.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text('Incoming Requests', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          ...incomingPending.map((req) => _IncomingRequestCard(req: req, ref: ref)),
          const SizedBox(height: 24),
        ],

        // -- Affinity Slots
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 12),
          child: Text('My Affinities', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),

        Row(
          children: [
            Expanded(child: _AffinitySlotCard(
              label: 'Pasangan', emoji: '💑', type: 'partner',
              max: 1, color1: const Color(0xFFFF6B9D), color2: const Color(0xFFFF8E53),
              count: accepted.where((c) => c.affinityType == 'partner').length,
            )),
            const SizedBox(width: 12),
            Expanded(child: _AffinitySlotCard(
              label: 'Saudara', emoji: '🤝', type: 'bro',
              max: 4, color1: const Color(0xFF4776E6), color2: const Color(0xFF8E54E9),
              count: accepted.where((c) => c.affinityType == 'bro').length,
            )),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _AffinitySlotCard(
              label: 'Sahabat', emoji: '👯', type: 'bestie',
              max: 4, color1: const Color(0xFF11998E), color2: const Color(0xFF38EF7D),
              count: accepted.where((c) => c.affinityType == 'bestie').length,
            )),
            const SizedBox(width: 12),
            Expanded(child: _AffinitySlotCard(
              label: 'Kepercayaan', emoji: '🤫', type: 'confidant',
              max: 5, color1: const Color(0xFFB24592), color2: const Color(0xFFF15F79),
              count: accepted.where((c) => c.affinityType == 'confidant').length,
            )),
          ],
        ),
      ],
    );
  }
}

class _IncomingRequestCard extends StatelessWidget {
  final AffinityConnection req;
  final WidgetRef ref;

  const _IncomingRequestCard({required this.req, required this.ref});

  @override
  Widget build(BuildContext context) {
    final Map<String, Map<String, dynamic>> typeInfo = {
      'partner': {'label': 'Pasangan', 'emoji': '💑', 'color': const Color(0xFFFF6B9D)},
      'bro':     {'label': 'Saudara',  'emoji': '🤝', 'color': const Color(0xFF4776E6)},
      'bestie':  {'label': 'Sahabat',  'emoji': '👯', 'color': const Color(0xFF11998E)},
      'confidant':{'label': 'Kepercayaan','emoji': '🤫','color': const Color(0xFFB24592)},
    };
    final info = typeInfo[req.affinityType] ?? {'label': req.affinityType, 'emoji': '✨', 'color': Colors.grey};
    final Color color = info['color'] as Color;
    final name = req.requesterUsername ?? 'Someone';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4), width: 1.5),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundImage: NetworkImage(
              req.requesterAvatar ?? 'https://api.dicebear.com/7.x/avataaars/png?seed=$name',
            ),
            radius: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                Row(
                  children: [
                    Text(info['emoji'] as String, style: const TextStyle(fontSize: 14)),
                    const SizedBox(width: 4),
                    Text(
                      'Ingin menjadi ${info['label']} Anda',
                      style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Row(
            children: [
              _RoundIconBtn(
                icon: Icons.close_rounded,
                color: Colors.red.shade300,
                onTap: () => ref.read(affinityProvider.notifier).respondAffinity(req.id, 'rejected'),
              ),
              const SizedBox(width: 8),
              _RoundIconBtn(
                icon: Icons.check_rounded,
                color: Colors.green,
                onTap: () => ref.read(affinityProvider.notifier).respondAffinity(req.id, 'accepted'),
              ),
            ],
          )
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideX(begin: 0.1, end: 0);
  }
}

class _RoundIconBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _RoundIconBtn({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          shape: BoxShape.circle,
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
    );
  }
}

class _AffinitySlotCard extends StatelessWidget {
  final String label, emoji, type;
  final int count, max;
  final Color color1, color2;
  const _AffinitySlotCard({
    required this.label, required this.emoji, required this.type,
    required this.count, required this.max, required this.color1, required this.color2,
  });

  @override
  Widget build(BuildContext context) {
    final isFull = count >= max;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [color1, color2], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: color1.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 4),
          Row(
            children: [
              Text('$count / $max', style: const TextStyle(color: Colors.white70, fontSize: 12)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isFull ? Colors.white.withOpacity(0.3) : Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isFull ? 'Full' : 'Open',
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: max > 0 ? count / max : 0,
              backgroundColor: Colors.white.withOpacity(0.3),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              minHeight: 4,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.95, 0.95), end: const Offset(1, 1));
  }
}
