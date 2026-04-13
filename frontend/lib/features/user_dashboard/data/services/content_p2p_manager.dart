import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:collection';
import 'dart:math';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'content_webrtc_service.dart';

/// Content P2P Chunk Manager
/// Manages video chunk distribution for normal videos (not rooms)
/// All peers are equal - no host/member distinction
class ContentP2PManager {
  final String videoUrl;
  final String videoId;
  final ContentWebRTCService? webrtcService;
  final String? backendBaseUrl;
  final String? roomId;
  final String? peerId;
  
  // Chunk configuration
  static const int chunkSize = 256 * 1024; // 256KB per chunk
  int totalChunks = 0;
  int _contentLength = 0;
  
  // Chunk storage
  final Map<int, Uint8List> _localChunks = {};
  final Set<int> _availableChunks = {};
  final Set<int> _requestedChunks = {};
  
  // Chunk request tracking
  final Map<int, Completer<Uint8List?>> _pendingRequests = {};
  
  // Peer tracking
  final Map<String, Set<int>> _peerChunks = {}; // Which peer has which chunks
  final Map<String, _PeerStats> _peerStats = {};
  int _rrOffset = 0;
  
  // Download queue
  final Queue<int> _downloadQueue = Queue<int>();
  final Set<int> _ongoingDownloads = {}; // Track chunks currently being downloaded
  bool _isDownloading = false;
  
  // Local Server
  HttpServer? _server;
  String? get localUrl => _server != null ? 'http://127.0.0.1:${_server!.port}/video' : null;
  
  // Statistics
  int _bytesFromPeers = 0;
  int _bytesFromServer = 0;
  double _p2pRatio = 0.0;
  String? _dnsFallbackBaseUrl;
  DateTime? _lastCapacitySync;
  DateTime? _lastTrafficSampleSync;
  double _minimumBandwidthFloorMbps = 0.5;
  int _recommendedPeerLimit = 100;
  int _perPeerConnectionCap = 8;
  int _connectionQualityTarget = 85;
  
  // Callbacks
  Function(int chunkIndex, Uint8List data)? onChunkReceived;
  Function(double progress)? onDownloadProgress;
  Function(Map<String, dynamic> stats)? onStatsUpdate;
  Function(String peerId, Set<int> chunks)? onPeerChunksUpdated;
  
  ContentP2PManager({
    required this.videoUrl,
    required this.videoId,
    this.webrtcService,
    this.backendBaseUrl,
    this.roomId,
    this.peerId,
  });

  String get _effectiveRoomId => roomId ?? videoId;
  
  /// Initialize chunk manager
  Future<void> initialize() async {
    try {
      print('📦 Content P2P Manager: Initializing for video $videoId');
      
      // Setup WebRTC callbacks
      _setupWebRTCCallbacks();
      
      // Get video file size to calculate total chunks
      final response = await http.head(Uri.parse(videoUrl));
      _contentLength = int.parse(response.headers['content-length'] ?? '0');
      
      totalChunks = (_contentLength / chunkSize).ceil();
      print('📦 Total chunks: $totalChunks (${(_contentLength / 1024 / 1024).toStringAsFixed(2)} MB)');
      
      // Setup download queue for hybrid P2P + Server downloading
      _setupChunkDownloadQueue();

      // Register this viewer in backend load balancing pool.
      await _registerWithLoadBalancer();
      await _syncLoadBalancerCapacity(force: true);

      if (backendBaseUrl != null && backendBaseUrl!.isNotEmpty) {
        final monitorUri = Uri.parse('$backendBaseUrl/api/FlashCrowd/monitor').replace(
          queryParameters: {'roomId': _effectiveRoomId},
        );
        await http.post(monitorUri).timeout(const Duration(seconds: 4));
      }
      
      // Start local server for proxying
      await startLocalServer();
      
      print('✅ Content P2P Manager initialized');
    } catch (e) {
      print('❌ Content P2P Manager initialization failed: $e');
      rethrow;
    }
  }
  
