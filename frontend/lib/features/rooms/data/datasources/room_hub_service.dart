import 'dart:async';
import 'package:signalr_netcore/signalr_client.dart';
// ignore: unused_import
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
// ignore: unused_import
import '../models/room_model.dart';
import 'api_service.dart';

class RoomHubService {
  static final RoomHubService _instance = RoomHubService._internal();
  factory RoomHubService() => _instance;
  RoomHubService._internal();

  HubConnection? _hubConnection;
  bool _isConnected = false;
  final _secureStorage = const FlutterSecureStorage();

  // Event streams
  final StreamController<Map<String, dynamic>> _userJoinedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _userLeftController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<int> _memberCountController =
      StreamController<int>.broadcast();
  final StreamController<Map<String, dynamic>> _videoStateController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _messageController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _removedFromRoomController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _memberRemovedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<String> _hostDisconnectedController =
      StreamController<String>.broadcast();
  final StreamController<Map<String, dynamic>> _webrtcOfferController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _webrtcAnswerController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _iceCandidateController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<String> _videoStateRequestedController =
      StreamController<String>.broadcast();
  final StreamController<Map<String, dynamic>> _roomClosedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _subtitleChangedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _audioTrackChangedController =
      StreamController<Map<String, dynamic>>.broadcast();

  // Getters for streams
  Stream<Map<String, dynamic>> get userJoined => _userJoinedController.stream;
  Stream<Map<String, dynamic>> get userLeft => _userLeftController.stream;
  Stream<int> get memberCount => _memberCountController.stream;
  Stream<Map<String, dynamic>> get videoStateChanged =>
      _videoStateController.stream;
  Stream<Map<String, dynamic>> get messageReceived => _messageController.stream;
  Stream<Map<String, dynamic>> get removedFromRoom =>
      _removedFromRoomController.stream;
  Stream<Map<String, dynamic>> get memberRemoved =>
      _memberRemovedController.stream;
  Stream<String> get hostDisconnected => _hostDisconnectedController.stream;
  Stream<Map<String, dynamic>> get webrtcOffer => _webrtcOfferController.stream;
  Stream<Map<String, dynamic>> get webrtcAnswer =>
      _webrtcAnswerController.stream;
  Stream<Map<String, dynamic>> get iceCandidate =>
      _iceCandidateController.stream;
  Stream<String> get videoStateRequested => _videoStateRequestedController.stream;
  Stream<Map<String, dynamic>> get roomClosed => _roomClosedController.stream;
  Stream<Map<String, dynamic>> get subtitleChanged => _subtitleChangedController.stream;
  Stream<Map<String, dynamic>> get audioTrackChanged => _audioTrackChangedController.stream;

  bool get isConnected => _isConnected;
  
  String? _currentRoomId;
  String? _currentUserId;
  // ignore: unused_field
  String? _currentUserName;
  // ignore: unused_field
  bool _currentIsHost = false;

  // Health check timer removed

  // Connection health check removed - causing instability

  /// Forcibly reset room state. Call this before joining a new room to ensure clean state.
  void resetRoomState() {
    print('🧹 RoomHubService: Resetting room state');
    print('   Previous state: room=$_currentRoomId, user=$_currentUserId');
    _currentRoomId = null;
    _currentUserId = null;
    _currentUserName = null;
    _currentIsHost = false;
    print('   ✅ State cleared');
  }

