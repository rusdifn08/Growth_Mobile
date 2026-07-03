import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/chat_provider.dart';

import 'dart:io';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:video_compress/video_compress.dart';
import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';

class ChatRoomPage extends ConsumerStatefulWidget {
  final Friend friend;
  const ChatRoomPage({super.key, required this.friend});

  @override
  ConsumerState<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends ConsumerState<ChatRoomPage> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _showEmojiPicker = false;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (_focusNode.hasFocus) {
        setState(() => _showEmojiPicker = false);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(chatProvider.notifier).setActiveChatRoom(widget.friend.id);
      ref.read(chatProvider.notifier).loadChatHistory(widget.friend.id);
      _scrollToBottom();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _sendMessage(String type, String content) {
    if (content.trim().isEmpty && type == 'text') return;
    ref.read(chatProvider.notifier).sendMessage(widget.friend.id, content, type);
    _controller.clear();
    _scrollToBottom();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      Future.delayed(const Duration(milliseconds: 100), () {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    }
  }

  Future<void> _pickAndUploadMedia() async {
    FilePickerResult? result = await FilePicker.pickFiles(type: FileType.media);
    if (result != null) {
      PlatformFile file = result.files.single;
      String? uploadPath = file.path;
      String messageType = 'image';
      
      if (file.extension == 'mp4' || file.extension == 'mov') {
        messageType = 'video';
        try {
          final info = await VideoCompress.getMediaInfo(file.path!);
          if (info.duration != null && info.duration! > 6000) {
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Video must be 5 seconds or less')));
            return;
          }
          final compressed = await VideoCompress.compressVideo(
            file.path!,
            quality: VideoQuality.LowQuality,
            deleteOrigin: false,
          );
          uploadPath = compressed?.file?.path;
        } catch (e) {
          print('Video compress error: $e');
        }
      }
      
      if (uploadPath != null) {
        try {
          FormData formData = FormData.fromMap({
            "file": await MultipartFile.fromFile(uploadPath, filename: file.name),
          });
          final response = await ApiClient.dio.post('/upload', data: formData);
          _sendMessage(messageType, response.data['url']);
        } catch (e) {
          print('Upload failed: $e');
        }
      }
    }
  }

  void _showAttachmentMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.image, color: Colors.blue),
              title: const Text('Photo/Video (max 5s)'),
              onTap: () {
                Navigator.pop(context);
                _pickAndUploadMedia();
              },
            ),
            ListTile(
              leading: const Icon(Icons.check_box, color: Colors.green),
              title: const Text('Share Todo'),
              onTap: () {
                Navigator.pop(context);
                _sendMessage('shared_todo', 'Daily Standup Prep');
              },
            ),
            ListTile(
              leading: const Icon(Icons.notes, color: Colors.orange),
              title: const Text('Share Note'),
              onTap: () {
                Navigator.pop(context);
                _sendMessage('shared_note', 'Project Ideas 2027');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatProvider);
    final String? currentUserId = ref.read(chatProvider.notifier).currentUserId;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        title: GestureDetector(
          onTap: () {
            context.push('/friend_profile', extra: widget.friend);
          },
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: const Color(0xFF6B4EFF).withOpacity(0.1),
                child: Text(widget.friend.username[0].toUpperCase(), style: const TextStyle(color: Color(0xFF6B4EFF), fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.friend.username, style: const TextStyle(color: Colors.black87, fontSize: 16, fontWeight: FontWeight.w800)),
                  const Text('Online', style: TextStyle(color: Color(0xFF4CAF50), fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black87),
          onPressed: () => context.pop(),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.black87),
            onSelected: (value) {
              if (value == 'delete_all') {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete Chat History'),
                    content: const Text('Are you sure you want to delete all messages?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                      TextButton(
                        onPressed: () {
                          ref.read(chatProvider.notifier).deleteHistory(widget.friend.id);
                          Navigator.pop(ctx);
                          context.pop();
                        },
                        child: const Text('Delete', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );
              }
            },
            itemBuilder: (BuildContext context) {
              return [
                const PopupMenuItem<String>(
                  value: 'delete_all',
                  child: Text('Delete Chat History', style: TextStyle(color: Colors.red)),
                ),
              ];
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              itemCount: chatState.currentMessages.length,
              itemBuilder: (context, index) {
                final msg = chatState.currentMessages[index];
                final isMe = msg.senderId == currentUserId;
                
                return Align(
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: isMe && msg.messageType == 'text' ? const LinearGradient(colors: [Color(0xFF6B4EFF), Color(0xFF9C27B0)]) : null,
                      color: isMe && msg.messageType == 'text' ? null : Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(20),
                        topRight: const Radius.circular(20),
                        bottomLeft: Radius.circular(isMe ? 20 : 0),
                        bottomRight: Radius.circular(isMe ? 0 : 20),
                      ),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))
                      ]
                    ),
                    child: GestureDetector(
                      onLongPress: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Delete Message'),
                            content: const Text('Are you sure you want to delete this message?'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                              TextButton(
                                onPressed: () {
                                  ref.read(chatProvider.notifier).deleteSingleMessage(msg.id);
                                  Navigator.pop(ctx);
                                },
                                child: const Text('Delete', style: TextStyle(color: Colors.red)),
                              ),
                            ],
                          ),
                        );
                      },
                      child: Column(
                        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                        children: [
                          _buildMessageContent(msg, isMe),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                () {
                                  try {
                                    return DateTime.parse(msg.createdAt).toLocal().toString().substring(11, 16);
                                  } catch (e) {
                                    return '';
                                  }
                                }(),
                                style: TextStyle(color: isMe ? Colors.white70 : Colors.black54, fontSize: 10),
                              ),
                              if (isMe) ...[
                                const SizedBox(width: 4),
                                Icon(
                                  msg.isRead ? Icons.done_all_rounded : Icons.check_rounded,
                                  size: 14,
                                  color: msg.isRead ? Colors.greenAccent : Colors.white70,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ).animate().fadeIn().slideY(begin: 0.1, end: 0),
                );
              },
            ),
          ),
          _buildBottomInput(),
          if (_showEmojiPicker)
            SizedBox(
              height: 250,
              child: EmojiPicker(
                onEmojiSelected: (category, emoji) {
                  _controller.text = _controller.text + emoji.emoji;
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMessageContent(ChatMessage msg, bool isMe) {
    final textColor = isMe ? Colors.white : Colors.black87;
    
    if (msg.messageType == 'image') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: msg.localFilePath != null
            ? Image.file(File(msg.localFilePath!), height: 200, width: 200, fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, size: 50),
              )
            : Image.network(msg.content, height: 200, width: 200, fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, size: 50),
              ),
      );
    } else if (msg.messageType == 'video') {
      return Container(
        height: 200,
        width: 200,
        decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(12)),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (msg.localFilePath != null)
              const Positioned(bottom: 8, right: 8, child: Icon(Icons.download_done_rounded, color: Colors.green, size: 16)),
            const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 54),
          ],
        ),
      );
    } else if (msg.messageType == 'shared_todo') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_box_rounded, color: isMe ? Colors.white : Colors.green),
          const SizedBox(width: 8),
          Text(msg.content, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, decoration: TextDecoration.lineThrough)),
        ],
      );
    } else if (msg.messageType == 'shared_note') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.sticky_note_2_rounded, color: isMe ? Colors.white : Colors.orange),
          const SizedBox(width: 8),
          Text(msg.content, style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
        ],
      );
    } else {
      return Text(msg.content, style: TextStyle(fontSize: 15, color: textColor));
    }
  }

  Widget _buildBottomInput() {
    return Container(
      padding: const EdgeInsets.only(left: 12, right: 12, bottom: 24, top: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, -5))]
      ),
      child: Row(
        children: [
          Container(
            decoration: const BoxDecoration(color: Color(0xFFF5F7FA), shape: BoxShape.circle),
            child: IconButton(
              icon: const Icon(Icons.add_rounded, color: Color(0xFF6B4EFF)),
              onPressed: _showAttachmentMenu,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F7FA),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                        hintStyle: TextStyle(color: Colors.grey),
                        border: InputBorder.none,
                      ),
                      onSubmitted: (val) => _sendMessage('text', val),
                    ),
                  ),
                  IconButton(
                    icon: Icon(_showEmojiPicker ? Icons.keyboard : Icons.emoji_emotions_outlined, color: Colors.grey),
                    onPressed: () {
                      setState(() {
                        _showEmojiPicker = !_showEmojiPicker;
                        if (_showEmojiPicker) {
                          _focusNode.unfocus();
                        } else {
                          _focusNode.requestFocus();
                        }
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => _sendMessage('text', _controller.text),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFF6B4EFF), Color(0xFF9C27B0)]),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          )
        ],
      ),
    );
  }
}
