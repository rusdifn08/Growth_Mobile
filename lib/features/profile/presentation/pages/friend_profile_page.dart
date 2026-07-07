import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../../../chat/presentation/providers/chat_provider.dart';
import '../../../social/presentation/providers/affinity_provider.dart';

class FriendProfilePage extends ConsumerStatefulWidget {
  final Friend friend;
  const FriendProfilePage({super.key, required this.friend});

  @override
  ConsumerState<FriendProfilePage> createState() => _FriendProfilePageState();
}

class _FriendProfilePageState extends ConsumerState<FriendProfilePage> {
  bool isLoading = true;
  List<dynamic> todos = [];
  List<dynamic> notes = [];
  List<dynamic> habits = [];
  List<dynamic> weekly = [];
  Map<String, dynamic>? gamificationStats;

  @override
  void initState() {
    super.initState();
    _fetchFriendData();
  }

  Future<void> _fetchFriendData() async {
    try {
      final responses = await Future.wait([
        ApiClient.dio.get('/todos/user/${widget.friend.id}'),
        ApiClient.dio.get('/notes/user/${widget.friend.id}'),
        ApiClient.dio.get('/habits/user/${widget.friend.id}'),
        ApiClient.dio.get('/weekly/user/${widget.friend.id}').catchError((_) => Response(requestOptions: RequestOptions(path: ''), data: {'tasks': []})),
        ApiClient.dio.get('/gamification/profile/${widget.friend.id}').catchError((_) => Response(requestOptions: RequestOptions(path: ''), data: {})),
      ]);

      if (mounted) {
        setState(() {
          todos = responses[0].data;
          notes = responses[1].data;
          habits = responses[2].data;
          
          final weeklyData = responses[3].data;
          if (weeklyData is Map && weeklyData.containsKey('tasks')) {
             weekly = weeklyData['tasks'];
          } else if (weeklyData is List) {
             weekly = weeklyData;
          }

          final gData = responses[4].data;
          if (gData is Map && gData.containsKey('stats')) {
            gamificationStats = gData['stats'];
          }
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching friend data: $e');
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final affinityState = ref.watch(affinityProvider);
    final currentUserId = ref.read(affinityProvider.notifier).currentUserId;

    // A connection involving this friend
    final currentAffinity = affinityState.connections.where((c) =>
        c.requesterId == widget.friend.id || c.receiverId == widget.friend.id).firstOrNull;

    // I sent the request (waiting for their response)
    final iSentRequest = currentAffinity?.requesterId == currentUserId && currentAffinity?.status == 'pending';
    // They sent me a request (I can accept/decline)
    final theyRequestedMe = currentAffinity?.receiverId == currentUserId && currentAffinity?.status == 'pending';

    final isPartner = currentAffinity?.status == 'accepted' && currentAffinity?.affinityType == 'partner';
    final isAccepted = currentAffinity?.status == 'accepted';

    return Scaffold(
      backgroundColor: const Color(0xFFFFF7F2), // Peach background
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text('Profile', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black87),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            // Avatar
            Builder(
              builder: (context) {
                int tier = gamificationStats != null ? (gamificationStats!['tier'] as int? ?? 0) : 0;
                return Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // The Profile Picture base
                      Container(
                        width: tier > 0 && tier <= 5 ? 100 : 80,
                        height: tier > 0 && tier <= 5 ? 100 : 80,
                        decoration: BoxDecoration(
                          shape: tier > 5 || tier == 0 ? BoxShape.circle : BoxShape.rectangle,
                          borderRadius: tier > 0 && tier <= 5 ? BorderRadius.circular(16) : null,
                          color: const Color(0xFFE6D7CB),
                          border: tier == 0 ? Border.all(color: Colors.white, width: 4) : null,
                          image: DecorationImage(
                            image: NetworkImage(widget.friend.avatarUrl ?? 'https://api.dicebear.com/7.x/avataaars/png?seed=${widget.friend.username}'),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      // The Tier Border Overlay
                      if (tier > 0)
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            image: DecorationImage(
                              image: NetworkImage('${ApiClient.baseUrl}/gamification/border/$tier'),
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }
            ),
            const SizedBox(height: 16),
            Text(
              widget.friend.username,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.black87),
            ),
            const SizedBox(height: 4),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                SizedBox(width: 4),
                Text('Online', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
              ],
            ),
            const SizedBox(height: 30),

            // Stats Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildStatItem('Habits', habits.length.toString(), Icons.star_rounded, Colors.orange),
                  _buildStatItem('Tier', gamificationStats != null ? gamificationStats!['tier'].toString() : '1', Icons.shield_rounded, Colors.blue),
                  _buildStatItem('EXP', gamificationStats != null ? gamificationStats!['exp'].toString() : '0', Icons.auto_awesome, Colors.purple),
                  _buildStatItem('Jobs', todos.length.toString(), Icons.check_circle_rounded, Colors.green),
                ],
              ),
            ),
            
            const SizedBox(height: 30),
            
            // Content Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // == AFFINITY SECTION (REDESIGNED) ==
                  _buildAffinitySection(
                    context,
                    currentAffinity: currentAffinity,
                    iSentRequest: iSentRequest,
                    theyRequestedMe: theyRequestedMe,
                    isPartner: isPartner,
                    isAccepted: isAccepted,
                  ),

                  const SizedBox(height: 24),
                  const Text('Active Jobs', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  if (isLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (todos.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20.0),
                        child: Text("No active jobs.", style: TextStyle(color: Colors.grey)),
                      ),
                    )
                  else
                    ...todos.take(3).map((todo) => _buildTodoCard(todo)),

                  const SizedBox(height: 24),
                  const Text('Habit Tracking', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  if (isLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (habits.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20.0),
                        child: Text("No habits active.", style: TextStyle(color: Colors.grey)),
                      ),
                    )
                  else
                    ...habits.take(3).map((habit) => _buildHabitCard(habit)),

                  const SizedBox(height: 24),
                  const Text('Recent Notes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  if (isLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (notes.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20.0),
                        child: Text("No public notes.", style: TextStyle(color: Colors.grey)),
                      ),
                    )
                  else
                    ...notes.take(3).map((note) => _buildNoteCard(note)),

                  if (weekly.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const Text('Weekly Tasks', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    ...weekly.take(3).map((w) => _buildWeeklyCard(w)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildAffinitySection(
    BuildContext context, {
    required dynamic currentAffinity,
    required bool iSentRequest,
    required bool theyRequestedMe,
    required bool isPartner,
    required bool isAccepted,
  }) {
    final Map<String, Map<String, dynamic>> typeInfo = {
      'partner':  {'label': 'Pasangan', 'emoji': '💑', 'color1': const Color(0xFFFF6B9D), 'color2': const Color(0xFFFF8E53)},
      'bro':      {'label': 'Saudara',  'emoji': '🤝', 'color1': const Color(0xFF4776E6), 'color2': const Color(0xFF8E54E9)},
      'bestie':   {'label': 'Sahabat',  'emoji': '👯', 'color1': const Color(0xFF11998E), 'color2': const Color(0xFF38EF7D)},
      'confidant':{'label': 'Kepercayaan','emoji': '🤫','color1': const Color(0xFFB24592), 'color2': const Color(0xFFF15F79)},
    };

    if (currentAffinity == null) {
      // No connection: show 4 type request buttons
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Buat Koneksi Afinitas', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('Pilih jenis hubungan spesial Anda', style: TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.4,
            children: typeInfo.entries.map((e) {
              final info = e.value;
              return GestureDetector(
                onTap: () {
                  ref.read(affinityProvider.notifier).requestAffinity(widget.friend.id, e.key).then((ok) {
                    if (ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Permintaan ${info['label']} terkirim! 🎉')));
                    }
                  });
                },
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [info['color1'] as Color, info['color2'] as Color]),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: (info['color1'] as Color).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))],
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      Text(info['emoji'] as String, style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 8),
                      Text(info['label'] as String, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      );
    }

    // Sent pending
    if (iSentRequest) {
      final info = typeInfo[currentAffinity.affinityType] ?? typeInfo['partner']!;
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [(info['color1'] as Color).withOpacity(0.15), (info['color2'] as Color).withOpacity(0.08)]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: (info['color1'] as Color).withOpacity(0.4)),
        ),
        child: Row(
          children: [
            Text(info['emoji'] as String, style: const TextStyle(fontSize: 30)),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Permintaan ${info['label']} Terkirim', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const Text('Menunggu konfirmasi dari mereka...', style: TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
            const Spacer(),
            const Icon(Icons.hourglass_top_rounded, color: Colors.amber),
          ],
        ),
      );
    }

    // Received pending — I can accept/decline
    if (theyRequestedMe) {
      final info = typeInfo[currentAffinity.affinityType] ?? typeInfo['partner']!;
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [(info['color1'] as Color).withOpacity(0.2), (info['color2'] as Color).withOpacity(0.1)]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: (info['color1'] as Color).withOpacity(0.5), width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(info['emoji'] as String, style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ingin menjadi ${info['label']} Anda!', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const Text('Terima atau tolak permintaan ini', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => ref.read(affinityProvider.notifier).respondAffinity(currentAffinity.id, 'rejected'),
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: const Text('Tolak'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => ref.read(affinityProvider.notifier).respondAffinity(currentAffinity.id, 'accepted'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: info['color1'] as Color,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Terima 🎉'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // Accepted: show type badge + if partner, show Quick Actions
    final info = typeInfo[currentAffinity.affinityType] ?? typeInfo['partner']!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [info['color1'] as Color, info['color2'] as Color], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: (info['color1'] as Color).withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(info['emoji'] as String, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${info['label']} Anda', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  const Text('Hubungan afinitas aktif ✨', style: TextStyle(color: Colors.white70, fontSize: 11)),
                ],
              ),
            ],
          ),
          if (isPartner) ...[
            const SizedBox(height: 16),
            const Text('Quick Actions 💖', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _quickActionBtn('💧', 'Minum Air', 'drink_water'),
                _quickActionBtn('💩', 'Poop', 'poop'),
                _quickActionBtn('🛌', 'Tidur', 'sleep'),
                _quickActionBtn('💭', 'Thinking', 'thinking'),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _quickActionBtn(String emoji, String label, String action) {
    return GestureDetector(
      onTap: () {
        ref.read(affinityProvider.notifier).sendInteraction(widget.friend.id, action).then((ok) {
          if (ok) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$emoji Ping terkirim!')));
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.25),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestBtn(String label, String type, Color color) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withOpacity(0.1),
        foregroundColor: color,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      onPressed: () {
        ref.read(affinityProvider.notifier).requestAffinity(widget.friend.id, type).then((success) {
          if (success && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Request sent!')));
          }
        });
      },
      child: Text(label),
    );
  }

  Widget _buildActionBtn(String label, String action, Color color) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      onPressed: () {
        ref.read(affinityProvider.notifier).sendInteraction(widget.friend.id, action).then((_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Sent ping!')));
          }
        });
      },
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildTodoCard(dynamic todo) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.work_outline, color: Colors.orange),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(todo['title'] ?? 'Untitled', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(todo['category'] ?? 'Task', style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              todo['is_completed'] == true ? 'Done' : 'In Progress',
              style: TextStyle(color: Colors.orange.shade800, fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHabitCard(dynamic habit) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.purple.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.purple.shade100),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.purple.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.repeat_rounded, color: Colors.purple),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(habit['title'] ?? 'Habit', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyCard(dynamic weeklyTask) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.teal.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.teal.shade100),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.teal.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.calendar_today_rounded, color: Colors.teal),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(weeklyTask['title'] ?? 'Weekly Task', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteCard(dynamic note) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.description_outlined, color: Colors.blue, size: 20),
              const SizedBox(width: 8),
              Text(note['title'] ?? 'Note', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blue)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            note['content'] ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.black87),
          ),
        ],
      ),
    );
  }
}