  Future<void> connect() async {
    // If already connected, don't reconnect
    if (_isConnected && _hubConnection != null && 
        _hubConnection!.state == HubConnectionState.Connected) {
      print('🔗 SignalR: Already connected, skipping');
      return;
    }

    // Clean up old connection if exists
    if (_hubConnection != null) {
      try {
        await _hubConnection!.stop();
      } catch (e) {
        print('⚠️ SignalR: Cleanup error: $e');
      }
      _hubConnection = null;
      _isConnected = false;
    }

    final token = await _secureStorage.read(key: 'access_token');

    _hubConnection = HubConnectionBuilder()
        .withUrl(
          '${ApiService.baseUrl}/hubs/room',
          options: HttpConnectionOptions(
            accessTokenFactory: () async => token ?? '',
          ),
        )
        .build();
    
    // Use default timeouts to prevent connection issues
    _hubConnection!.serverTimeoutInMilliseconds = 30000; // 30 seconds
    _hubConnection!.keepAliveIntervalInMilliseconds = 15000; // 15 seconds

    // Register event listeners
    print('🔗 SignalR: Registering event handlers...');
    _hubConnection!.on('UserJoined', _handleUserJoined);
    _hubConnection!.on('UserLeft', _handleUserLeft);
    _hubConnection!.on('MemberCountUpdated', _handleMemberCountUpdated);
    _hubConnection!.on('VideoStateChanged', _handleVideoStateChanged);
    _hubConnection!.on('ReceiveMessage', _handleReceiveMessage);
    print('🔗 SignalR: ReceiveMessage handler registered');
    _hubConnection!.on('RemovedFromRoom', _handleRemovedFromRoom);
    _hubConnection!.on('MemberRemoved', _handleMemberRemoved);
    _hubConnection!.on('HostDisconnected', _handleHostDisconnected);
    _hubConnection!.on('RoomClosed', _handleRoomClosed);
    _hubConnection!.on('SubtitleChanged', _handleSubtitleChanged);
    _hubConnection!.on('AudioTrackChanged', _handleAudioTrackChanged);
    _hubConnection!.on('ReceiveWebRTCOffer', _handleWebRTCOffer);
    _hubConnection!.on('ReceiveWebRTCAnswer', _handleWebRTCAnswer);
    print('🔗 SignalR: ReceiveWebRTCAnswer handler registered');
    _hubConnection!.on('ReceiveICECandidate', _handleICECandidate);
    _hubConnection!.on('VideoStateRequested', _handleVideoStateRequested);
    // NEW: Synchronized playback events
    _hubConnection!.on('HostPlaybackState', _handleHostPlaybackState);
    _hubConnection!.on('SeekApproved', _handleSeekApproved);
    _hubConnection!.on('SeekDenied', _handleSeekDenied);
    _hubConnection!.on('MemberSeekRequest', _handleMemberSeekRequest);
    print('🔗 SignalR: All event handlers registered');

    // Handle connection events - MINIMAL HANDLING TO PREVENT LOOPS
    _hubConnection!.onclose(({Exception? error}) {
      _isConnected = false;
      print('🔌 SignalR connection closed: ${error?.toString() ?? 'No error'}');
      // DO NOT AUTO-RECONNECT - Let user manually rejoin if needed
      // Auto-reconnection was causing connection instability
    });

    // Remove reconnection handlers - causing connection loops

    try {
      print('🔗 SignalR: Starting connection...');
      // Add longer timeout for mobile connections
      final startFuture = _hubConnection!.start();
      if (startFuture != null) {
        await startFuture.timeout(
          Duration(seconds: 30),
          onTimeout: () {
            throw TimeoutException('SignalR connection timeout after 30 seconds');
          },
        );
      }
      _isConnected = true;
      print('✅ SignalR connected successfully with connection ID: ${_hubConnection!.connectionId}');
    } catch (e) {
      print('❌ SignalR connection failed: $e');
      _isConnected = false;
      rethrow;
    }
  }

  Future<void> disconnect() async {
    _currentRoomId = null;
    if (_hubConnection != null) {
      await _hubConnection!.stop();
      _isConnected = false;
    }
  }

  // Event handlers
  void _handleUserJoined(List<Object?>? args) {
    try {
      // Debug print removed
      if (args != null && args.isNotEmpty) {
        final rawData = args[0] as Map<String, dynamic>;
        
        // Normalize keys to PascalCase for consistency
        final data = {
          'UserId': rawData['userId'] ?? rawData['UserId'],
          'UserName': rawData['userName'] ?? rawData['UserName'],
          'ConnectionId': rawData['connectionId'] ?? rawData['ConnectionId'],
          'IsHost': rawData['isHost'] ?? rawData['IsHost'],
          'MemberCount': rawData['memberCount'] ?? rawData['MemberCount'],
        };
        
        // Debug print removed
        _userJoinedController.add(data);
        // Debug print removed
      }
    } catch (e) {
      print('❌ Error handling user joined: $e');
    }
  }

