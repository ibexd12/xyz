import 'dart:async';
import 'package:signalr_netcore/signalr_client.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../../features/rooms/data/datasources/api_service.dart';

/// Content Hub Service
/// SignalR client for content-based P2P (normal videos)
/// Separate from room P2P - handles peer discovery and signaling for independent video viewing
class ContentHubService {
  static final ContentHubService _instance = ContentHubService._internal();
  factory ContentHubService() => _instance;
  ContentHubService._internal();

  HubConnection? _hubConnection;
  bool _isConnected = false;
  final _secureStorage = const FlutterSecureStorage();
  Timer? _keepAliveTimer;

  // Event streams for content P2P
  final StreamController<Map<String, dynamic>> _peerJoinedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _peerLeftController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _peerListController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _webrtcOfferController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _webrtcAnswerController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _iceCandidateController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _chunksAdvertisedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _chunkFromCacheController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _chunkRequestedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _chunkUnavailableController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _serverFallbackController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _backoffPolicyController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _retryAcknowledgedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _retryExhaustedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _peerReconnectedController =
      StreamController<Map<String, dynamic>>.broadcast();

  // Getters for streams
  Stream<Map<String, dynamic>> get peerJoined => _peerJoinedController.stream;
  Stream<Map<String, dynamic>> get peerLeft => _peerLeftController.stream;
  Stream<Map<String, dynamic>> get peerList => _peerListController.stream;
  Stream<Map<String, dynamic>> get webrtcOffer => _webrtcOfferController.stream;
  Stream<Map<String, dynamic>> get webrtcAnswer => _webrtcAnswerController.stream;
  Stream<Map<String, dynamic>> get iceCandidate => _iceCandidateController.stream;
  Stream<Map<String, dynamic>> get chunksAdvertised => _chunksAdvertisedController.stream;
  Stream<Map<String, dynamic>> get chunkFromCache => _chunkFromCacheController.stream;
  Stream<Map<String, dynamic>> get chunkRequested => _chunkRequestedController.stream;
  Stream<Map<String, dynamic>> get chunkUnavailable => _chunkUnavailableController.stream;
  Stream<Map<String, dynamic>> get serverFallback => _serverFallbackController.stream;
  Stream<Map<String, dynamic>> get backoffPolicy => _backoffPolicyController.stream;
  Stream<Map<String, dynamic>> get retryAcknowledged => _retryAcknowledgedController.stream;
  Stream<Map<String, dynamic>> get retryExhausted => _retryExhaustedController.stream;
  Stream<Map<String, dynamic>> get peerReconnected => _peerReconnectedController.stream;

  bool get isConnected => _isConnected;

  String? _currentVideoId;
  String? _currentUserId;