  /// Setup WebRTC callbacks for chunk transfer
  void _setupWebRTCCallbacks() {
    if (webrtcService == null) {
      print('⚠️ Content P2P Manager: WebRTC service is null, P2P disabled');
      return;
    }
    
    print('📡 Content P2P Manager: Setting up WebRTC callbacks');
    
    // Listen for chunk requests from peers
    webrtcService!.onChunkRequested = (peerId, chunkIndex) async {
      print('📥 Content P2P: Chunk $chunkIndex requested by peer $peerId');
      final chunk = getChunk(chunkIndex);
      if (chunk != null) {
        print('📤 Content P2P: Sending chunk $chunkIndex to peer $peerId');
        await webrtcService!.sendChunk(peerId, chunkIndex, chunk);
      } else {
        print('⚠️ Content P2P: Chunk $chunkIndex not available, sending NOT_FOUND');
        await webrtcService!.sendData(peerId, 'CHUNK_NOT_FOUND:$chunkIndex');
      }
    };
    
    // Receive chunks from peers
    webrtcService!.onChunkReceived = (peerId, chunkIndex, data) {
      print('📥 Content P2P: Received chunk $chunkIndex from peer $peerId');
      _handlePeerChunk(chunkIndex, data);
    };

    // Listen for control messages
    webrtcService!.onDataReceived = (peerId, message) async {
      if (message.startsWith('CHUNK_NOT_FOUND:')) {
        final chunkIndex = int.parse(message.split(':')[1]);
        print('❌ Content P2P: Peer $peerId does not have chunk $chunkIndex (Fast-Fail)');
        if (_pendingRequests.containsKey(chunkIndex)) {
          _pendingRequests[chunkIndex]!.complete(null); // Complete with null to trigger next peer/fallback
          _pendingRequests.remove(chunkIndex);
        }
      } else if (message.startsWith('ADVERTISE_CHUNKS:')) {
        try {
          final data = message.substring('ADVERTISE_CHUNKS:'.length);
          if (data.trim().isEmpty) {
             print('📥 Content P2P: Received empty advertisement from $peerId');
             updatePeerChunks(peerId, {});
          } else {
            final indices = data.split(',').map(int.parse).toSet();
            print('📥 Content P2P: Received DIRECT advertisement from $peerId: ${indices.length} chunks');
            updatePeerChunks(peerId, indices);
          }
        } catch (e) {
          print('❌ Content P2P: Failed to parse direct advertisement: $e');
        }
      } else if (message == 'PONG') {
        print('✅ Content P2P: Received PONG from $peerId');
      } else if (message == 'HELLO') {
        print('🤝 Content P2P: Received HELLO from $peerId, sending advertisement');
        // Reply with advertisement
        _advertiseLocalChunksToPeer(peerId);
      } else {
        print('📥 Content P2P: Received message from $peerId: $message');
      }
    };
    
    print('✅ Content P2P: WebRTC callbacks registered');
  }
  
  /// Handle chunk received from peer
  void _handlePeerChunk(int chunkIndex, Uint8List data) {
    print('📥 Content P2P: Processing chunk $chunkIndex (${data.length} bytes)');
    
    // Complete pending request if exists
    if (_pendingRequests.containsKey(chunkIndex)) {
      _pendingRequests[chunkIndex]!.complete(data);
      _pendingRequests.remove(chunkIndex);
    }
    
    // Store chunk
    _bytesFromPeers += data.length;
    _storeChunk(chunkIndex, data);
  }
  
  /// Setup download queue
  void _setupChunkDownloadQueue() {
    if (totalChunks == 0) {
      print('⚠️ Content P2P: Total chunks is 0, download queue will be empty');
      return;
    }

    // Start from a random offset to increase probability of peers having different chunks
    // This maximizes P2P efficiency when multiple peers start downloading at the same time
    final startOffset = Random().nextInt(totalChunks);
    
    // Add all chunks to download queue with offset
    for (int i = 0; i < totalChunks; i++) {
      _downloadQueue.add((startOffset + i) % totalChunks);
    }
    
    print('📦 Content P2P: Download queue ready with $totalChunks chunks (starting at $startOffset)');
  }

