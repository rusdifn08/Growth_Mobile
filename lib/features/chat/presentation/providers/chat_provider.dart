import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/network/local_database.dart';
import '../../../../core/utils/interaction_animator.dart';
import 'package:path_provider/path_provider.dart';

class ChatMessage {
  final String id;
  final String senderId;
  final String receiverId;
  final String content;
  final String messageType;
  final String createdAt;
  final String? localFilePath;
  final bool isRead;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.content,
    required this.messageType,
    required this.createdAt,
    this.localFilePath,
    this.isRead = false,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] ?? '',
      senderId: json['sender_id'],
      receiverId: json['receiver_id'],
      content: json['content'],
      messageType: json['message_type'],
      createdAt: json['created_at'] ?? DateTime.now().toIso8601String(),
      localFilePath: json['local_file_path'],
      isRead: json['is_read'] == 1 || json['is_read'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sender_id': senderId,
      'receiver_id': receiverId,
      'content': content,
      'message_type': messageType,
      'created_at': createdAt,
      'local_file_path': localFilePath,
      'is_read': isRead ? 1 : 0,
    };
  }

  ChatMessage copyWith({String? localFilePath, bool? isRead}) {
    return ChatMessage(
      id: id,
      senderId: senderId,
      receiverId: receiverId,
      content: content,
      messageType: messageType,
      createdAt: createdAt,
      localFilePath: localFilePath ?? this.localFilePath,
      isRead: isRead ?? this.isRead,
    );
  }
}

class Friend {
  final String id;
  final String username;
  final String status;
  final String? avatarUrl;
  final int tier;
  final int exp;

  Friend({
    required this.id,
    required this.username,
    required this.status,
    this.avatarUrl,
    this.tier = 1,
    this.exp = 0,
  });

  factory Friend.fromJson(Map<String, dynamic> json) {
    return Friend(
      id: json['id'],
      username: json['username'],
      status: json['status'],
      avatarUrl: json['avatar_url'],
      tier: json['tier'] ?? 1,
      exp: json['exp'] ?? 0,
    );
  }
}

class ChatState {
  final List<Friend> friends;
  final List<ChatMessage> currentMessages;
  final bool isLoading;
  final int unreadCount;
  final String? activeChatRoomId;

  ChatState({
    this.friends = const [],
    this.currentMessages = const [],
    this.isLoading = false,
    this.unreadCount = 0,
    this.activeChatRoomId,
  });

  ChatState copyWith({
    List<Friend>? friends,
    List<ChatMessage>? currentMessages,
    bool? isLoading,
    int? unreadCount,
    String? activeChatRoomId,
  }) {
    return ChatState(
      friends: friends ?? this.friends,
      currentMessages: currentMessages ?? this.currentMessages,
      isLoading: isLoading ?? this.isLoading,
      unreadCount: unreadCount ?? this.unreadCount,
      activeChatRoomId: activeChatRoomId ?? this.activeChatRoomId,
    );
  }
}

class ChatNotifier extends StateNotifier<ChatState> {
  WebSocketChannel? _channel;
  Timer? _reconnectTimer;
  bool _isConnected = false;
  bool _isConnecting = false;
  bool _isDisposed = false;
  int _reconnectAttempts = 0;
  final List<Map<String, dynamic>> _pendingOutbound = [];
  final String? currentUserId;

  ChatNotifier(this.currentUserId) : super(ChatState()) {
    if (currentUserId != null && currentUserId!.isNotEmpty) {
      fetchFriends();
      _connectWebSocket();
    }
  }

  void setActiveChatRoom(String? friendId) {
    state = state.copyWith(activeChatRoomId: friendId);
    if (friendId != null) {
      // Optional: Clear unread count when opening a chat
      state = state.copyWith(unreadCount: 0);
    }
  }

  void _connectWebSocket() {
    if (_isDisposed || currentUserId == null || currentUserId!.isEmpty) return;
    if (_isConnected || _isConnecting) return;

    _isConnecting = true;
    _reconnectTimer?.cancel();

    final uri = ApiClient.websocketUri(currentUserId!);
    debugPrint('Connecting chat WebSocket: $uri');

    _channel = WebSocketChannel.connect(
      uri,
    );

    _channel!.ready.then((_) {
      if (_isDisposed) return;
      _isConnected = true;
      _isConnecting = false;
      _reconnectAttempts = 0;
      debugPrint('Chat WebSocket connected');
      _flushPendingMessages();
    }).catchError((error) {
      debugPrint('WebSocket connect failed: $error');
      _isConnected = false;
      _isConnecting = false;
      _scheduleReconnect();
    });

    _channel!.stream.listen((message) async {
      final data = jsonDecode(message);
      final newMsg = ChatMessage.fromJson(data);
      await _handleIncomingMessage(newMsg);
    }, onError: (error) {
      debugPrint('WebSocket Error: $error');
      _isConnected = false;
      _isConnecting = false;
      _scheduleReconnect();
    }, onDone: () {
      debugPrint('Chat WebSocket disconnected');
      _isConnected = false;
      _isConnecting = false;
      _channel = null;
      _scheduleReconnect();
    });
  }