  /// Connect to ContentPeerHub
  Future<void> connect() async {
    if (_isConnected && _hubConnection != null && 
        _hubConnection!.state == HubConnectionState.Connected) {
      print('🔗 ContentHub: Already connected');
      return;
    }

    if (_hubConnection != null) {
      try {
        await _hubConnection!.stop();
      } catch (e) {
        print('⚠️ ContentHub: Cleanup error: $e');
      }
      _hubConnection = null;
      _isConnected = false;
    }

    final token = await _secureStorage.read(key: 'access_token');

    _hubConnection = HubConnectionBuilder()
        .withUrl(
          '${ApiService.baseUrl}/hubs/contentPeer',
          options: HttpConnectionOptions(
            accessTokenFactory: () async => token ?? '',
          ),
        )
        .build();

    _hubConnection!.serverTimeoutInMilliseconds = 30000;
    _hubConnection!.keepAliveIntervalInMilliseconds = 15000;

    // Register event listeners
    print('🔗 ContentHub: Registering event handlers...');
    _hubConnection!.on('PeerJoined', _handlePeerJoined);
    _hubConnection!.on('PeerLeft', _handlePeerLeft);
    _hubConnection!.on('PeerList', _handlePeerList);
    _hubConnection!.on('ReceiveWebRTCOffer', _handleWebRTCOffer);
    _hubConnection!.on('ReceiveWebRTCAnswer', _handleWebRTCAnswer);
    _hubConnection!.on('ReceiveICECandidate', _handleICECandidate);
    _hubConnection!.on('ChunksAdvertised', _handleChunksAdvertised);
    _hubConnection!.on('ChunkFromCache', _handleChunkFromCache);
    _hubConnection!.on('ChunkRequested', _handleChunkRequested);
    _hubConnection!.on('ChunkUnavailable', _handleChunkUnavailable);
    _hubConnection!.on('ServerFallback', _handleServerFallback);
    _hubConnection!.on('BackoffPolicy', _handleBackoffPolicy);
    _hubConnection!.on('RetryAcknowledged', _handleRetryAcknowledged);
    _hubConnection!.on('RetryExhausted', _handleRetryExhausted);
    _hubConnection!.on('PeerReconnected', _handlePeerReconnected);
    print('✅ ContentHub: Event handlers registered');

    _hubConnection!.onclose(({Exception? error}) {
      _isConnected = false;
      if (error != null) {
        print('🔌 ContentHub connection closed with error: ${error.toString()}');
      } else {
        print('🔌 ContentHub connection closed normally');
      }
    });
    
    _hubConnection!.onreconnecting(({Exception? error}) {
      print('🔄 ContentHub reconnecting: ${error?.toString() ?? 'No error'}');
    });
    
    _hubConnection!.onreconnected(({String? connectionId}) {
      _isConnected = true;
      print('✅ ContentHub reconnected: $connectionId');
    });

    try {
      print('🔗 ContentHub: Starting connection...');
      final startFuture = _hubConnection!.start();
      if (startFuture != null) {
        await startFuture.timeout(
          const Duration(seconds: 30),
          onTimeout: () {
            throw TimeoutException('ContentHub connection timeout');
          },
        );
      }
      _isConnected = true;
      print('✅ ContentHub connected: ${_hubConnection!.connectionId}');
      
      // Start keep-alive timer
      _startKeepAlive();
    } catch (e) {
      print('❌ ContentHub connection failed: $e');
      _isConnected = false;
      rethrow;
    }
  }
  
  /// Start keep-alive timer to prevent connection timeout
  void _startKeepAlive() {
    _keepAliveTimer?.cancel();
    _keepAliveTimer = Timer.periodic(const Duration(seconds: 15), (_) async {
      if (_isConnected && _hubConnection != null && 
          _hubConnection!.state == HubConnectionState.Connected) {
        try {
          // Send actual ping to server to keep connection alive
          await _hubConnection!.invoke('Ping');
          print('💓 ContentHub: Keep-alive ping sent');
        } catch (e) {
          print('⚠️ ContentHub: Keep-alive ping failed: $e');
          // Connection might be dead, try to reconnect
          _isConnected = false;
          connect().catchError((e) => print('❌ Reconnect failed: $e'));
        }
      } else {
        print('⚠️ ContentHub: Keep-alive check - disconnected, attempting reconnect');
        connect().catchError((e) => print('❌ Reconnect failed: $e'));
      }
    });
  }

  /// Disconnect from hub
  Future<void> disconnect() async {
    _keepAliveTimer?.cancel();
    _keepAliveTimer = null;
    _currentVideoId = null;
    _currentUserId = null;
    if (_hubConnection != null) {
      await _hubConnection!.stop();
      _isConnected = false;
    }
  }

  // Event handlers
  void _handlePeerJoined(List<Object?>? args) {
    print('🔔 ContentHub: PeerJoined event triggered!');
    print('🔔 ContentHub: Args: $args');
    if (args != null && args.isNotEmpty) {
      print('🔔 ContentHub: Args[0] type: ${args[0].runtimeType}');
      print('🔔 ContentHub: Args[0] value: ${args[0]}');
      final data = args[0] as Map<String, dynamic>;
      // Backend sends lowercase fields
      final userId = data['userId'] ?? data['UserId'];
      print('👥 ContentHub: Peer joined - $userId');
      print('👥 ContentHub: Full data: $data');
      _peerJoinedController.add(data);
      print('✅ ContentHub: Added to stream controller');
    } else {
      print('⚠️ ContentHub: PeerJoined args empty or null');
    }
  }

