import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/room_model.dart';
import '../services/room_hub_service.dart';
import '../services/room_api_service.dart';
import '../services/voice_recording_service.dart';
import 'package:http/http.dart' as http;
import '../../../../core/auth/env.dart';
// ignore: unused_import
import 'package:path_provider/path_provider.dart';

class EnhancedChatPanel extends StatefulWidget {
  final String roomId;
  final String currentUserId;
  final String currentUserName;

  const EnhancedChatPanel({
    Key? key,
    required this.roomId,
    required this.currentUserId,
    required this.currentUserName,
  }) : super(key: key);

  @override
  State<EnhancedChatPanel> createState() => _EnhancedChatPanelState();
}

class _EnhancedChatPanelState extends State<EnhancedChatPanel> {
  final RoomHubService _hubService = RoomHubService();
  final RoomApiService _apiService = RoomApiService();
  final VoiceRecordingService _voiceService = VoiceRecordingService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AudioPlayer _audioPlayer = AudioPlayer();
  
  List<Map<String, dynamic>> _messages = [];
  StreamSubscription? _messageSubscription;
  bool _isRecording = false;
  Duration _recordingDuration = Duration.zero;
  Timer? _recordingTimer;
  Map<String, dynamic>? _replyingTo;

  // Voice playback state
  String? _currentlyPlayingId;
  bool _isPlaying = false;
  Duration _playbackPosition = Duration.zero;
  Duration _playbackDuration = Duration.zero;
  StreamSubscription? _playerStateSubscription;
  StreamSubscription? _positionSubscription;
  StreamSubscription? _durationSubscription;

  // Common emojis
  final List<String> _quickEmojis = ['👍', '❤️', '😂', '😮', '😢', '🔥', '👏', '🎉'];

  @override
  void initState() {
    super.initState();
    _initializeChat();
  }

  Future<void> _initializeChat() async {
    print('💬 CHAT: Initializing real-time chat');
    print('💬 CHAT: SignalR connected: ${_hubService.isConnected}');
    
    // Don't force connection here - let the main room handle it
    // The RoomHubService is a singleton, so connection is shared
    
    // Wait a bit for SignalR connection to be established
    if (!_hubService.isConnected) {
      print('💬 CHAT: Waiting for SignalR connection...');
      await Future.delayed(Duration(milliseconds: 500));
      print('💬 CHAT: After wait, SignalR connected: ${_hubService.isConnected}');
    }
    
    _loadMessages();
    _listenToMessages();
    _setupAudioPlayerListeners();
  }

  void _setupAudioPlayerListeners() {
    _playerStateSubscription = _audioPlayer.onPlayerStateChanged.listen((state) {
      setState(() {
        _isPlaying = state == PlayerState.playing;
        if (state == PlayerState.completed || state == PlayerState.stopped) {
          _currentlyPlayingId = null;
          _playbackPosition = Duration.zero;
        }
      });
    });

    _positionSubscription = _audioPlayer.onPositionChanged.listen((position) {
      setState(() {
        _playbackPosition = position;
      });
    });

    _durationSubscription = _audioPlayer.onDurationChanged.listen((duration) {
      setState(() {
        _playbackDuration = duration;
      });
    });
  }

  @override
  void dispose() {
    _messageSubscription?.cancel();
    _playerStateSubscription?.cancel();
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    _audioPlayer.dispose();
    _voiceService.dispose();
    _recordingTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    try {
      final messages = await _apiService.getRoomMessages(widget.roomId);
      setState(() {
        _messages = messages.map((m) => {
          'messageId': m.id,
          'senderId': m.userId,
          'senderName': m.userName,
          'messageType': m.messageType,
          'content': m.content,
          'voiceUrl': m.voiceUrl,
          'replyToMessageId': m.replyToMessageId,
          'replyToUserName': m.replyToUserName,
          'replyToContent': m.replyToContent,
          'timestamp': m.createdAt.toIso8601String(),
          'isEmoji': m.messageType == 'emoji',
          'isVoiceMessage': m.messageType == 'voice',
        }).toList();
      });
      _scrollToBottom();
    } catch (e) {
      // Debug print removed
    }
  }

