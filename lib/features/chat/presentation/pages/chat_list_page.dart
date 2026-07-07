import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/chat_provider.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/local_database.dart';

import '../../../../core/providers/auth_provider.dart';

import 'dart:ui';
import '../../../../design_system/atoms/glass_card.dart';

class ChatListPage extends ConsumerStatefulWidget {
  const ChatListPage({super.key});

  @override
  ConsumerState<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends ConsumerState<ChatListPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _friendCodeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  void _addFriendDialog(BuildContext context, WidgetRef ref) {
    bool isSubmitting = false;
    _friendCodeController.clear();

    showDialog(
      context: context,
      builder: (ctx) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: StatefulBuilder(
            builder: (context, setState) {
              return Dialog(
                backgroundColor: Colors.transparent,
                elevation: 0,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(color: const Color(0xFF6B4EFF).withOpacity(0.2), blurRadius: 30, offset: const Offset(0, 10))
                    ],
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6B4EFF).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.person_add_rounded, size: 40, color: Color(0xFF6B4EFF)),
                      ),
                      const SizedBox(height: 24),
                      const Text('Add New Friend', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.black87)),
                      const SizedBox(height: 8),
                      const Text('Enter your friend\'s 6-digit Social Code to connect and chat!', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, fontSize: 14)),
                      const SizedBox(height: 24),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
                        ),
                        child: TextField(
                          controller: _friendCodeController,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: 12, color: Color(0xFF6B4EFF)),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: '000000',
                            hintStyle: TextStyle(color: Colors.grey.shade300, letterSpacing: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                            filled: true,
                            fillColor: Colors.transparent,
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () => Navigator.pop(context),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                              child: Text('Cancel', style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.bold, fontSize: 16)),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isSubmitting ? null : () async {
                                if (_friendCodeController.text.length != 6) return;
                                setState(() => isSubmitting = true);
                                try {
                                  final response = await ApiClient.dio.get('/friends/search/${_friendCodeController.text}');
                                  final friendUsername = response.data['username'];
                                  final friendAvatarUrl = response.data['avatar_url'];
                                  
                                  if (context.mounted) {
                                    setState(() => isSubmitting = false);
                                    Navigator.pop(context);
                                    
                                    showDialog(
                                      context: context,
                                      builder: (context2) => Dialog(
                                        backgroundColor: Colors.transparent,
                                        elevation: 0,
                                        child: Container(
                                          padding: const EdgeInsets.all(24),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(32),
                                            boxShadow: [BoxShadow(color: const Color(0xFF6B4EFF).withOpacity(0.3), blurRadius: 30)],
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Text('Found Someone!', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.black87)),
                                              const SizedBox(height: 24),
                                              CircleAvatar(
                                                radius: 50,
                                                backgroundColor: const Color(0xFF6B4EFF).withOpacity(0.1),
                                                backgroundImage: NetworkImage(friendAvatarUrl ?? 'https://api.dicebear.com/7.x/avataaars/png?seed=$friendUsername'),
                                              ),
                                              const SizedBox(height: 16),
                                              Text(friendUsername, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                                              const SizedBox(height: 8),
                                              const Text('Do you want to send a friend request?', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                                              const SizedBox(height: 32),
                                              Row(
                                                children: [
                                                  Expanded(child: TextButton(onPressed: () => Navigator.pop(context2), child: const Text('Cancel', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)))),
                                                  const SizedBox(width: 16),
                                                  Expanded(
                                                    child: ElevatedButton(
                                                      style: ElevatedButton.styleFrom(
                                                        backgroundColor: const Color(0xFF6B4EFF),
                                                        padding: const EdgeInsets.symmetric(vertical: 16),
                                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                                      ),
                                                      onPressed: () async {
                                                        try {
                                                          await ref.read(chatProvider.notifier).addFriend(_friendCodeController.text);
                                                          if (context2.mounted) {
                                                            Navigator.pop(context2);
                                                            ScaffoldMessenger.of(context2).showSnackBar(const SnackBar(content: Text('Friend request sent!'), backgroundColor: Colors.green));
                                                          }
                                                        } catch (e) {
                                                          if (context2.mounted) {
                                                            Navigator.pop(context2);
                                                            ScaffoldMessenger.of(context2).showSnackBar(const SnackBar(content: Text('Error sending request'), backgroundColor: Colors.red));
                                                          }
                                                        }
                                                      },
                                                      child: const Text('Send Request', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                                    )
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        )
                                      )
                                    );
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    setState(() => isSubmitting = false);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Social code not found!'), backgroundColor: Colors.red),
                                    );
                                  }
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF6B4EFF),
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                elevation: 0,
                              ),
                              child: isSubmitting 
                                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : const Text('Search', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatProvider);
    final user = ref.watch(authProvider);
    final myCode = user?.friendCode ?? '------';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Messages', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w900, fontSize: 24)),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1_rounded, color: Color(0xFF6B4EFF)),
            onPressed: () => _addFriendDialog(context, ref),
          ),
          GestureDetector(
            onTap: () => context.push('/profile'),
            child: Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: CircleAvatar(
                radius: 18,
                backgroundImage: NetworkImage(user?.avatarUrl ?? 'https://api.dicebear.com/7.x/avataaars/png?seed=${user?.username ?? 'default'}'),
                backgroundColor: Colors.white,
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF6B4EFF),
          labelColor: const Color(0xFF6B4EFF),
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: 'My Friends'),
            Tab(text: 'Requests'),
          ],
        ),
      ),
      body: Column(
        children: [
          // My Code Banner
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF6B4EFF), Color(0xFF9C27B0)]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: const Color(0xFF6B4EFF).withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('My Social Code', style: TextStyle(color: Colors.white70)),
                Row(
                  children: [
                    Text(myCode, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 2)),
                    const SizedBox(width: 8),
                    const Icon(Icons.copy_rounded, color: Colors.white, size: 16),
                  ],
                ),
              ],
            ),
          ).animate().fadeIn().slideY(begin: -0.1, end: 0),
          
          Expanded(
            child: chatState.isLoading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabController,
                    children: [
                      // Friends List
                      ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: chatState.friends.where((f) => f.status == 'accepted').length,
                        itemBuilder: (context, index) {
                          final friend = chatState.friends.where((f) => f.status == 'accepted').toList()[index];
                          return _buildFriendTile(context, ref, friend).animate().fadeIn(delay: Duration(milliseconds: 100 * index)).slideX();
                        },
                      ),
                      // Requests List
                      ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: chatState.friends.where((f) => f.status == 'pending').length,
                        itemBuilder: (context, index) {
                          final friend = chatState.friends.where((f) => f.status == 'pending').toList()[index];
                          return _buildRequestTile(context, ref, friend).animate().fadeIn().slideX();
                        },
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendTile(BuildContext context, WidgetRef ref, Friend friend) {
    final user = ref.read(authProvider);
    final currentUserId = user?.id ?? '';

    return Dismissible(
      key: ValueKey(friend.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (direction) async {
        return await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete Chat'),
            content: const Text('Are you sure you want to delete this chat history?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
            ],
          ),
        );
      },
      onDismissed: (direction) {
        ref.read(chatProvider.notifier).deleteHistory(friend.id);
      },
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
      ),
      child: FutureBuilder<Map<String, dynamic>?>(
        future: LocalDatabase.instance.getLastMessage(currentUserId, friend.id),
        builder: (context, snapshot) {
          String lastMessage = 'Tap to chat...';
          String timeString = '';
          
          if (snapshot.hasData && snapshot.data != null) {
            final msg = snapshot.data!;
            lastMessage = msg['message_type'] == 'text' ? msg['content'] : 'Sent a ${msg['message_type']}';
            final dt = DateTime.parse(msg['created_at']);
            final now = DateTime.now();
            if (now.difference(dt).inDays > 0) {
              timeString = '${dt.day}/${dt.month}';
            } else {
              timeString = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
            }
          }

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5))],
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              leading: CircleAvatar(
                radius: 28,
                backgroundColor: const Color(0xFF6B4EFF).withOpacity(0.1),
                backgroundImage: NetworkImage(friend.avatarUrl ?? 'https://api.dicebear.com/7.x/avataaars/png?seed=${friend.username}'),
              ),
              title: Text(friend.username, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Colors.black87)),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  lastMessage,
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              trailing: timeString.isNotEmpty
                  ? Text(timeString, style: TextStyle(color: Colors.grey.shade400, fontSize: 12, fontWeight: FontWeight.bold))
                  : null,
              onTap: () {
                ref.read(chatProvider.notifier).loadChatHistory(friend.id);
                context.push('/chat_room', extra: friend).then((_) {
                  // Refresh the tile when returning from chat room
                  if (context.mounted) {
                    // ignore: invalid_use_of_protected_member
                    ref.read(chatProvider.notifier).state = ref.read(chatProvider).copyWith(); 
                  }
                });
              },
            ),
          );
        }
      ),
    );
  }

  Widget _buildRequestTile(BuildContext context, WidgetRef ref, Friend friend) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: Colors.orange.withOpacity(0.1),
          child: const Icon(Icons.person, color: Colors.orange),
        ),
        title: Text(friend.username, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: const Text('Wants to be friends'),
        trailing: ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6B4EFF), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          onPressed: () {
            ref.read(chatProvider.notifier).acceptFriend(friend.id);
          },
          child: const Text('Accept', style: TextStyle(color: Colors.white)),
        ),
      ),
    );
  }
}

