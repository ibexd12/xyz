import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'package:provider/provider.dart' as provider_package;
import '../../../../core/theme/theme_provider.dart';

class RoomScreen extends StatefulWidget {
  final Map<String, dynamic> roomData;
  
  const RoomScreen({super.key, required this.roomData});

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();
  bool _isSendingVoiceNote = false;
  bool _showUsersList = false;

  // Sample data for demonstration
  final List<Map<String, dynamic>> sampleUsers = [
    {
      'id': 1,
      'name': 'MovieBuff2023',
      'isHost': true,
      'isMuted': false,
      'avatar': 'MB',
    },
    {
      'id': 2,
      'name': 'StudyMaster',
      'isHost': false,
      'isMuted': true,
      'avatar': 'SM',
    },
    {
      'id': 3,
      'name': 'TechGuru',
      'isHost': false,
      'isMuted': false,
      'avatar': 'TG',
    },
    {
      'id': 4,
      'name': 'MusicLover',
      'isHost': false,
      'isMuted': false,
      'avatar': 'ML',
    },
    {
      'id': 5,
      'name': 'GameChampion',
      'isHost': false,
      'isMuted': false,
      'avatar': 'GC',
    },
    {
      'id': 6,
      'name': 'You',
      'isHost': false,
      'isMuted': false,
      'avatar': 'YU',
    },
  ];

  final List<Map<String, dynamic>> sampleMessages = [
    {
      'id': 1,
      'sender': 'MovieBuff2023',
      'content': 'Welcome everyone! We\'re watching Inception today.',
      'timestamp': '10:30 AM',
      'isVoiceNote': false,
    },
    {
      'id': 2,
      'sender': 'StudyMaster',
      'content': 'Excited to see this classic again!',
      'timestamp': '10:32 AM',
      'isVoiceNote': false,
    },
    {
      'id': 3,
      'sender': 'TechGuru',
      'content': 'audio_message_1.mp3',
      'timestamp': '10:35 AM',
      'isVoiceNote': true,
    },
    {
      'id': 4,
      'sender': 'You',
      'content': 'Great choice for our movie night!',
      'timestamp': '10:36 AM',
      'isVoiceNote': false,
    },
  ];

  @override
  void initState() {
    super.initState();
    // Simulate receiving messages
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom();
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _chatScrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_chatScrollController.hasClients) {
      _chatScrollController.animateTo(
        _chatScrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    // In a real app, this would send the message to the backend
    setState(() {
      sampleMessages.add({
        'id': sampleMessages.length + 1,
        'sender': 'You',
        'content': _messageController.text,
        'timestamp': 'Just now',
        'isVoiceNote': false,
      });
      _messageController.clear();
      _scrollToBottom();
    });
  }

  void _sendVoiceNote() {
    setState(() {
      _isSendingVoiceNote = true;
    });

    // Simulate recording and sending voice note
    Future.delayed(const Duration(seconds: 2), () {
      setState(() {
        sampleMessages.add({
          'id': sampleMessages.length + 1,
          'sender': 'You',
          'content': 'voice_message_${sampleMessages.length + 1}.mp3',
          'timestamp': 'Just now',
          'isVoiceNote': true,
        });
        _isSendingVoiceNote = false;
        _scrollToBottom();
      });
    });
  }

  void _toggleUsersList() {
    setState(() {
      _showUsersList = !_showUsersList;
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = provider_package.Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          await _showLeaveRoomConfirmation(context, isDarkMode);
        }
      },
      child: Scaffold(
        backgroundColor: isDarkMode ? AppTheme.backgroundColor : AppTheme.lightBackgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              // Room Header
              _buildRoomHeader(isDarkMode),
              
              // Video Player Section
              _buildVideoPlayer(isDarkMode),
              
              // Users List Toggle Button
              _buildUsersToggle(isDarkMode),
              
              // Users List (conditionally shown)
              if (_showUsersList) _buildUsersList(isDarkMode),
              
              // Chat Section
              _buildChatSection(isDarkMode),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _showLeaveRoomConfirmation(BuildContext context, bool isDarkMode) async {
    return await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
          title: Text(
            'Leave Room',
            style: TextStyle(
              color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            ),
          ),
          content: Text(
            'Are you sure you want to leave this room?',
            style: TextStyle(
              color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextPrimary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Leave'),
            ),
          ],
        );
      },
    ) ?? false;
  }