  void _listenToMessages() {
    print('💬 CHAT: Setting up message listener');
    print('💬 CHAT: Hub service instance: ${_hubService.hashCode}');
    print('💬 CHAT: SignalR connected: ${_hubService.isConnected}');
    
    _messageSubscription = _hubService.messageReceived.listen((message) {
      print('💬 CHAT: Raw message received: $message');
      
      final messageId = message['MessageId'] ?? message['messageId'] ?? '';
      final senderId = message['UserId'] ?? message['userId'] ?? message['senderId'] ?? '';
      final senderName = message['UserName'] ?? message['userName'] ?? message['senderName'] ?? 'Anonymous';
      
      print('💬 CHAT: Parsed - id=$messageId, from=$senderName (id=$senderId), myId=${widget.currentUserId}');
      
      // Skip if we already have this message (by messageId) - prevents duplicates
      final exists = _messages.any((m) => m['messageId'] == messageId);
      if (exists) {
        print('💬 CHAT: Skipping duplicate message: $messageId');
        return;
      }
      
      // Skip messages from myself (already added to UI when sending)
      if (senderId == widget.currentUserId) {
        print('💬 CHAT: Skipping own message: $messageId');
        return;
      }
      
      // Get content - backend sends it as 'Message' (PascalCase) or 'message' (lowercase)
      final content = message['Message'] ?? message['message'] ?? message['content'] ?? '';
      final voiceUrl = message['VoiceUrl'] ?? message['voiceUrl'];
      final isEmoji = message['IsEmoji'] == true || message['isEmoji'] == true;
      final isVoice = message['IsVoiceMessage'] == true || message['isVoiceMessage'] == true ||
                      (voiceUrl != null && voiceUrl.toString().isNotEmpty);
      
      // Skip if no content and not a voice message
      if (content.toString().isEmpty && !isVoice) {
        print('💬 CHAT: Skipping empty message: $messageId (no content)');
        return;
      }
      
      print('💬 CHAT: ✅ Adding message to UI: "$content" (isEmoji: $isEmoji, isVoice: $isVoice)');
      
      setState(() {
        _messages.add({
          'messageId': messageId,
          'senderId': senderId,
          'senderName': senderName,
          'messageType': isEmoji ? 'emoji' : (isVoice ? 'voice' : 'text'),
          'content': content,
          'voiceUrl': voiceUrl,
          'replyToMessageId': message['ReplyToMessageId'] ?? message['replyToMessageId'],
          'replyToUserName': message['ReplyToUserName'] ?? message['replyToUserName'],
          'replyToContent': message['ReplyToContent'] ?? message['replyToContent'],
          'timestamp': message['Timestamp'] ?? message['timestamp'] ?? DateTime.now().toIso8601String(),
          'isEmoji': isEmoji,
          'isVoiceMessage': isVoice,
        });
      });
      print('💬 CHAT: Message added, total messages: ${_messages.length}');
      _scrollToBottom();
    });
    print('💬 CHAT: Message listener setup complete');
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
    
    print('💬 CHAT: Sending message: "$text" (id: $messageId)');
    print('💬 CHAT: SignalR connected: ${_hubService.isConnected}');
    
    // Add message immediately to UI for sender
    setState(() {
      _messages.add({
        'messageId': messageId,
        'senderId': widget.currentUserId,
        'senderName': widget.currentUserName,
        'messageType': 'text',
        'content': text,
        'replyToMessageId': _replyingTo?['messageId'],
        'replyToUserName': _replyingTo?['senderName'],
        'replyToContent': _replyingTo?['content'],
        'timestamp': DateTime.now().toIso8601String(),
        'isEmoji': false,
        'isVoiceMessage': false,
      });
    });
    print('💬 CHAT: Message added to local UI, total: ${_messages.length}');
    
    // Send via SignalR for real-time delivery
    try {
      // Only send if connected (don't force reconnection here)
      if (_hubService.isConnected) {
        print('💬 CHAT: Sending via SignalR...');
        await _hubService.sendMessage(
          widget.roomId, 
          messageId, 
          text,
          replyToMessageId: _replyingTo?['messageId'],
          replyToUserName: _replyingTo?['senderName'],
          replyToContent: _replyingTo?['content'],
        );
        print('💬 CHAT: ✅ Message sent via SignalR successfully');
      } else {
        print('💬 CHAT: ⚠️ SignalR not connected, message will be sent via API only');
      }
    } catch (e) {
      print('💬 CHAT: ❌ SignalR send failed: $e');
      // Don't retry aggressively - let the main connection handle reconnection
    }
    
    // Persist via API
    try {
      await _apiService.sendMessage(
        widget.roomId,
        RoomMessage(
          id: messageId,
          roomId: widget.roomId,
          userId: widget.currentUserId,
          userName: widget.currentUserName,
          messageType: 'text',
          content: text,
          replyToMessageId: _replyingTo?['messageId'],
          replyToUserName: _replyingTo?['senderName'],
          replyToContent: _replyingTo?['content'],
          createdAt: DateTime.now(),
        ),
      );
    } catch (e) {
      // Debug print removed
    }

    _messageController.clear();
    setState(() => _replyingTo = null);
    _scrollToBottom();
  }