  void _handlePeerLeft(List<Object?>? args) {
    print('🔔 ContentHub: PeerLeft event triggered!');
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      final userId = data['userId'] ?? data['UserId'];
      print('👋 ContentHub: Peer left - $userId');
      _peerLeftController.add(data);
    }
  }

  void _handlePeerList(List<Object?>? args) {
    print('🔔 ContentHub: PeerList event triggered!');
    print('🔔 ContentHub: Args: $args');
    if (args != null && args.isNotEmpty) {
      print('🔔 ContentHub: Args[0] type: ${args[0].runtimeType}');
      print('🔔 ContentHub: Args[0] value: ${args[0]}');
      final data = args[0] as Map<String, dynamic>;
      // Backend sends lowercase 'peers'
      final peersData = data['peers'] ?? data['Peers'];
      print('📋 ContentHub: Peer list received - ${peersData?.length ?? 0} peers');
      print('📋 ContentHub: Full data: $data');
      _peerListController.add(data);
    } else {
      print('⚠️ ContentHub: PeerList args empty or null');
    }
  }

  void _handleChunksAdvertised(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      // Backend sends lowercase fields
      final peerId = (data['userId'] ?? data['UserId']) as String;
      final chunks = ((data['chunkIndices'] ?? data['ChunkIndices']) as List<dynamic>).cast<int>();
      print('📢 ContentHub: Peer $peerId advertised ${chunks.length} chunks');
      _chunksAdvertisedController.add(data);
      print('✅ ContentHub: Added to stream controller');
    } else {
      print('⚠️ ContentHub: PeerList args empty or null');
    }
  }

  void _handleWebRTCOffer(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('📨 ContentHub: WebRTC offer from ${data['FromUserId']}');
      _webrtcOfferController.add(data);
    }
  }

  void _handleWebRTCAnswer(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('📨 ContentHub: WebRTC answer from ${data['FromUserId']}');
      _webrtcAnswerController.add(data);
    }
  }

  void _handleICECandidate(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('📨 ContentHub: ICE candidate from ${data['FromUserId']}');
      _iceCandidateController.add(data);
    }
  }

  void _handleChunkFromCache(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('💾 ContentHub: Chunk from cache - videoId: ${data['videoId']}, chunkIndex: ${data['chunkIndex']}');
      _chunkFromCacheController.add(data);
    }
  }

  void _handleChunkRequested(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('📨 ContentHub: Chunk requested - videoId: ${data['videoId']}, chunkIndex: ${data['chunkIndex']}');
      _chunkRequestedController.add(data);
    }
  }

  void _handleChunkUnavailable(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('⚠️ ContentHub: Chunk unavailable - videoId: ${data['videoId']}, chunkIndex: ${data['chunkIndex']}');
      _chunkUnavailableController.add(data);
    }
  }

  void _handleServerFallback(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('🔄 ContentHub: Server fallback - URL: ${data['url']}');
      _serverFallbackController.add(data);
    }
  }

  void _handleBackoffPolicy(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('⏱️ ContentHub: Backoff policy - InitialMs: ${data['initialMs']}, Multiplier: ${data['multiplier']}, MaxMs: ${data['maxMs']}, MaxRetries: ${data['maxRetries']}');
      _backoffPolicyController.add(data);
    }
  }

  void _handleRetryAcknowledged(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('✅ ContentHub: Retry acknowledged - Attempt: ${data['attempt']}, Backoff: ${data['backoffMs']}ms');
      _retryAcknowledgedController.add(data);
    }
  }

  void _handleRetryExhausted(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      print('❌ ContentHub: Retry exhausted - videoId: ${data['videoId']}');
      _retryExhaustedController.add(data);
    }
  }

  void _handlePeerReconnected(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final data = args[0] as Map<String, dynamic>;
      final userId = data['userId'] ?? data['UserId'];
      print('🔄 ContentHub: Peer reconnected - $userId');
      _peerReconnectedController.add(data);
    }
  }

  // Hub methods
  
  /// Join video group for P2P
  Future<void> joinVideo(String videoId, String userId) async {
    if (!_isConnected) {
      print('❌ ContentHub: Not connected, connecting first...');
      await connect();
    }

    if (!_isConnected || _hubConnection == null) {
      throw Exception('ContentHub connection failed');
    }

    // Prevent duplicate joins
    if (_currentVideoId == videoId && _currentUserId == userId) {
      print('⚠️ ContentHub: Already joined video $videoId');
      return;
    }

    _currentVideoId = videoId;
    _currentUserId = userId;

    try {
      print('═══════════════════════════════════════');
      print('🚀 JOINING VIDEO - START');
      print('═══════════════════════════════════════');
      print('🚀 Video ID: $videoId');
      print('🚀 User ID: $userId');
      print('🚀 Connection State: ${_hubConnection!.state}');
      print('🚀 Connection ID: ${_hubConnection!.connectionId}');
      print('🚀 Stream Controllers Active:');
      print('   - PeerJoined: ${!_peerJoinedController.isClosed}');
      print('   - PeerList: ${!_peerListController.isClosed}');
      print('🚀 Invoking JoinVideo method...');
      
      // Await the invoke to see if it completes
      final invokeFuture = _hubConnection!.invoke('JoinVideo', args: [videoId, userId]);
      
      await invokeFuture.timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          print('⏱️ ContentHub: JoinVideo timeout after 15 seconds');
          print('⚠️ This means backend is not responding');
          return null;
        },
      );
        print('✅ ContentHub: JoinVideo method completed successfully');
      
      print('✅ JOINING VIDEO - COMPLETE');
      print('✅ Now waiting for PeerList event from backend...');
      print('═══════════════════════════════════════');
      
    } catch (e) {
      print('❌ ContentHub: Join failed: $e');
      print('❌ ContentHub: Error type: ${e.runtimeType}');
    }
  }

  /// Leave video group
  Future<void> leaveVideo(String videoId, String userId) async {
    if (!_isConnected) return;

    _currentVideoId = null;
    _currentUserId = null;

    try {
      print('👋 ContentHub: Leaving video $videoId');
      await _hubConnection!.invoke('LeaveVideo', args: [videoId, userId]);
    } catch (e) {
      print('❌ ContentHub: Leave failed: $e');
    }
  }

  /// Resume video after network change (mobility)
  Future<void> resumeVideo(String videoId, String userId) async {
    if (!_isConnected) {
      print('❌ ContentHub: Not connected, connecting first...');
      await connect();
    }

    if (!_isConnected || _hubConnection == null) {
      throw Exception('ContentHub connection failed');
    }

    try {
      print('🔄 ContentHub: Resuming video $videoId after network change');
      print('🔄 User ID: $userId');
      print('🔄 New Connection ID: ${_hubConnection!.connectionId}');
      
      await _hubConnection!.invoke('ResumeVideo', args: [videoId, userId]);
      print('✅ ContentHub: ResumeVideo completed successfully');
    } catch (e) {
      print('❌ ContentHub: Resume failed: $e');
      rethrow;
    }
  }

  /// Request chunk with load balancing and cache-first delivery
  Future<void> requestChunk(String videoId, int chunkIndex) async {
    if (!_isConnected) {
      print('❌ ContentHub: Cannot request chunk - not connected');
      return;
    }

    try {
      print('📨 ContentHub: Requesting chunk $chunkIndex for video $videoId');
      await _hubConnection!.invoke('RequestChunk', args: [videoId, chunkIndex]);
      print('✅ ContentHub: Chunk request sent');
    } catch (e) {
      print('❌ ContentHub: Failed to request chunk: $e');
    }
  }

  /// Request server fallback URL (HLS or original)
  Future<Map<String, dynamic>?> requestServerFallback(String videoId, String reason, int retryCount) async {
    if (!_isConnected) {
      print('❌ ContentHub: Cannot request fallback - not connected');
      return null;
    }

    try {
      print('🔄 ContentHub: Requesting server fallback for video $videoId');
      print('🔄 Reason: $reason, Retry Count: $retryCount');
      
      final result = await _hubConnection!.invoke(
        'RequestServerFallback', 
        args: [videoId, reason, retryCount]
      );
      
      if (result != null) {
        final data = result as Map<String, dynamic>;
        print('✅ ContentHub: Server fallback received - URL: ${data['url']}');
        return data;
      } else {
        print('⚠️ ContentHub: No fallback URL available');
        return null;
      }
    } catch (e) {
      print('❌ ContentHub: Failed to request server fallback: $e');
      return null;
    }
  }

  /// Get backoff policy from server
  Future<Map<String, dynamic>?> getBackoffPolicy() async {
    if (!_isConnected) {
      print('❌ ContentHub: Cannot get backoff policy - not connected');
      return null;
    }

    try {
      print('⏱️ ContentHub: Requesting backoff policy');
      
      final result = await _hubConnection!.invoke('GetBackoffPolicy');
      
      if (result != null) {
        final data = result as Map<String, dynamic>;
        print('✅ ContentHub: Backoff policy received - InitialMs: ${data['initialMs']}, Multiplier: ${data['multiplier']}, MaxMs: ${data['maxMs']}, MaxRetries: ${data['maxRetries']}');
        return data;
      } else {
        print('⚠️ ContentHub: No backoff policy available');
        return null;
      }
    } catch (e) {
      print('❌ ContentHub: Failed to get backoff policy: $e');
      return null;
    }
  }

  /// Notify retry attempt to server
  Future<void> notifyRetry(String videoId, int chunkIndex, int attempt) async {
    if (!_isConnected) return;

    try {
      print('🔄 ContentHub: Notifying retry - videoId: $videoId, chunkIndex: $chunkIndex, attempt: $attempt');
      await _hubConnection!.invoke('NotifyRetry', args: [videoId, chunkIndex, attempt]);
    } catch (e) {
      print('❌ ContentHub: Failed to notify retry: $e');
    }
  }

  /// Notify retry exhausted to server
  Future<void> notifyRetryExhausted(String videoId, int chunkIndex, int totalAttempts) async {
    if (!_isConnected) return;

    try {
      print('❌ ContentHub: Notifying retry exhausted - videoId: $videoId, chunkIndex: $chunkIndex, totalAttempts: $totalAttempts');
      await _hubConnection!.invoke('NotifyRetryExhausted', args: [videoId, chunkIndex, totalAttempts]);
    } catch (e) {
      print('❌ ContentHub: Failed to notify retry exhausted: $e');
    }
  }

  /// Send WebRTC offer to peer
  Future<void> sendWebRTCOffer(
      String videoId, String targetUserId, String offer) async {
    if (!_isConnected) {
      print('❌ ContentHub: Cannot send offer - not connected');
      return;
    }
    try {
      print('📡 ContentHub: Sending WebRTC offer to $targetUserId');
      await _hubConnection!.invoke('SendWebRTCOffer',
          args: [videoId, targetUserId, offer]);
      print('✅ ContentHub: Offer sent');
    } catch (e) {
      print('❌ ContentHub: Failed to send offer: $e');
    }
  }

  /// Send WebRTC answer to peer
  Future<void> sendWebRTCAnswer(
      String videoId, String targetUserId, String answer) async {
    if (!_isConnected) {
      print('❌ ContentHub: Cannot send answer - not connected');
      return;
    }
    try {
      print('📡 ContentHub: Sending WebRTC answer to $targetUserId');
      await _hubConnection!.invoke('SendWebRTCAnswer',
          args: [videoId, targetUserId, answer]);
      print('✅ ContentHub: Answer sent');
    } catch (e) {
      print('❌ ContentHub: Failed to send answer: $e');
    }
  }

  /// Send ICE candidate to peer
  Future<void> sendICECandidate(
      String videoId, String targetUserId, String candidate) async {
    if (!_isConnected) return;
    try {
      await _hubConnection!.invoke('SendICECandidate',
          args: [videoId, targetUserId, candidate]);
    } catch (e) {
      print('❌ ContentHub: Failed to send ICE candidate: $e');
    }
  }

  /// Advertise available chunks to peers
  Future<void> advertiseChunks(String videoId, List<int> chunkIndices) async {
    if (!_isConnected) return;
    try {
      await _hubConnection!.invoke('AdvertiseChunks',
          args: [videoId, chunkIndices]);
    } catch (e) {
      print('❌ ContentHub: Failed to advertise chunks: $e');
    }
  }

  void dispose() {
    _keepAliveTimer?.cancel();
    _peerJoinedController.close();
    _peerLeftController.close();
    _peerListController.close();
    _webrtcOfferController.close();
    _webrtcAnswerController.close();
    _iceCandidateController.close();
    _chunksAdvertisedController.close();
    _chunkFromCacheController.close();
    _chunkRequestedController.close();
    _chunkUnavailableController.close();
    _serverFallbackController.close();
    _backoffPolicyController.close();
    _retryAcknowledgedController.close();
    _retryExhaustedController.close();
    _peerReconnectedController.close();
    disconnect();
  }
}