  void _scheduleReconnect() {
    if (_isDisposed || currentUserId == null || currentUserId!.isEmpty) return;
    if (_reconnectTimer?.isActive ?? false) return;

    _reconnectAttempts++;
    final delaySeconds = _reconnectAttempts >= 6 ? 30 : _reconnectAttempts * 2;
    _reconnectTimer = Timer(Duration(seconds: delaySeconds), _connectWebSocket);
  }

  void _sendPayload(Map<String, dynamic> payload) {
    if (_isConnected && _channel != null) {
      _channel!.sink.add(jsonEncode(payload));
      return;
    }

    _pendingOutbound.add(payload);
    _connectWebSocket();
  }

  void _flushPendingMessages() {
    if (!_isConnected || _channel == null || _pendingOutbound.isEmpty) return;

    final pending = List<Map<String, dynamic>>.from(_pendingOutbound);
    _pendingOutbound.clear();

    for (final payload in pending) {
      _channel!.sink.add(jsonEncode(payload));
    }
  }

  Future<void> _handleIncomingMessage(ChatMessage newMsg) async {
    // Check for affinity interaction
    if (newMsg.messageType == 'affinity_interaction') {
      InteractionAnimator.showInteraction(newMsg.content);
      return;
    }

    // Check for affinity request
    if (newMsg.messageType == 'affinity_request') {
      // Trigger refresh of affinities if we want
      // For a quick MVP, we could just show a snackbar or ignore until they open page
      return;
    }

    if (newMsg.messageType == 'read_receipt') {
      final msgId = newMsg.content;
      await LocalDatabase.instance.updateMessageReadStatus(msgId, true);
      if (mounted) {
        state = state.copyWith(
          currentMessages: state.currentMessages
              .map((m) => m.id == msgId ? m.copyWith(isRead: true) : m)
              .toList(),
        );
      }
      return;
    }

    if (newMsg.messageType == 'delivery_ack') {
      debugPrint('Chat delivery ack: ${newMsg.content}');
      return;
    }

    if (newMsg.messageType == 'error') {
      debugPrint('Chat backend error: ${newMsg.content}');
      return;
    }

    ChatMessage finalMsg = newMsg;

    // 1. Save to local DB first
    await LocalDatabase.instance.insertMessage(finalMsg.toMap());

    // 2. Download media if needed
    if (finalMsg.messageType == 'image' || finalMsg.messageType == 'video') {
      try {
        final appDir = await getApplicationDocumentsDirectory();
        final ext = finalMsg.messageType == 'video' ? 'mp4' : 'jpg';
        final fileName = '${finalMsg.id}.$ext';
        final savePath = '${appDir.path}/$fileName';

        await ApiClient.dio.download(finalMsg.content, savePath);

        finalMsg = finalMsg.copyWith(localFilePath: savePath);
        await LocalDatabase.instance
            .updateMessageLocalPath(finalMsg.id, savePath);
      } catch (e) {
        debugPrint('Media download error: $e');
      }
    }

    // 3. Update UI state
    if (!mounted) return;
    if (state.activeChatRoomId == finalMsg.senderId ||
        state.activeChatRoomId == finalMsg.receiverId) {
      state =
          state.copyWith(currentMessages: [...state.currentMessages, finalMsg]);
      // If we are actively in the chat, send read receipt automatically
      if (state.activeChatRoomId == finalMsg.senderId) {
        markMessageAsRead(finalMsg.id, finalMsg.senderId);
      }
    } else {
      state = state.copyWith(unreadCount: state.unreadCount + 1);
    }
  }

  void markMessageAsRead(String msgId, String senderId) {
    if (currentUserId == null) return;
    final receipt = {
      'id': const Uuid().v4(),
      'sender_id': currentUserId,
      'receiver_id': senderId,
      'content': msgId,
      'message_type': 'read_receipt',
    };
    _sendPayload(receipt);
  }

  Future<void> fetchFriends() async {
    if (currentUserId == null || !mounted) return;
    state = state.copyWith(isLoading: true);
    try {
      final response = await ApiClient.dio.get('/friends/$currentUserId');
      final List<dynamic> data = response.data;
      if (mounted) {
        state = state.copyWith(
          friends: data.map((e) => Friend.fromJson(e)).toList(),
          isLoading: false,
        );
      }
    } catch (e) {
      debugPrint('Error fetching friends: $e');
      if (mounted) {
        state = state.copyWith(
          friends: [
            Friend(
                id: '00000000-0000-0000-0000-000000000002',
                username: 'Sarah Designer',
                status: 'accepted'),
            Friend(
                id: '00000000-0000-0000-0000-000000000003',
                username: 'Alex Developer',
                status: 'accepted'),
          ],
          isLoading: false,
        );
      }
    }
  }

