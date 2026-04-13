import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/room_model.dart';
import '../services/room_hub_service.dart';
import '../services/room_api_service.dart';

class ChatPanel extends StatefulWidget {
  final String roomId;
  final String currentUserId;

  const ChatPanel({
    Key? key,
    required this.roomId,
    required this.currentUserId,
  }) : super(key: key);

  @override
  State<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<ChatPanel> {
  final RoomHubService _hubService = RoomHubService();
  final RoomApiService _apiService = RoomApiService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  List<Map<String, dynamic>> _messages = [];
  StreamSubscription? _messageSubscription;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _listenToMessages();
  }

  Future<void> _loadMessages() async {
    final messages = await _apiService.getRoomMessages(widget.roomId);
    setState(() {
      _messages = messages.map((m) => {
        'messageId': m.id,
        'senderId': m.userId,
        'senderName': m.userName,
        'messageType': m.messageType,
        'content': m.content,
        'voiceUrl': m.voiceUrl,
        'timestamp': m.createdAt.toIso8601String(),
      }).toList();
    });
    _scrollToBottom();
  }

  void _listenToMessages() {
    _messageSubscription = _hubService.messageReceived.listen((message) {
      setState(() {
        _messages.add(message);
      });
      _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final messageId = DateTime.now().millisecondsSinceEpoch.toString();
    
    // Send via SignalR
    await _hubService.sendMessage(widget.roomId, messageId, text);
    
    // Persist via API
    await _apiService.sendMessage(
      widget.roomId,
      RoomMessage(
        id: messageId,
        roomId: widget.roomId,
        userId: widget.currentUserId,
        userName: '', // Will be filled by backend
        messageType: 'text',
        content: text,
        createdAt: DateTime.now(),
      ),
    );

    _messageController.clear();
  }

  Future<void> _sendEmoji(String emoji) async {
    final messageId = DateTime.now().millisecondsSinceEpoch.toString();
    
    await _hubService.sendEmoji(widget.roomId, messageId, emoji);
    
    await _apiService.sendMessage(
      widget.roomId,
      RoomMessage(
        id: messageId,
        roomId: widget.roomId,
        userId: widget.currentUserId,
        userName: '',
        messageType: 'emoji',
        content: emoji,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Messages List
        Expanded(
          child: _messages.isEmpty
              ? Center(
                  child: Text(
                    'No messages yet. Start chatting!',
                    style: TextStyle(color: AppTheme.lightTextSecondary),
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(12),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final message = _messages[index];
                    final isMe = message['senderId'] == widget.currentUserId;
                    return _buildMessageBubble(message, isMe);
                  },
                ),
        ),

        // Message Input
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Emoji Button
              IconButton(
                icon: const Icon(Icons.emoji_emotions_outlined),
                onPressed: () => _showEmojiPicker(),
              ),

              // Text Input
              Expanded(
                child: TextField(
                  controller: _messageController,
                  decoration: InputDecoration(
                    hintText: 'Type a message...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: AppTheme.lightBorderLight,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),

              const SizedBox(width: 8),

              // Send Button
              CircleAvatar(
                backgroundColor: AppTheme.primaryColor,
                child: IconButton(
                  icon: const Icon(Icons.send, color: Colors.white, size: 20),
                  onPressed: _sendMessage,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> message, bool isMe) {
    final messageType = message['messageType'] ?? 'text';
    final content = message['content'] ?? '';
    final senderName = message['senderName'] ?? 'Unknown';

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.7,
        ),
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isMe)
              Padding(
                padding: const EdgeInsets.only(left: 12, bottom: 4),
                child: Text(
                  senderName,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.lightTextSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isMe ? AppTheme.primaryColor : AppTheme.lightBorderColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isMe ? 16 : 4),
                  bottomRight: Radius.circular(isMe ? 4 : 16),
                ),
              ),
              child: messageType == 'emoji'
                  ? Text(
                      content,
                      style: const TextStyle(fontSize: 32),
                    )
                  : Text(
                      content,
                      style: TextStyle(
                        color: isMe ? Colors.white : AppTheme.lightTextPrimary,
                        fontSize: 14,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEmojiPicker() {
    final emojis = ['😀', '😂', '❤️', '👍', '🎉', '🔥', '👏', '🙌'];
    
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: GridView.builder(
          shrinkWrap: true,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
          ),
          itemCount: emojis.length,
          itemBuilder: (context, index) {
            return InkWell(
              onTap: () {
                _sendEmoji(emojis[index]);
                Navigator.pop(context);
              },
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.lightBorderLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    emojis[index],
                    style: const TextStyle(fontSize: 32),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _messageSubscription?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