  Widget _buildRoomHeader(bool isDarkMode) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
        border: Border(
          bottom: BorderSide(
            color: isDarkMode ? AppTheme.borderColor : AppTheme.lightBorderColor,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              Icons.arrow_back,
              color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            ),
            onPressed: () {
              _showLeaveRoomConfirmation(context, isDarkMode).then((shouldLeave) {
                if (shouldLeave) {
                  Navigator.pop(context);
                }
              });
            },
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  widget.roomData['name'],
                  style: TextStyle(
                    color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${widget.roomData['members']} members',
                  style: TextStyle(
                    color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'LIVE',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoPlayer(bool isDarkMode) {
    return Container(
      height: 220,
      width: double.infinity,
      color: isDarkMode ? AppTheme.surfaceColor : Colors.grey.shade900,
      child: Stack(
        children: [
          // Video placeholder with gradient overlay
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  isDarkMode ? AppTheme.borderColor : Colors.grey.shade800,
                  isDarkMode ? AppTheme.surfaceColor : Colors.grey.shade900,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: Center(
              child: Icon(
                Icons.play_circle_fill,
                color: isDarkMode ? AppTheme.primaryColor : AppTheme.primaryLight,
                size: 60,
              ),
            ),
          ),
          // Video info overlay
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.8),
                    Colors.black.withValues(alpha: 0.4),
                    Colors.transparent,
                  ],
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.roomData['currentMedia'],
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Hosted by ${widget.roomData['host']}',
                    style: TextStyle(
                      color: AppTheme.textTertiary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Play/Pause button overlay
          Center(
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(25),
              ),
              child: const Icon(
                Icons.play_arrow,
                color: Colors.white,
                size: 30,
              ),
            ),
          ),
          // Room controls overlay
          Positioned(
            top: 16,
            right: 16,
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.fullscreen, color: Colors.white, size: 18),
                    onPressed: () {
                      // Handle fullscreen
                      _toggleFullscreen();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.volume_up, color: Colors.white, size: 18),
                    onPressed: () {
                      // Handle volume control
                      _showVolumeControl(context, isDarkMode);
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _toggleFullscreen() {
    // Show a snackbar indicating fullscreen mode
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Fullscreen mode would be activated in a real implementation'),
        backgroundColor: AppTheme.primaryColor,
        duration: Duration(seconds: 2),
      ),
    );
    
    // In a real app, you would implement actual fullscreen functionality here
    // This might involve using a package like video_player or chewie
  }

  void _showVolumeControl(BuildContext context, bool isDarkMode) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
          title: Text(
            'Volume Control',
            style: TextStyle(
              color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.volume_up, size: 40, color: AppTheme.primaryColor),
              const SizedBox(height: 16),
              Text(
                'Volume control would be implemented in a real app with a video player',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextPrimary,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Close',
                style: TextStyle(
                  color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildUsersToggle(bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ElevatedButton.icon(
            onPressed: _toggleUsersList,
            style: ElevatedButton.styleFrom(
              backgroundColor: isDarkMode ? AppTheme.borderColor : AppTheme.lightBorderLight,
              foregroundColor: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            icon: Icon(_showUsersList ? Icons.visibility_off : Icons.visibility),
            label: Text(_showUsersList ? 'Hide Users' : 'Show Users'),
          ),
        ],
      ),
    );
  }

  Widget _buildUsersList(bool isDarkMode) {
    return Container(
      height: 120,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: sampleUsers.length,
        itemBuilder: (context, index) {
          final user = sampleUsers[index];
          return Container(
            width: 80,
            margin: const EdgeInsets.only(right: 12),
            child: Column(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 25,
                      backgroundColor: isDarkMode ? AppTheme.borderColor : AppTheme.lightBorderColor,
                      child: Text(
                        user['avatar'],
                        style: TextStyle(
                          color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (user['isHost'])
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: AppTheme.primaryColor,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.star,
                            color: Colors.white,
                            size: 12,
                          ),
                        ),
                      ),
                    if (user['isMuted'])
                      Positioned(
                        left: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: AppTheme.errorColor,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.mic_off,
                            color: Colors.white,
                            size: 12,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  user['name'],
                  style: TextStyle(
                    color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                    fontSize: 12,
                    fontWeight: user['isHost'] ? FontWeight.bold : FontWeight.normal,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (user['isHost'])
                  Text(
                    'Host',
                    style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildChatSection(bool isDarkMode) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          color: isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceVariant,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            // Chat header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: isDarkMode ? AppTheme.borderColor : AppTheme.lightBorderColor,
                    width: 1,
                  ),
                ),
              ),
              child: const Text(
                'Room Chat',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            
            // Messages list
            Expanded(
              child: ListView.builder(
                controller: _chatScrollController,
                padding: const EdgeInsets.all(16),
                itemCount: sampleMessages.length,
                itemBuilder: (context, index) {
                  final message = sampleMessages[index];
                  final isOwnMessage = message['sender'] == 'You';
                  
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: isOwnMessage 
                          ? CrossAxisAlignment.end 
                          : CrossAxisAlignment.start,
                      children: [
                        if (!isOwnMessage)
                          Text(
                            message['sender'],
                            style: TextStyle(
                              color: AppTheme.primaryColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isOwnMessage
                                ? AppTheme.primaryColor
                                : isDarkMode 
                                    ? AppTheme.borderColor 
                                    : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isDarkMode 
                                  ? AppTheme.borderColor 
                                  : AppTheme.lightBorderColor,
                            ),
                          ),
                          child: message['isVoiceNote']
                              ? _buildVoiceNoteMessage(message, isOwnMessage, isDarkMode)
                              : Text(
                                  message['content'],
                                  style: TextStyle(
                                    color: isOwnMessage 
                                        ? Colors.white 
                                        : isDarkMode 
                                            ? Colors.white 
                                            : Colors.black,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          message['timestamp'],
                          style: TextStyle(
                            color: isDarkMode 
                                ? AppTheme.textSecondary 
                                : AppTheme.lightTextSecondary,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            
            // Message input
            _buildMessageInput(isDarkMode),
          ],
        ),
      ),
    );
  }

  Widget _buildVoiceNoteMessage(Map<String, dynamic> message, bool isOwnMessage, bool isDarkMode) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.play_arrow,
          color: isOwnMessage ? Colors.white : (isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary),
          size: 20,
        ),
        const SizedBox(width: 8),
        Text(
          'Voice note (${message['content'].split('.').first.split('_').last} sec)',
          style: TextStyle(
            color: isOwnMessage ? Colors.white : (isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary),
          ),
        ),
      ],
    );
  }

  Widget _buildMessageInput(bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
        border: Border(
          top: BorderSide(
            color: isDarkMode ? AppTheme.borderColor : AppTheme.lightBorderColor,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Voice note button
          IconButton(
            icon: Icon(
              _isSendingVoiceNote ? Icons.stop : Icons.mic,
              color: _isSendingVoiceNote ? AppTheme.errorColor : (isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary),
            ),
            onPressed: _isSendingVoiceNote ? _sendVoiceNote : () {
              // Start recording
              setState(() {
                _isSendingVoiceNote = true;
              });
              // In a real app, you would start recording audio here
            },
          ),
          
          // Text input
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: isDarkMode ? AppTheme.borderColor : AppTheme.lightBorderLight,
                borderRadius: BorderRadius.circular(20),
              ),
              child: TextField(
                controller: _messageController,
                style: TextStyle(
                  color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'Type a message...',
                  hintStyle: TextStyle(
                    color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                  ),
                  border: InputBorder.none,
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          
          // Send button
          IconButton(
            icon: Icon(
              Icons.send,
              color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            ),
            onPressed: _sendMessage,
          ),
        ],
      ),
    );
  }
}