  Future<void> loadChatHistory(String friendId) async {
    if (currentUserId == null || !mounted) return;

    // 1. Load from local SQLite instantly
    try {
      final localData =
          await LocalDatabase.instance.getMessages(currentUserId!, friendId);
      final localMessages =
          localData.map((e) => ChatMessage.fromJson(e)).toList();
      if (mounted) state = state.copyWith(currentMessages: localMessages);
    } catch (e) {
      debugPrint('Error loading local history: $e');
    }

    // 2. Fetch from backend and sync
    try {
      final response =
          await ApiClient.dio.get('/chat/history/$currentUserId/$friendId');
      final List<dynamic> data = response.data;
      final serverMessages = data.map((e) => ChatMessage.fromJson(e)).toList();

      // Update DB and UI
      for (var sMsg in serverMessages) {
        // Simple sync: check if exists in UI state, if not, insert
        final exists = state.currentMessages.any((m) => m.id == sMsg.id);
        if (!exists) {
          await _handleIncomingMessage(sMsg);
        }
      }

      // Reload from local to get updated paths
      final updatedData =
          await LocalDatabase.instance.getMessages(currentUserId!, friendId);
      if (mounted) {
        state = state.copyWith(
            currentMessages:
                updatedData.map((e) => ChatMessage.fromJson(e)).toList());
        // Send read receipts for any unread messages we just loaded
        for (var msg in state.currentMessages) {
          if (msg.receiverId == currentUserId && !msg.isRead) {
            markMessageAsRead(msg.id, msg.senderId);
            // We should also ideally mark it as read in the local DB so we don't spam receipts on next load.
            // For MVP, just updating state is fine, but it will be better to update DB.
          }
        }
      }
    } catch (e) {
      debugPrint('Error syncing chat history: $e');
    }
  }

  void sendMessage(String friendId, String content, String type) {
    if (currentUserId == null) return;

    // Generate UUID v4 for the message
    final msgId = const Uuid().v4();

    final msg = {
      'id': msgId,
      'sender_id': currentUserId,
      'receiver_id': friendId,
      'content': content,
      'message_type': type,
    };

    // 1. Add to local UI & DB
    final localMsg = ChatMessage(
      id: msgId,
      senderId: currentUserId!,
      receiverId: friendId,
      content: content,
      messageType: type,
      createdAt: DateTime.now().toIso8601String(),
    );
    state =
        state.copyWith(currentMessages: [...state.currentMessages, localMsg]);
    LocalDatabase.instance.insertMessage(localMsg.toMap());

    // 2. Send via WebSocket; queue it if the socket is reconnecting.
    _sendPayload(msg);
  }

  Future<void> deleteHistory(String friendId) async {
    if (currentUserId == null) return;
    try {
      // 1. Delete local
      await LocalDatabase.instance.deleteChatHistory(currentUserId!, friendId);
      // 2. Clear UI
      if (state.activeChatRoomId == friendId) {
        state = state.copyWith(currentMessages: []);
      }
      // 3. Delete remote
      await ApiClient.dio.delete('/chat/history/$currentUserId/$friendId');
    } catch (e) {
      debugPrint('Error deleting chat history: $e');
    }
  }

  Future<void> deleteSingleMessage(String msgId) async {
    if (currentUserId == null) return;
    try {
      // 1. Delete local
      await LocalDatabase.instance.deleteSingleMessage(msgId);
      // 2. Update UI
      state = state.copyWith(
        currentMessages:
            state.currentMessages.where((msg) => msg.id != msgId).toList(),
      );
      // 3. Delete remote
      await ApiClient.dio.delete('/chat/message/$msgId');
    } catch (e) {
      debugPrint('Error deleting single message: $e');
    }
  }

  Future<void> addFriend(String friendCode) async {
    if (currentUserId == null) return;
    try {
      await ApiClient.dio.post('/friends', data: {
        'sender_id': currentUserId,
        'friend_code': friendCode,
      });
      fetchFriends();
    } catch (e) {
      debugPrint('Error adding friend: $e');
      rethrow;
    }
  }

  Future<void> acceptFriend(String requesterId) async {
    if (currentUserId == null) return;
    try {
      await ApiClient.dio.post('/friends/accept', data: {
        'sender_id': currentUserId,
        'requester_id': requesterId,
      });
      fetchFriends();
    } catch (e) {
      debugPrint('Error accepting friend: $e');
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _reconnectTimer?.cancel();
    _channel?.sink.close();
    super.dispose();
  }
}

final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  final user = ref.watch(authProvider);
  return ChatNotifier(user?.id);
});