  Future<void> _registerWithLoadBalancer() async {
    if (backendBaseUrl == null || backendBaseUrl!.isEmpty || peerId == null || peerId!.isEmpty) {
      return;
    }

    try {
      final registerUri = Uri.parse('$backendBaseUrl/api/LoadBalancing/register').replace(
        queryParameters: {
          'peerId': peerId,
          'roomId': _effectiveRoomId,
          'bandwidth': '5.0',
        },
      );
      final response = await http.post(registerUri).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        print('✅ Content P2P: Registered in load balancer as $peerId for room $_effectiveRoomId');
      } else {
        print('⚠️ Content P2P: Load balancer register failed (${response.statusCode})');
      }
    } catch (e) {
      print('⚠️ Content P2P: Register with load balancer failed: $e');
    }
  }

  Future<void> _syncLoadBalancerCapacity({bool force = false}) async {
    if (backendBaseUrl == null || backendBaseUrl!.isEmpty || peerId == null || peerId!.isEmpty) {
      return;
    }

    final now = DateTime.now();
    if (!force && _lastCapacitySync != null && now.difference(_lastCapacitySync!).inSeconds < 4) {
      return;
    }

    try {
      final connected = _peerChunks.length;
      final effectiveConnections = min(connected, _recommendedPeerLimit);
      final availableBandwidth = max(_minimumBandwidthFloorMbps, 8.0 - (effectiveConnections * 0.3));
      final updateUri = Uri.parse('$backendBaseUrl/api/LoadBalancing/update').replace(
        queryParameters: {
          'peerId': peerId,
          'bandwidth': availableBandwidth.toStringAsFixed(1),
          'connectionCount': min(effectiveConnections, _perPeerConnectionCap).toString(),
        },
      );

      await http.put(updateUri).timeout(const Duration(seconds: 4));
      _lastCapacitySync = now;
    } catch (e) {
      print('⚠️ Content P2P: Capacity sync failed: $e');
    }
  }

  Future<void> _unregisterFromLoadBalancer() async {
    if (backendBaseUrl == null || backendBaseUrl!.isEmpty || peerId == null || peerId!.isEmpty) {
      return;
    }

    try {
      final removeUri = Uri.parse('$backendBaseUrl/api/LoadBalancing/peers/$peerId').replace(
        queryParameters: {'roomId': _effectiveRoomId},
      );
      await http.delete(removeUri).timeout(const Duration(seconds: 4));
    } catch (e) {
      print('⚠️ Content P2P: Unregister from load balancer failed: $e');
    }
  }

  Future<String?> _selectPeerFromBackend(int chunkIndex) async {
    if (backendBaseUrl == null || backendBaseUrl!.isEmpty) {
      return null;
    }

    try {
      final selectUri = Uri.parse('$backendBaseUrl/api/LoadBalancing/select').replace(
        queryParameters: {
          'roomId': _effectiveRoomId,
          'contentId': '$videoId:$chunkIndex',
        },
      );

      final response = await http.post(selectUri).timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) {
        return null;
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final selected = json['peerId']?.toString();
      if (selected != null && selected.isNotEmpty && selected != peerId) {
        return selected;
      }
    } catch (e) {
      print('⚠️ Content P2P: Backend peer selection failed: $e');
    }

    return null;
  }

  Future<Map<String, dynamic>?> _requestHandoffRoute(int chunkIndex, {String? failedPeerId}) async {
    if (backendBaseUrl == null || backendBaseUrl!.isEmpty) {
      return null;
    }

    try {
      final handoffUri = Uri.parse('$backendBaseUrl/api/LoadBalancing/handoff').replace(
        queryParameters: {
          'roomId': _effectiveRoomId,
          'contentId': '$videoId:$chunkIndex',
          'failedPeerId': failedPeerId ?? '',
        },
      );

      final response = await http.post(handoffUri).timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) {
        return null;
      }

      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      print('⚠️ Content P2P: Handoff route request failed: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> _requestFlashCrowdMitigationPlan(int chunkIndex) async {
    if (backendBaseUrl == null || backendBaseUrl!.isEmpty) {
      return null;
    }

    try {
      final uri = Uri.parse('$backendBaseUrl/api/FlashCrowd/plan').replace(
        queryParameters: {
          'roomId': _effectiveRoomId,
          'contentId': '$videoId:$chunkIndex',
        },
      );

      final response = await http.get(uri).timeout(const Duration(seconds: 4));
      if (response.statusCode != 200) {
        return null;
      }

      final mitigationPlan = jsonDecode(response.body) as Map<String, dynamic>;
      final statusMap = mitigationPlan['status'];
      if (statusMap is Map<String, dynamic>) {
        final minBw = statusMap['MinimumBandwidthMbps'];
        final peerLimit = statusMap['RecommendedPeerLimit'];
        final connCap = statusMap['PerPeerConnectionCap'];
        final qualityTarget = statusMap['ConnectionQualityTarget'];
        if (minBw is num) _minimumBandwidthFloorMbps = minBw.toDouble();
        if (peerLimit is num) _recommendedPeerLimit = peerLimit.toInt();
        if (connCap is num) _perPeerConnectionCap = connCap.toInt();
        if (qualityTarget is num) _connectionQualityTarget = qualityTarget.toInt();
      }

      return mitigationPlan;
    } catch (e) {
      print('⚠️ Content P2P: FlashCrowd plan request failed: $e');
      return null;
    }
  }

  Future<void> _recordFlashCrowdTrafficSample() async {
    if (backendBaseUrl == null || backendBaseUrl!.isEmpty) {
      return;
    }

    final now = DateTime.now();
    if (_lastTrafficSampleSync != null && now.difference(_lastTrafficSampleSync!).inSeconds < 3) {
      return;
    }

    try {
      final qualityScore = (100 - (_peerStats.values.fold<int>(0, (sum, p) => sum + p.failureCount) * 3)).clamp(45, 95);
      final effectiveQualityScore = min(qualityScore, _connectionQualityTarget);
      final sampleUri = Uri.parse('$backendBaseUrl/api/FlashCrowd/sample').replace(
        queryParameters: {
          'roomId': _effectiveRoomId,
          'contentId': videoId,
          'requestCount': (_requestedChunks.length + 1).toString(),
          'bytesServed': (_bytesFromPeers + _bytesFromServer).toString(),
          'activePeers': _peerChunks.length.toString(),
          'averageBandwidthMbps': max(0.5, 6.0 - (_peerChunks.length * 0.3)).toStringAsFixed(1),
          'connectionQualityScore': effectiveQualityScore.toString(),
        },
      );

      await http.post(sampleUri).timeout(const Duration(seconds: 4));
      _lastTrafficSampleSync = now;
    } catch (e) {
      print('⚠️ Content P2P: FlashCrowd sample push failed: $e');
    }
  }

  Uri _applyDnsFallbackIfAvailable(Uri original) {
    if (_dnsFallbackBaseUrl == null || _dnsFallbackBaseUrl!.isEmpty) {
      return original;
    }

    final dns = Uri.tryParse(_dnsFallbackBaseUrl!);
    if (dns == null || dns.host.isEmpty) {
      return original;
    }

    return original.replace(
      scheme: dns.scheme.isNotEmpty ? dns.scheme : original.scheme,
      host: dns.host,
      port: dns.hasPort ? dns.port : original.hasPort ? original.port : null,
    );
  }
  
  /// Download specific chunk from server
  Future<Uint8List?> _downloadChunkFromServer(int chunkIndex) async {
    final start = chunkIndex * chunkSize;
    final end = ((chunkIndex + 1) * chunkSize) - 1;
    final originalUri = Uri.parse(videoUrl);
    final routeCandidates = <Uri>[
      _applyDnsFallbackIfAvailable(originalUri),
      originalUri,
    ].toSet().toList();

    for (final routeUri in routeCandidates) {
      try {
        final response = await http.get(
          routeUri,
          headers: {'Range': 'bytes=$start-$end'},
        );

        if (response.statusCode == 206) {
          _bytesFromServer += response.bodyBytes.length;
          return response.bodyBytes;
        } else if (response.statusCode == 200) {
          // Server ignored Range header and returned full file.
          final expectedStart = chunkIndex * chunkSize;
          final expectedEnd = min((chunkIndex + 1) * chunkSize, response.bodyBytes.length);

          if (response.bodyBytes.length > expectedStart) {
            final slicedData = response.bodyBytes.sublist(expectedStart, expectedEnd);
            _bytesFromServer += slicedData.length;
            print('⚠️ Server returned 200 OK (full file). Sliced chunk $chunkIndex manually.');
            return slicedData;
          }
        }
      } catch (e) {
        print('❌ Failed to download chunk $chunkIndex from route $routeUri: $e');
      }
    }

    return null;
  }
  
  /// Advertise local chunks to a specific peer
  Future<void> _advertiseLocalChunksToPeer(String peerId) async {
    if (webrtcService == null) return;
    
    final chunks = _availableChunks.join(',');
    final message = 'ADVERTISE_CHUNKS:$chunks';
    
    print('📤 Content P2P: Advertising ${_availableChunks.length} chunks to $peerId');
    await webrtcService!.sendDataSafe(peerId, message);
  }

  /// Request chunk from peer (P2P)
  Future<Uint8List?> requestChunkFromPeer(String peerId, int chunkIndex) async {
    if (webrtcService == null) {
      print('⚠️ WebRTC service not available for P2P transfer');
      return null;
    }
    
    try {
      print('📤 Content P2P: Requesting chunk $chunkIndex from peer $peerId');
      
      // Check connection health first
      final isHealthy = await webrtcService!.checkConnectionHealth(peerId);
      if (!isHealthy) {
        print('⚠️ Content P2P: Connection to $peerId is not healthy, skipping P2P request');
        // Try to revive connection or just fail
        return null;
      }
      
      // Check if data channel is ready
      final ready = await webrtcService!.waitForDataChannelOpen(
        peerId, 
        timeout: const Duration(seconds: 5)
      );
      if (!ready) {
        print('⚠️ Content P2P: Data channel not open for peer $peerId');
        return null;
      }

      _requestedChunks.add(chunkIndex);
      
      // Create completer for async response
      final completer = Completer<Uint8List?>();
      _pendingRequests[chunkIndex] = completer;
      
      // Send chunk request via WebRTC data channel
      // Use sendDataSafe for reliability
      final sent = await webrtcService!.sendDataSafe(peerId, 'REQUEST_CHUNK:$chunkIndex');
      if (!sent) {
         print('❌ Content P2P: Failed to send chunk request to $peerId');
         _pendingRequests.remove(chunkIndex);
         _requestedChunks.remove(chunkIndex);
         return null;
      }
      
      // Wait for response with timeout
      final chunk = await completer.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          print('⏱️ Content P2P: Chunk $chunkIndex request timed out');
          _pendingRequests.remove(chunkIndex);
          _requestedChunks.remove(chunkIndex);
          return null;
        },
      );
      
      if (chunk != null) {
        print('✅ Content P2P: Got chunk $chunkIndex from peer (${chunk.length} bytes)');
      }
      
      return chunk;
    } catch (e) {
      print('❌ Content P2P: Chunk request failed: $e');
      _pendingRequests.remove(chunkIndex);
      _requestedChunks.remove(chunkIndex);
      return null;
    }
  }
  
  /// Fetch a specific chunk (Try P2P first, then Server)
  Future<Uint8List?> _fetchChunk(int chunkIndex) async {
    // Check local first
    if (_localChunks.containsKey(chunkIndex)) {
      return _localChunks[chunkIndex];
    }
    
    // Track ongoing download to prevent duplicate work? 
    // For now we allow simple race, or we can use _ongoingDownloads to dedup
    if (_ongoingDownloads.contains(chunkIndex)) {
       // We could wait here, but for now just proceed
    }
    _ongoingDownloads.add(chunkIndex);
    
    try {
      Uint8List? chunk;
      
      // 1. Try P2P
      chunk = await _tryGetChunkFromPeer(chunkIndex);
      
      // 2. Fallback to Server
      if (chunk == null) {
        chunk = await _downloadChunkFromServer(chunkIndex);
      }
      
      if (chunk != null) {
        _storeChunk(chunkIndex, chunk);
      }
      
      return chunk;
    } finally {
      _ongoingDownloads.remove(chunkIndex);
    }
  }

  /// Download next chunk (hybrid: try P2P first, fallback to server)
  Future<void> downloadNextChunk() async {
    if (_isDownloading || _downloadQueue.isEmpty) {
      if (_isDownloading) {
        print('⏳ Content P2P: Already downloading, skipping');
      }
      if (_downloadQueue.isEmpty) {
        print('✅ Content P2P: All chunks downloaded! Queue empty.');
      }
      return;
    }
    
    _isDownloading = true;

    try {
      // P2P PRIORITY STRATEGY:
      // Scan queue for P2P opportunities
      int chunkIndex = -1;
      bool foundP2PChunk = false;

      // Debug: Why are we skipping P2P?
      if (_peerChunks.isEmpty) {
         if (Random().nextInt(20) == 0) { // Log occasionally to avoid spam
           print('🔍 Content P2P: No peers with chunks available (PeerMap: ${_peerChunks.keys.toList()})');
         }
      } else {
         // print('🔍 Content P2P: searching for chunks in ${_peerChunks.length} peers...');
      }

      if (_peerChunks.isNotEmpty) {
        final scanLimit = min(_downloadQueue.length, 50); 
        final queueList = _downloadQueue.toList();
        
        for (int i = 0; i < scanLimit; i++) {
          final potentialChunk = queueList[i];
          for (final entry in _peerChunks.entries) {
            if (entry.value.contains(potentialChunk)) {
              chunkIndex = potentialChunk;
              foundP2PChunk = true;
              // print('🎯 Content P2P: Found match! Peer ${entry.key} has chunk $chunkIndex');
              break;
            }
          }
          if (foundP2PChunk) break;
        }
        
        if (!foundP2PChunk && _downloadQueue.isNotEmpty) {
           // We have peers, but they don't have the chunks we need right now
           // This is normal at start, but good to know
           // print('🔍 Content P2P: Peers connected, but no useful chunks found in scan range');
        }
      }

      if (!foundP2PChunk) {
        chunkIndex = _downloadQueue.removeFirst();
      } else {
        _downloadQueue.remove(chunkIndex);
      }
      
      print('📥 Content P2P: Background downloading chunk $chunkIndex');
      await _fetchChunk(chunkIndex);
      
    } catch (e) {
      print('❌ Content P2P: Background download error: $e');
    } finally {
      _isDownloading = false;
      if (_downloadQueue.isNotEmpty) {
        // Throttle background downloads slightly to allow UI/Player priority
        await Future.delayed(const Duration(milliseconds: 200));
        downloadNextChunk();
      }
    }
  }

  /// Try to get chunk from available peer
  Future<Uint8List?> _tryGetChunkFromPeer(int chunkIndex) async {
    if (webrtcService == null) {
      print('⚠️ Content P2P: WebRTC service null, P2P unavailable');
      return null;
    }
    
    print('👥 Content P2P: Checking ${_peerChunks.length} peers for chunk $chunkIndex');
    
    // Find peers that have this chunk
    final availablePeers = _peerChunks.entries
        .where((entry) => entry.value.contains(chunkIndex))
        .map((entry) => entry.key)
        .toList();

    if (availablePeers.isEmpty) {
      if (_peerChunks.isEmpty) {
        // print('⚠️ Content P2P: No peers available for P2P transfer');
      } else {
        // Debug: Print what chunks peers actually have
        // print('⚠️ Content P2P: Chunk $chunkIndex not found. Peer stats:');
        // for (var entry in _peerChunks.entries) {
        //   print('   - Peer ${entry.key}: ${entry.value.length} chunks');
        // }
      }
      return null;
    }

    // Build candidate list with balancing score
    final candidates = <_PeerCandidate>[];
    for (final peerId in availablePeers) {
      _peerStats.putIfAbsent(peerId, () => _PeerStats());
      final stats = _peerStats[peerId]!;
      final chunksCount = _peerChunks[peerId]?.length ?? 0;
      int rttMs = stats.lastRttMs ?? 200; // default assumed RTT
      // Probe RTT opportunistically (non-blocking)
      webrtcService?.pingPeer(peerId).then((rtt) {
        if (rtt != null) {
          stats.lastRttMs = rtt;
        }
      });
      final failPenalty = (DateTime.now().difference(stats.lastFailureAt ?? DateTime.fromMillisecondsSinceEpoch(0)).inSeconds < 5)
          ? 10
          : 0;
      final score = (chunksCount / 10.0) - (rttMs / 500.0) - (stats.failureCount * 2) - failPenalty;
      candidates.add(_PeerCandidate(peerId: peerId, score: score));
    }

    final mitigationPlan = await _requestFlashCrowdMitigationPlan(chunkIndex);
    if (mitigationPlan != null) {
      final routeType = mitigationPlan['routeType']?.toString().toLowerCase();
      if (routeType == 'dns') {
        final route = mitigationPlan['dnsFallbackRoute']?.toString();
        if (route != null && route.isNotEmpty) {
          _dnsFallbackBaseUrl = route;
        }
      }

      final selectedPeer = mitigationPlan['selectedPeer']?.toString();
      if (selectedPeer != null && selectedPeer.isNotEmpty && selectedPeer != peerId) {
        _peerStats.putIfAbsent(selectedPeer, () => _PeerStats());
        if (!candidates.any((c) => c.peerId == selectedPeer)) {
          candidates.add(_PeerCandidate(peerId: selectedPeer, score: 1000));
        }
      }
    }

    if (candidates.isEmpty) {
      final backendPeer = await _selectPeerFromBackend(chunkIndex);
      if (backendPeer != null) {
        _peerStats.putIfAbsent(backendPeer, () => _PeerStats());
        candidates.add(_PeerCandidate(peerId: backendPeer, score: 0));
        print('🎯 Content P2P: Backend selected peer $backendPeer for chunk $chunkIndex');
      }
    }
    // Sort by score descending
    candidates.sort((a, b) => b.score.compareTo(a.score));
    // Apply round-robin offset for fairness
    if (candidates.isNotEmpty) {
      _rrOffset = (_rrOffset + 1) % candidates.length;
      final rotated = [...candidates.sublist(_rrOffset), ...candidates.sublist(0, _rrOffset)];
      candidates
        ..clear()
        ..addAll(rotated);
    }

    print('🔍 Content P2P: ${candidates.length} candidates for chunk $chunkIndex');

    String? failedPeerId;
    for (final cand in candidates) {
      final peerId = cand.peerId;
      failedPeerId = peerId;
      print('🚀 Content P2P: Requesting chunk $chunkIndex from peer $peerId');
      final chunk = await requestChunkFromPeer(peerId, chunkIndex);
      if (chunk != null) {
        _bytesFromPeers += chunk.length;
        final s = _peerStats[peerId];
        if (s != null) {
          s.successCount += 1;
          s.lastSuccessAt = DateTime.now();
        }
        print('🎉 Got chunk $chunkIndex from peer $peerId (P2P - ${chunk.length} bytes)');
        return chunk;
      } else {
        final s = _peerStats[peerId];
        if (s != null) {
          s.failureCount += 1;
          s.lastFailureAt = DateTime.now();
        }
        print('❌ Content P2P: Request to peer $peerId failed, trying next candidate...');
      }
    }

    final handoff = await _requestHandoffRoute(chunkIndex, failedPeerId: failedPeerId);
    if (handoff != null) {
      final routeType = handoff['routeType']?.toString().toLowerCase();
      if (routeType == 'p2p') {
        final handoffPeer = handoff['peerId']?.toString();
        if (handoffPeer != null && handoffPeer.isNotEmpty && handoffPeer != this.peerId) {
          print('🔁 Content P2P: Handoff route selected peer $handoffPeer for chunk $chunkIndex');
          final chunk = await requestChunkFromPeer(handoffPeer, chunkIndex);
          if (chunk != null) {
            _bytesFromPeers += chunk.length;
            return chunk;
          }
        }
      } else if (routeType == 'dns') {
        final dnsRoute = handoff['dnsRoute']?.toString();
        if (dnsRoute != null && dnsRoute.isNotEmpty) {
          _dnsFallbackBaseUrl = dnsRoute;
          print('🌐 Content P2P: DNS fallback route activated: $_dnsFallbackBaseUrl');
        }
      }
    }
    
    return null;
  }
  
  /// Store received chunk
  void _storeChunk(int chunkIndex, Uint8List data) {
    _localChunks[chunkIndex] = data;
    _availableChunks.add(chunkIndex);
    _requestedChunks.remove(chunkIndex);
    
    final progress = (_availableChunks.length / totalChunks * 100);
    onDownloadProgress?.call(progress);
    onChunkReceived?.call(chunkIndex, data);
    
    _updateStats();
    
    print('💾 Stored chunk $chunkIndex ($_availableChunks.length/$totalChunks downloaded)');
    
    // Notify callback so tracker can advertise to peers
    _notifyChunkStored(chunkIndex);
  }
  
  // Callback for when chunk is stored
  Function()? onChunkStored;
  
  void _notifyChunkStored(int chunkIndex) {
    onChunkStored?.call();
  }
  
  /// Update peer chunk availability
  void updatePeerChunks(String peerId, Set<int> chunks) {
    _peerChunks[peerId] = chunks;
    _peerStats.putIfAbsent(peerId, () => _PeerStats());
    onPeerChunksUpdated?.call(peerId, chunks);
    _syncLoadBalancerCapacity();
    
    print('📊 Peer $peerId has ${chunks.length} chunks available');
  }
  
  /// Remove peer when they disconnect
  void removePeer(String peerId) {
    _peerChunks.remove(peerId);
    _peerStats.remove(peerId);
    _syncLoadBalancerCapacity(force: true);
    print('❌ Removed peer $peerId from chunk tracker');
  }
  
  /// Get chunk data (for sharing with other peers)
  Uint8List? getChunk(int chunkIndex) {
    return _localChunks[chunkIndex];
  }
  
  /// Get available chunks (for advertising to peers)
  Set<int> getAvailableChunks() {
    return Set.from(_availableChunks);
  }
  
  /// Check if we have a specific chunk
  bool hasChunk(int chunkIndex) {
    return _availableChunks.contains(chunkIndex);
  }
  
  /// Get download statistics
  void _updateStats() {
    final totalBytes = _bytesFromPeers + _bytesFromServer;
    _p2pRatio = totalBytes > 0 ? (_bytesFromPeers / totalBytes * 100) : 0.0;
    
    // Debug log for stats
    if (_bytesFromPeers > 0 || _bytesFromServer > 0) {
      print('📊 STATS: Peers: ${_bytesFromPeers}B, Server: ${_bytesFromServer}B, Ratio: ${_p2pRatio.toStringAsFixed(1)}%');
    }

    final stats = {
      'totalChunks': totalChunks,
      'downloadedChunks': _availableChunks.length,
      'progress': (_availableChunks.length / totalChunks * 100),
      'bytesFromPeers': _bytesFromPeers,
      'bytesFromServer': _bytesFromServer,
      'p2pRatio': _p2pRatio,
      'activePeers': _peerChunks.length,
    };
    
    onStatsUpdate?.call(stats);
    _syncLoadBalancerCapacity();
    _recordFlashCrowdTrafficSample();
  }
  
  /// Get P2P statistics
  Map<String, dynamic> getStats() {
    return {
      'totalChunks': totalChunks,
      'downloadedChunks': _availableChunks.length,
      'progress': (_availableChunks.length / totalChunks * 100),
      'bytesFromPeers': _bytesFromPeers,
      'bytesFromServer': _bytesFromServer,
      'p2pRatio': _p2pRatio,
      'activePeers': _peerChunks.length,
      'serverLoadReduction': '${_p2pRatio.toStringAsFixed(1)}%',
      'peerChunksDebug': _peerChunks.values.map((s) => s.length).join(','),
    };
  }
  
  /// Start local HTTP server for streaming
  Future<void> startLocalServer() async {
    try {
      _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      print('🚀 Content P2P: Local server started on port ${_server!.port}');
      print('🔗 Local URL: $localUrl');
      _server!.listen(_handleRequest);
    } catch (e) {
      print('❌ Content P2P: Failed to start local server: $e');
    }
  }

  /// Handle incoming HTTP requests
  Future<void> _handleRequest(HttpRequest request) async {
    // CORS
    request.response.headers.add('Access-Control-Allow-Origin', '*');
    
    if (request.uri.path != '/video') {
      request.response.statusCode = HttpStatus.notFound;
      request.response.close();
      return;
    }

    // Determine file length
    final fileLength = _contentLength > 0 ? _contentLength : (totalChunks * chunkSize);

    // Range parsing
    final rangeHeader = request.headers.value(HttpHeaders.rangeHeader);
    int start = 0;
    int end = fileLength - 1;

    if (rangeHeader != null) {
      try {
        final range = rangeHeader.replaceFirst('bytes=', '').split('-');
        start = int.parse(range[0]);
        if (range.length > 1 && range[1].isNotEmpty) {
          end = int.parse(range[1]);
        }
      } catch (e) {
        // Fallback to default
      }
    }
    
    // Validate range
    if (start >= fileLength) {
       request.response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
       request.response.close();
       return;
    }
    if (end >= fileLength) end = fileLength - 1;

    request.response.statusCode = HttpStatus.partialContent;
    request.response.headers.add(HttpHeaders.contentRangeHeader, 'bytes $start-$end/$fileLength');
    request.response.headers.add(HttpHeaders.contentLengthHeader, (end - start + 1).toString());
    request.response.headers.add(HttpHeaders.contentTypeHeader, 'video/mp4');
    request.response.headers.add(HttpHeaders.acceptRangesHeader, 'bytes');

    // Calculate chunks needed
    final startChunk = start ~/ chunkSize;
    final endChunk = end ~/ chunkSize;

    try {
      for (int i = startChunk; i <= endChunk; i++) {
        // Fetch chunk (P2P -> Server)
        // This is where we ENFORCE P2P if available
        Uint8List? chunkData = await _fetchChunk(i);
        
        if (chunkData == null) {
          // If we fail to get chunk, we can't continue stream
          print('❌ Content P2P: Failed to serve chunk $i');
          break; 
        }

        // Calculate slice for this chunk
        int chunkStart = i * chunkSize;
        // int chunkEnd = chunkStart + chunkData.length;
        
        // Intersection with requested range
        int writeStart = max(start, chunkStart);
        int writeEnd = min(end + 1, chunkStart + chunkData.length);
        
        if (writeStart < writeEnd) {
           int offset = writeStart - chunkStart;
           int length = writeEnd - writeStart;
           request.response.add(chunkData.sublist(offset, offset + length));
        }
        
        await request.response.flush();
      }
    } catch (e) {
      print('❌ Content P2P: Stream error: $e');
    } finally {
      await request.response.close();
    }
  }

  /// Dispose resources
  void dispose() {
    _unregisterFromLoadBalancer();
    _server?.close(force: true);
    _localChunks.clear();
    _availableChunks.clear();
    _requestedChunks.clear();
    _peerChunks.clear();
    _downloadQueue.clear();
  }

}

class _PeerStats {
  int successCount = 0;
  int failureCount = 0;
  DateTime? lastSuccessAt;
  DateTime? lastFailureAt;
  int? lastRttMs;
}

class _PeerCandidate {
  final String peerId;
  final double score;
  _PeerCandidate({required this.peerId, required this.score});
}