  Future<void> _sendEmoji(String emoji) async {
    final messageId = DateTime.now().millisecondsSinceEpoch.toString();
    
    setState(() {
      _messages.add({
        'messageId': messageId,
        'senderId': widget.currentUserId,
        'senderName': widget.currentUserName,
        'messageType': 'emoji',
        'content': emoji,
        'replyToMessageId': _replyingTo?['messageId'],
        'replyToUserName': _replyingTo?['senderName'],
        'replyToContent': _replyingTo?['content'],
        'timestamp': DateTime.now().toIso8601String(),
        'isEmoji': true,
        'isVoiceMessage': false,
      });
      _replyingTo = null;
    });
    
    await _hubService.sendEmoji(
      widget.roomId, 
      messageId, 
      emoji,
      replyToMessageId: _replyingTo?['messageId'],
      replyToUserName: _replyingTo?['senderName'],
      replyToContent: _replyingTo?['content'],
    );
    
    try {
      await _apiService.sendMessage(
        widget.roomId,
        RoomMessage(
          id: messageId,
          roomId: widget.roomId,
          userId: widget.currentUserId,
          userName: widget.currentUserName,
          messageType: 'emoji',
          content: emoji,
          replyToMessageId: _replyingTo?['messageId'],
          replyToUserName: _replyingTo?['senderName'],
          replyToContent: _replyingTo?['content'],
          createdAt: DateTime.now(),
        ),
      );
    } catch (e) {
      // Debug print removed
    }

    _scrollToBottom();
  }