  void _handleUserLeft(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      _userLeftController.add(args[0] as Map<String, dynamic>);
    }
  }

  void _handleMemberCountUpdated(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      _memberCountController.add(args[0] as int);
    }
  }

  void _handleVideoStateChanged(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('🔍 RAW VideoStateChanged data: $data');
      print('🔍 Position type: ${data['Position']?.runtimeType}, value: ${data['Position']}');
      print('🔍 State type: ${data['State']?.runtimeType}, value: ${data['State']}');
      _videoStateController.add(data);
    }
  }

  void _handleReceiveMessage(List<Object?>? args) {
    print('💬 HUB: _handleReceiveMessage called with ${args?.length ?? 0} args');
    print('💬 HUB: Stream has listeners: ${_messageController.hasListener}');
    if (args != null && args.isNotEmpty) {
      final message = args[0] as Map<String, dynamic>;
      print('💬 HUB: Broadcasting message to stream: $message');
      _messageController.add(message);
      print('💬 HUB: Message added to stream, listener count: ${_messageController.hasListener ? "yes" : "no"}');
    } else {
      print('💬 HUB: No args in ReceiveMessage');
    }
  }

  void _handleRemovedFromRoom(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      _removedFromRoomController.add(args[0] as Map<String, dynamic>);
    }
  }

  void _handleMemberRemoved(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      _memberRemovedController.add(args[0] as Map<String, dynamic>);
    }
  }

  void _handleHostDisconnected(List<Object?>? args) {
    // Debug print removed
    if (args != null && args.isNotEmpty) {
      final roomId = args[0]?.toString() ?? '';
      // Debug print removed
      // Only broadcast if it matches the current room we're in
      if (roomId.isNotEmpty && roomId == _currentRoomId) {
        _hostDisconnectedController.add(roomId);
      } else {
        // Debug print removed
      }
    }
  }

  void _handleRoomClosed(List<Object?>? args) {
    print('🚪 RoomClosed event received');
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('🚪 Room closed data: $data');
      _roomClosedController.add(data);
    }
  }

  void _handleSubtitleChanged(List<Object?>? args) {
    print('📝 SubtitleChanged event received');
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('📝 Subtitle changed data: $data');
      _subtitleChangedController.add(data);
    }
  }

  void _handleAudioTrackChanged(List<Object?>? args) {
    print('🔊 AudioTrackChanged event received');
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('🔊 Audio track changed data: $data');
      _audioTrackChangedController.add(data);
    }
  }

  void _handleWebRTCOffer(List<Object?>? args) {
    print('📨 SignalR: Received WebRTC offer event, args: $args');
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('📨 SignalR: WebRTC offer data: $data');
      _webrtcOfferController.add(data);
    } else {
      print('❌ SignalR: WebRTC offer event has no data');
    }
  }

  void _handleWebRTCAnswer(List<Object?>? args) {
    print('\n\n🔔🔔🔔 ANSWER HANDLER TRIGGERED 🔔🔔🔔');
    print('📨 SignalR: Received WebRTC answer event, args: $args');
    if (args != null && args.isNotEmpty) {
      try {
        final data = args[0] as Map<String, dynamic>;
        print('📨 SignalR: WebRTC answer data keys: ${data.keys.toList()}');
        print('📨 SignalR: Answer length: ${(data['answer'] ?? data['Answer'] ?? '').toString().length} chars');
        _webrtcAnswerController.add(data);
        print('📨 SignalR: Answer added to stream controller');
      } catch (e) {
        print('❌ SignalR: Error processing answer: $e');
      }
    } else {
      print('❌ SignalR: WebRTC answer event has no data');
    }
    print('🔔🔔🔔 ANSWER HANDLER COMPLETE 🔔🔔🔔\n\n');
  }

  void _handleICECandidate(List<Object?>? args) {
    print('📨 SignalR: Received ICE candidate event');
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      _iceCandidateController.add(data);
    }
  }

  void _handleVideoStateRequested(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      _videoStateRequestedController.add(data['RequesterId'] as String);
    }
  }

  // Hub methods
  Future<void> joinRoom(String roomId, String userId, String userName, {bool isHost = false}) async {
    print('\n');
    print('╔══════════════════════════════════════════════════════════════════════╗');
    print('║                    🔗🔗🔗 joinRoom() CALLED 🔗🔗🔗                    ║');
    print('╠══════════════════════════════════════════════════════════════════════╣');
    print('║ Parameters:');
    print('║   roomId: $roomId');
    print('║   userId: $userId');
    print('║   userName: $userName');
    print('║   isHost: $isHost');
    print('╠══════════════════════════════════════════════════════════════════════╣');
    print('║ Current State:');
    print('║   _currentRoomId: $_currentRoomId');
    print('║   _currentUserId: $_currentUserId');
    print('║   _isConnected: $_isConnected');
    print('║   _hubConnection state: ${_hubConnection?.state}');
    print('╚══════════════════════════════════════════════════════════════════════╝');
    
    // Prevent duplicate joins
    if (_currentRoomId == roomId && _currentUserId == userId && _isConnected) {
      print('');
      print('╔══════════════════════════════════════════════════════════════════════╗');
      print('║  ⚠️⚠️⚠️ DUPLICATE JOIN DETECTED - SKIPPING JOIN ⚠️⚠️⚠️            ║');
      print('║  Room $roomId already joined by user $userId');
      print('╚══════════════════════════════════════════════════════════════════════╝');
      print('');
      return;
    }
    
    // Connect if needed
    if (!_isConnected) {
      print('🔗 SignalR: Not connected, connecting first...');
      await connect();
    }
    
    // Verify connection
    if (!_isConnected || _hubConnection == null) {
      throw Exception('SignalR connection failed');
    }
    
    // Store room info
    _currentRoomId = roomId;
    _currentUserId = userId;
    _currentUserName = userName;
    _currentIsHost = isHost;
    
    try {
      print('');
      print('╔══════════════════════════════════════════════════════════════════════╗');
      print('║  🚀 INVOKING JoinRoom ON BACKEND HUB                                ║');
      print('║  Room: $roomId  |  Role: ${isHost ? "HOST" : "MEMBER"}');
      print('╚══════════════════════════════════════════════════════════════════════╝');
      await _hubConnection!.invoke('JoinRoom', args: [roomId, userId, userName, isHost]);
      print('');
      print('╔══════════════════════════════════════════════════════════════════════╗');
      print('║  ✅✅✅ JoinRoom INVOKE COMPLETED SUCCESSFULLY ✅✅✅               ║');
      print('╚══════════════════════════════════════════════════════════════════════╝');
      print('');
    } catch (e) {
      print('❌ SignalR: Join failed: $e');
      rethrow;
    }
  }

  Future<void> leaveRoom(String roomId) async {
    if (!_isConnected) return;
    
    final userId = _currentUserId;
    
    // Clear stored info
    _currentRoomId = null;
    _currentUserId = null;
    _currentUserName = null;
    _currentIsHost = false;
    
    try {
      // Debug print removed
      await _hubConnection!.invoke('LeaveRoom', args: [roomId, userId ?? 'anonymous']);
    } catch (e) {
      // Debug print removed
    }
  }

  Future<void> syncVideoState(
      String roomId, String state, double position, double speed) async {
    if (!_isConnected) {
      print('❌ SignalR: Cannot sync video state - not connected');
      return;
    }
    try {
      print('📺 SignalR: Sending SyncVideoState - roomId=$roomId, state=$state, position=${position.toStringAsFixed(1)}s');
      await _hubConnection!.invoke('SyncVideoState',
          args: [roomId, state, position, speed]);
      print('✅ SignalR: SyncVideoState sent successfully');
    } catch (e) {
      print('❌ SignalR: SyncVideoState failed: $e');
    }
  }

  /// NEW: Host broadcasts playback state with buffer info (Module 6.3: Synchronized P2P)
  Future<void> broadcastPlaybackState({
    required String roomId,
    required double currentTime,
    required double bufferEnd,
    required bool isPlaying,
    required double playbackRate,
  }) async {
    if (!_isConnected) {
      print('❌ SignalR: Cannot broadcast playback state - not connected');
      return;
    }
    try {
      await _hubConnection!.invoke('BroadcastPlaybackState',
          args: [roomId, currentTime, bufferEnd, isPlaying, playbackRate]);
    } catch (e) {
      print('❌ SignalR: BroadcastPlaybackState failed: $e');
    }
  }

  /// NEW: Member requests seek approval from host
  Future<void> requestSeek(String roomId, double targetTime) async {
    if (!_isConnected) {
      print('❌ SignalR: Cannot request seek - not connected');
      return;
    }
    try {
      print('📤 SignalR: Requesting seek to ${targetTime.toStringAsFixed(1)}s');
      await _hubConnection!.invoke('RequestSeek', args: [roomId, targetTime]);
    } catch (e) {
      print('❌ SignalR: RequestSeek failed: $e');
    }
  }

  /// NEW: Host responds to member seek request
  Future<void> respondToSeekRequest({
    required String roomId,
    required String memberConnectionId,
    required bool approved,
    required double targetTime,
    String? reason,
  }) async {
    if (!_isConnected) return;
    try {
      await _hubConnection!.invoke('RespondToSeekRequest',
          args: [roomId, memberConnectionId, approved, targetTime, reason ?? '']);
    } catch (e) {
      print('❌ SignalR: RespondToSeekRequest failed: $e');
    }
  }

  // NEW: Callbacks for synchronized playback
  Function(Map<String, dynamic>)? onHostPlaybackState;
  Function(Map<String, dynamic>)? onSeekApproved;
  Function(Map<String, dynamic>)? onSeekDenied;
  Function(Map<String, dynamic>)? onMemberSeekRequest;

  Future<void> requestVideoState(String roomId) async {
    if (!_isConnected) {
      print('❌ SignalR: Cannot request video state - not connected');
      return;
    }
    try {
      print('📺 SignalR: Requesting video state for room $roomId');
      await _hubConnection!.invoke('RequestVideoState', args: [roomId]);
      print('✅ SignalR: RequestVideoState sent successfully');
    } catch (e) {
      print('❌ SignalR: RequestVideoState failed: $e');
    }
  }

  Future<void> sendVideoStateResponse(String roomId, String requesterId, 
      String state, double position, double speed) async {
    if (!_isConnected) return;
    try {
      await _hubConnection!.invoke('SendVideoStateResponse',
          args: [roomId, requesterId, state, position, speed]);
    } catch (e) {
      // Debug print removed
    }
  }

  Future<void> sendMessage(
      String roomId, 
      String messageId, 
      String message, {
      String? replyToMessageId,
      String? replyToUserName,
      String? replyToContent,
    }) async {
    if (!_isConnected) {
      print('💬 HUB: Cannot send message - not connected');
      return;
    }
    try {
      print('💬 HUB: Invoking SendMessage - roomId=$roomId, messageId=$messageId, message="$message"');
      await _hubConnection!.invoke('SendMessage', args: [
        roomId, 
        messageId, 
        message,
        replyToMessageId ?? '',
        replyToUserName ?? '',
        replyToContent ?? '',
      ]);
      print('💬 HUB: SendMessage invoked successfully');
    } catch (e) {
      print('💬 HUB: SendMessage failed: $e');
    }
  }

  Future<void> sendEmoji(
      String roomId, 
      String messageId, 
      String emoji, {
      String? replyToMessageId,
      String? replyToUserName,
      String? replyToContent,
    }) async {
    if (!_isConnected) return;
    try {
      await _hubConnection!.invoke('SendEmoji', args: [
        roomId, 
        messageId, 
        emoji,
        replyToMessageId ?? '',
        replyToUserName ?? '',
        replyToContent ?? '',
      ]);
    } catch (e) {
      // Debug print removed
    }
  }

  Future<void> sendVoiceMessage(
      String roomId, 
      String messageId, 
      String voiceUrl, {
      String? replyToMessageId,
      String? replyToUserName,
      String? replyToContent,
    }) async {
    if (!_isConnected) return;
    try {
      await _hubConnection!.invoke('SendVoiceMessage', args: [
        roomId, 
        messageId, 
        voiceUrl,
        replyToMessageId ?? '',
        replyToUserName ?? '',
        replyToContent ?? '',
      ]);
    } catch (e) {
      // Debug print removed
    }
  }

  Future<void> removeMember(
      String roomId, String memberUserId, String reason) async {
    if (!_isConnected) return;
    try {
      await _hubConnection!
          .invoke('RemoveMember', args: [roomId, memberUserId, reason]);
    } catch (e) {
      // Debug print removed
    }
  }

  Future<List<Map<String, dynamic>>> getRoomMembers(String roomId) async {
    if (!_isConnected) return [];
    try {
      final result =
          await _hubConnection!.invoke('GetRoomMembers', args: [roomId]);
      return (result as List<dynamic>)
          .map((m) => m as Map<String, dynamic>)
          .toList();
    } catch (e) {
      // Debug print removed
      return [];
    }
  }

  Future<void> sendWebRTCOffer(
      String roomId, String targetConnectionId, String offer) async {
    if (!_isConnected) {
      print('❌ Cannot send WebRTC offer: Not connected to SignalR');
      return;
    }
    try {
      print('📡 SignalR: Sending WebRTC offer to $targetConnectionId (roomId: $roomId)');
      await _hubConnection!.invoke('SendWebRTCOffer',
          args: [roomId, targetConnectionId, offer]);
      print('✅ SignalR: WebRTC offer sent successfully');
    } catch (e) {
      print('❌ SignalR: Failed to send WebRTC offer: $e');
    }
  }

  Future<void> sendWebRTCAnswer(
      String roomId, String targetConnectionId, String answer) async {
    if (!_isConnected) {
      print('❌ Cannot send WebRTC answer: Not connected to SignalR');
      return;
    }
    try {
      print('📡 SignalR: Sending WebRTC answer to $targetConnectionId (roomId: $roomId)');
      await _hubConnection!.invoke('SendWebRTCAnswer',
          args: [roomId, targetConnectionId, answer]);
      print('✅ SignalR: WebRTC answer sent successfully');
    } catch (e) {
      print('❌ SignalR: Failed to send WebRTC answer: $e');
    }
  }

  Future<void> sendICECandidate(
      String roomId, String targetConnectionId, String candidate) async {
    if (!_isConnected) return;
    try {
      await _hubConnection!.invoke('SendICECandidate',
          args: [roomId, targetConnectionId, candidate]);
    } catch (e) {
      // Debug print removed
    }
  }

  Future<void> closeRoom(String roomId) async {
    if (!_isConnected) {
      print('❌ Cannot close room - not connected');
      return;
    }
    try {
      print('🚪 Closing room: $roomId');
      await _hubConnection!.invoke('CloseRoom', args: [roomId]);
      print('✅ Room closed successfully');
    } catch (e) {
      print('❌ Failed to close room: $e');
      rethrow;
    }
  }

  Future<void> syncSubtitleSelection(String roomId, String subtitleId, String language) async {
    if (!_isConnected) {
      print('❌ Cannot sync subtitle - not connected');
      return;
    }
    try {
      print('📝 Syncing subtitle selection: roomId=$roomId, subtitleId=$subtitleId, language=$language');
      await _hubConnection!.invoke('SyncSubtitleSelection', args: [roomId, subtitleId, language]);
      print('✅ Subtitle selection synced successfully');
    } catch (e) {
      print('❌ Failed to sync subtitle selection: $e');
    }
  }

  Future<void> syncAudioTrackSelection(String roomId, String audioTrackId, String language) async {
    if (!_isConnected) {
      print('❌ Cannot sync audio track - not connected');
      return;
    }
    try {
      print('🔊 Syncing audio track selection: roomId=$roomId, audioTrackId=$audioTrackId, language=$language');
      await _hubConnection!.invoke('SyncAudioTrackSelection', args: [roomId, audioTrackId, language]);
      print('✅ Audio track selection synced successfully');
    } catch (e) {
      print('❌ Failed to sync audio track selection: $e');
    }
  }

  // Alias for backward compatibility
  Future<void> sendAudioTrackChange(String roomId, String audioTrackId) async {
    await syncAudioTrackSelection(roomId, audioTrackId, 'unknown');
  }

  // NEW: Synchronized playback event handlers
  void _handleHostPlaybackState(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('📥 Received HostPlaybackState: $data');
      onHostPlaybackState?.call(data);
    }
  }

  void _handleSeekApproved(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('✅ Received SeekApproved: $data');
      onSeekApproved?.call(data);
    }
  }

  void _handleSeekDenied(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('❌ Received SeekDenied: $data');
      onSeekDenied?.call(data);
    }
  }

  void _handleMemberSeekRequest(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('📥 Received MemberSeekRequest: $data');
      onMemberSeekRequest?.call(data);
    }
  }

  void dispose() {
    _userJoinedController.close();
    _userLeftController.close();
    _memberCountController.close();
    _videoStateController.close();
    _messageController.close();
    _removedFromRoomController.close();
    _memberRemovedController.close();
    _hostDisconnectedController.close();
    _roomClosedController.close();
    _subtitleChangedController.close();
    _audioTrackChangedController.close();
    _webrtcOfferController.close();
    _webrtcAnswerController.close();
    _iceCandidateController.close();
    disconnect();
  }
}