  Future<void> _startRecording() async {
    final path = await _voiceService.startRecording();
    if (path != null) {
      setState(() {
        _isRecording = true;
        _recordingDuration = Duration.zero;
      });
      
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() {
          _recordingDuration = Duration(seconds: timer.tick);
        });
      });
    }
  }

  Future<void> _stopRecording() async {
    _recordingTimer?.cancel();
    final path = await _voiceService.stopRecording();
    setState(() => _isRecording = false);
    
    if (path != null) {
      await _sendVoiceMessage(path);
    }
  }

  Future<void> _cancelRecording() async {
    _recordingTimer?.cancel();
    await _voiceService.cancelRecording();
    setState(() {
      _isRecording = false;
      _recordingDuration = Duration.zero;
    });
  }

  Future<void> _sendVoiceMessage(String filePath) async {
    try {
      // Upload voice file
      final file = File(filePath);
      final messageId = DateTime.now().millisecondsSinceEpoch.toString();
      
      // In real implementation, upload to server and get URL
      // For now, we'll simulate with local path
      final voiceUrl = await _uploadVoiceFile(file);
      
      if (voiceUrl != null) {
        setState(() {
          _messages.add({
            'messageId': messageId,
            'senderId': widget.currentUserId,
            'senderName': widget.currentUserName,
            'messageType': 'voice',
            'voiceUrl': voiceUrl,
            'content': '',
            'replyToMessageId': _replyingTo?['messageId'],
            'replyToUserName': _replyingTo?['senderName'],
            'replyToContent': _replyingTo?['content'],
            'timestamp': DateTime.now().toIso8601String(),
            'isEmoji': false,
            'isVoiceMessage': true,
          });
          _replyingTo = null;
        });
        
        await _hubService.sendVoiceMessage(
          widget.roomId, 
          messageId, 
          voiceUrl,
          replyToMessageId: _replyingTo?['messageId'],
          replyToUserName: _replyingTo?['senderName'],
          replyToContent: _replyingTo?['content'],
        );
        
        await _apiService.sendMessage(
          widget.roomId,
          RoomMessage(
            id: messageId,
            roomId: widget.roomId,
            userId: widget.currentUserId,
            userName: widget.currentUserName,
            messageType: 'voice',
            content: '',
            voiceUrl: voiceUrl,
            replyToMessageId: _replyingTo?['messageId'],
            replyToUserName: _replyingTo?['senderName'],
            replyToContent: _replyingTo?['content'],
            createdAt: DateTime.now(),
          ),
        );
        
        _scrollToBottom();
      }
    } catch (e) {
      // Debug print removed
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to send voice message')),
      );
    }
  }

  Future<String?> _uploadVoiceFile(File file) async {
    try {
      final token = await const FlutterSecureStorage().read(key: 'access_token');
      final baseUrl = Env.baseUrl; // Use auto-detected IP
      
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/api/file/voice'),
      );
      
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(await http.MultipartFile.fromPath('file', file.path));
      
      final response = await request.send();
      
      if (response.statusCode == 200) {
        final responseBody = await response.stream.bytesToString();
        final json = jsonDecode(responseBody);
        final voiceUrl = json['url'] as String;
        // Return full URL for playback
        return '$baseUrl$voiceUrl';
      } else {
        // Debug print removed
        return null;
      }
    } catch (e) {
      // Debug print removed
      return null;
    }
  }

  Future<void> _playVoiceMessage(String voiceUrl) async {
    try {
      // Debug print removed
      
      // If it's a relative URL, make it absolute
      String fullUrl = voiceUrl;
      if (!voiceUrl.startsWith('http')) {
        fullUrl = '${Env.baseUrl}$voiceUrl';
      }
      
      await _audioPlayer.play(UrlSource(fullUrl));
    } catch (e) {
      // Debug print removed
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot play voice message: $e')),
      );
    }
  }

  Widget _buildMessageBubble(Map<String, dynamic> message, bool isMe) {
    final isVoice = message['isVoiceMessage'] == true;
    final isEmoji = message['isEmoji'] == true;
    final hasReply = message['replyToMessageId'] != null && 
                     message['replyToMessageId'].toString().isNotEmpty;
    final senderName = message['senderName'] ?? 'Anonymous';
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          // Username - show for all messages (including own)
          Padding(
            padding: EdgeInsets.only(
              left: isMe ? 0 : 4, 
              right: isMe ? 4 : 0,
              bottom: 4,
            ),
            child: Text(
              isMe ? 'You' : senderName,
              style: TextStyle(
                fontSize: 12,
                color: isMe ? AppTheme.successColor : AppTheme.primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          
          // Message bubble
          Row(
            mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: GestureDetector(
                  onLongPress: () => _showReplyOption(message),
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: isEmoji ? 12 : 14,
                      vertical: isEmoji ? 8 : 10,
                    ),
                    decoration: BoxDecoration(
                      color: isMe 
                          ? AppTheme.primaryColor 
                          : Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(18),
                        topRight: const Radius.circular(18),
                        bottomLeft: Radius.circular(isMe ? 18 : 4),
                        bottomRight: Radius.circular(isMe ? 4 : 18),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Reply preview
                        if (hasReply)
                          Container(
                            padding: const EdgeInsets.all(8),
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: isMe 
                                  ? AppTheme.primaryColor.withValues(alpha: 0.4) 
                                  : AppTheme.lightBorderColor,
                              borderRadius: BorderRadius.circular(8),
                              border: Border(
                                left: BorderSide(
                                  color: isMe ? AppTheme.textSecondary : AppTheme.primaryColor,
                                  width: 3,
                                ),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  message['replyToUserName'] ?? 'Anonymous',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isMe ? Colors.white : AppTheme.primaryColor,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  message['replyToContent'] ?? '',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isMe ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        
                        // Message content
                        isVoice
                            ? _buildVoiceMessageContent(message, isMe)
                            : isEmoji
                                ? Text(
                                    message['content'] ?? '',
                                    style: const TextStyle(fontSize: 36),
                                  )
                                : Text(
                                    message['content'] ?? '',
                                    style: TextStyle(
                                      color: isMe ? Colors.white : AppTheme.lightTextPrimary,
                                      fontSize: 15,
                                      height: 1.3,
                                    ),
                                  ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          
          // Timestamp
          Padding(
            padding: EdgeInsets.only(
              left: isMe ? 0 : 4,
              right: isMe ? 4 : 0,
              top: 4,
            ),
            child: Text(
              _formatTimestamp(message['timestamp']),
              style: TextStyle(
                fontSize: 10,
                color: AppTheme.lightTextSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showReplyOption(Map<String, dynamic> message) {
    setState(() {
      _replyingTo = message;
    });
  }

  Widget _buildVoiceMessageContent(Map<String, dynamic> message, bool isMe) {
    final messageId = message['messageId'] ?? '';
    final isCurrentlyPlaying = _currentlyPlayingId == messageId && _isPlaying;
    final isThisMessage = _currentlyPlayingId == messageId;
    
    // Calculate progress
    double progress = 0.0;
    if (isThisMessage && _playbackDuration.inMilliseconds > 0) {
      progress = _playbackPosition.inMilliseconds / _playbackDuration.inMilliseconds;
    }
    
    // Format duration
    String formatDuration(Duration d) {
      final minutes = d.inMinutes;
      final seconds = d.inSeconds % 60;
      return '$minutes:${seconds.toString().padLeft(2, '0')}';
    }
    
    final displayDuration = isThisMessage 
        ? formatDuration(_playbackPosition)
        : '0:00';
    final totalDuration = isThisMessage && _playbackDuration.inSeconds > 0
        ? formatDuration(_playbackDuration)
        : '0:--';

    return Container(
      width: 200,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Play/Pause button
          GestureDetector(
            onTap: () => _togglePlayPause(messageId, message['voiceUrl'] ?? ''),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isMe ? Colors.white.withValues(alpha: 0.25) : AppTheme.primaryColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isCurrentlyPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Waveform and progress
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Waveform with progress
                SizedBox(
                  height: 24,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      // Background waveform
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(20, (index) {
                          final heights = [8, 12, 16, 10, 18, 14, 8, 16, 12, 10, 14, 18, 8, 12, 16, 10, 14, 8, 12, 10];
                          return Container(
                            width: 3,
                            height: heights[index].toDouble(),
                            decoration: BoxDecoration(
                              color: (isMe ? Colors.white : AppTheme.primaryLight)!.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          );
                        }),
                      ),
                      // Progress overlay
                      ClipRect(
                        clipper: _WaveformClipper(progress),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: List.generate(20, (index) {
                            final heights = [8, 12, 16, 10, 18, 14, 8, 16, 12, 10, 14, 18, 8, 12, 16, 10, 14, 8, 12, 10];
                            return Container(
                            width: 3,
                            height: heights[index].toDouble(),
                            decoration: BoxDecoration(
                                color: isMe ? Colors.white : AppTheme.primaryColor,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                // Duration
                Text(
                  isThisMessage ? '$displayDuration / $totalDuration' : totalDuration,
                  style: TextStyle(
                    color: isMe ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _togglePlayPause(String messageId, String voiceUrl) async {
    if (_currentlyPlayingId == messageId && _isPlaying) {
      // Pause current
      await _audioPlayer.pause();
    } else if (_currentlyPlayingId == messageId && !_isPlaying) {
      // Resume current
      await _audioPlayer.resume();
    } else {
      // Play new voice message
      setState(() {
        _currentlyPlayingId = messageId;
        _playbackPosition = Duration.zero;
      });
      await _playVoiceMessage(voiceUrl);
    }
  }

  String _formatTimestamp(String? timestamp) {
    if (timestamp == null) return '';
    try {
      final dateTime = DateTime.parse(timestamp);
      final now = DateTime.now();
      final difference = now.difference(dateTime);
      
      if (difference.inMinutes < 1) return 'Just now';
      if (difference.inHours < 1) return '${difference.inMinutes}m ago';
      if (difference.inDays < 1) return '${difference.inHours}h ago';
      return '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.lightBorderLight,
            border: Border(bottom: BorderSide(color: AppTheme.lightBorderColor)),
          ),
          child: Row(
            children: [
              const Icon(Icons.chat_bubble_outline, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Chat',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.infoLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_messages.length} messages',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Messages List
        Expanded(
          child: _messages.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.chat_outlined, size: 48, color: AppTheme.textSecondary),
                      const SizedBox(height: 8),
                      Text(
                        'No messages yet',
                        style: TextStyle(
                          color: AppTheme.lightTextSecondary,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'Start chatting with room members!',
                        style: TextStyle(
                          color: AppTheme.textTertiary,
                          fontSize: 14,
                        ),
                      ),
                    ],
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

        // Quick Emojis Bar
        Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: AppTheme.lightBorderLight,
            border: Border(top: BorderSide(color: AppTheme.lightBorderColor)),
          ),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _quickEmojis.length,
            itemBuilder: (context, index) {
              return InkWell(
                onTap: () => _sendEmoji(_quickEmojis[index]),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  child: Text(
                    _quickEmojis[index],
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              );
            },
          ),
        ),

        // Recording Indicator
        if (_isRecording)
          Container(
            padding: const EdgeInsets.all(12),
            color: AppTheme.errorLight,
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                    color: AppTheme.errorColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Recording... ${_recordingDuration.inSeconds}s',
                  style: const TextStyle(
                    color: AppTheme.errorColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: AppTheme.errorColor),
                  onPressed: _cancelRecording,
                ),
                IconButton(
                  icon: const Icon(Icons.check, color: AppTheme.successColor),
                  onPressed: _stopRecording,
                ),
              ],
            ),
          ),

        // Reply Preview
        if (_replyingTo != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.infoLight,
              border: Border(
                top: BorderSide(color: AppTheme.infoLight),
                left: BorderSide(color: AppTheme.primaryColor, width: 4),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Replying to ${_replyingTo!['senderName'] ?? 'Unknown'}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _replyingTo!['content'] ?? 'Voice message',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.lightTextPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  color: AppTheme.lightTextSecondary,
                  onPressed: () => setState(() => _replyingTo = null),
                ),
              ],
            ),
          ),

        // Message Input
        Container(
          padding: EdgeInsets.only(
            left: 12,
            right: 12,
            top: 12,
            bottom: 12 + MediaQuery.of(context).viewPadding.bottom,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Voice message button
              IconButton(
                icon: Icon(
                  _isRecording ? Icons.mic : Icons.mic_none,
                  color: _isRecording ? AppTheme.errorColor : AppTheme.primaryColor,
                ),
                onPressed: _isRecording ? null : _startRecording,
              ),
              
              // Text input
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
                      vertical: 10,
                    ),
                  ),
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
              
              const SizedBox(width: 8),
              
              // Send button
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.send, color: Colors.white),
                  onPressed: _sendMessage,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Custom clipper for waveform progress
class _WaveformClipper extends CustomClipper<Rect> {
  final double progress;

  _WaveformClipper(this.progress);

  @override
  Rect getClip(Size size) {
    return Rect.fromLTWH(0, 0, size.width * progress, size.height);
  }

  @override
  bool shouldReclip(_WaveformClipper oldClipper) {
    return oldClipper.progress != progress;
  }
}
