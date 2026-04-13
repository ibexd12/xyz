import 'dart:async';
import 'dart:typed_data';
import 'dart:collection';
import 'package:http/http.dart' as http;
import 'webrtc_service.dart';

/// P2P Chunk Manager
/// Manages video chunk distribution between peers (BitTorrent-style)
/// Implements Module 6.3: P2P Streaming with chunk sharing
/// Integrates Module 6.14: Peer Log Manager for activity tracking
class P2PChunkManager {
  final String videoUrl;
  final String roomId;
  final bool isHost;
  final WebRTCService? webrtcService;
  
  // Chunk configuration
  static const int chunkSize = 256 * 1024; // 256KB per chunk
  int totalChunks = 0;
  
  // Chunk storage
  final Map<int, Uint8List> _localChunks = {};
  final Set<int> _availableChunks = {};
  final Set<int> _requestedChunks = {};
  
  // Chunk request tracking
  final Map<int, Completer<Uint8List?>> _pendingRequests = {};
  
  // Peer tracking (Module 6.14: Peer Log Manager)
  final Map<String, Set<int>> _peerChunks = {}; // Which peer has which chunks
  final Map<String, int> _peerBytesTransferred = {}; // Track bytes per peer for logging
  final Map<String, DateTime> _peerConnectTimes = {}; // Track connection times for logging
  
  // Download queue
  final Queue<int> _downloadQueue = Queue<int>();
  bool _isDownloading = false;
  
  // Statistics
  int _bytesFromPeers = 0;
  int _bytesFromServer = 0;
  double _p2pRatio = 0.0;
  
  // Callbacks
  Function(int chunkIndex, Uint8List data)? onChunkReceived;
  Function(double progress)? onDownloadProgress;
  Function(Map<String, dynamic> stats)? onStatsUpdate;
  Function(String peerId, Set<int> chunks)? onPeerChunksUpdated;
  
  // Module 6.14: Peer logging callbacks for persistent storage
  Function(String peerId, String peerName, String? ipAddress)? onPeerLogged;
  Function(String fromPeerId, String toPeerId, int chunkIndex, int chunkSize, int durationMs)? onChunkTransferLogged;
  
  P2PChunkManager({
    required this.videoUrl,
    required this.roomId,
    required this.isHost,
    this.webrtcService,
  });
  
  /// Initialize chunk manager
  Future<void> initialize() async {
    try {
      print('📦 Chunk Manager: Initializing for ${isHost ? "HOST" : "MEMBER"}');
      
      // Setup WebRTC callbacks
      _setupWebRTCCallbacks();
      
      // Get video file size to calculate total chunks
      final response = await http.head(Uri.parse(videoUrl));
      final contentLength = int.parse(response.headers['content-length'] ?? '0');
      
      totalChunks = (contentLength / chunkSize).ceil();
      print('📦 Total chunks: $totalChunks (${(contentLength / 1024 / 1024).toStringAsFixed(2)} MB)');
      
      if (isHost) {
        // Host: Pre-download all chunks
        await _downloadAllChunksFromServer();
      } else {
        // Member: Download on-demand with P2P assistance
        _setupChunkDownloadQueue();
      }
      
      print('✅ Chunk Manager initialized');
    } catch (e) {
      print('❌ Chunk Manager initialization failed: $e');
      rethrow;
    }
  }
  
  /// Setup WebRTC callbacks for chunk transfer
  void _setupWebRTCCallbacks() {
    if (webrtcService == null) {
      print('⚠️ Chunk Manager: WebRTC service is null, P2P disabled');
      return;
    }
    
    print('📡 Chunk Manager: Setting up WebRTC callbacks for ${isHost ? "HOST" : "MEMBER"}');
    
    if (isHost) {
      // Host: Listen for chunk requests and send chunks
      print('🔧 HOST: Registering onChunkRequested callback...');
      webrtcService!.onChunkRequested = (chunkIndex) async {
        print('\n╔══════════════════════════════════════════════════════════════════════╗');
        print('║  📥 HOST: CHUNK REQUEST CALLBACK TRIGGERED FOR CHUNK $chunkIndex');
        print('╚══════════════════════════════════════════════════════════════════════╝\n');
        
        final chunk = getChunk(chunkIndex);
        if (chunk != null) {
          print('📤 HOST: Found chunk $chunkIndex (${chunk.length} bytes) - sending now...');
          await webrtcService!.sendChunk(chunkIndex, chunk);
          print('✅ HOST: Successfully sent chunk $chunkIndex to member');
        } else {
          print('⚠️ HOST: Chunk $chunkIndex not available yet');
        }
      };
      print('✅ HOST: Chunk request callback registered');
      print('🔍 HOST: Verifying callback is set: ${webrtcService!.onChunkRequested != null}');
    } else {
      // Member: Receive chunks from host
      print('🔧 MEMBER: Registering onChunkReceived callback...');
      webrtcService!.onChunkReceived = (chunkIndex, data) {
        print('📥 MEMBER: onChunkReceived callback triggered for chunk $chunkIndex');
        _handlePeerChunk(chunkIndex, data);
      };
      print('✅ MEMBER: Chunk received callback registered');
      print('🔍 MEMBER: Verifying callback is set: ${webrtcService!.onChunkReceived != null}');
    }
  }
  
  /// Handle chunk received from peer
  void _handlePeerChunk(int chunkIndex, Uint8List data) {
    print('📥 MEMBER: Received chunk $chunkIndex from peer (${data.length} bytes)');
    
    // Complete pending request if exists
    if (_pendingRequests.containsKey(chunkIndex)) {
      _pendingRequests[chunkIndex]!.complete(data);
      _pendingRequests.remove(chunkIndex);
    }
    
    // Store chunk
    _bytesFromPeers += data.length;
    _storeChunk(chunkIndex, data);
  }
  
  /// Host: Download all chunks from server
  Future<void> _downloadAllChunksFromServer() async {
    print('📥 HOST: Downloading all chunks from server...');
    
    for (int i = 0; i < totalChunks; i++) {
      final chunk = await _downloadChunkFromServer(i);
      if (chunk != null) {
        _localChunks[i] = chunk;
        _availableChunks.add(i);
        
        final progress = ((i + 1) / totalChunks * 100);
        onDownloadProgress?.call(progress);
        
        print('📦 Downloaded chunk $i/${totalChunks} (${progress.toStringAsFixed(1)}%)');
      }
    }
    
    print('✅ HOST: All chunks downloaded - ready to share with peers');
    _updateStats();
  }
  
  /// Download specific chunk from server
  Future<Uint8List?> _downloadChunkFromServer(int chunkIndex) async {
    try {
      final start = chunkIndex * chunkSize;
      final end = ((chunkIndex + 1) * chunkSize) - 1;
      
      final response = await http.get(
        Uri.parse(videoUrl),
        headers: {'Range': 'bytes=$start-$end'},
      );
      
      if (response.statusCode == 206 || response.statusCode == 200) {
        _bytesFromServer += response.bodyBytes.length;
        return response.bodyBytes;
      }
      
      return null;
    } catch (e) {
      print('❌ Failed to download chunk $chunkIndex from server: $e');
      return null;
    }
  }
  
  /// Member: Setup download queue for hybrid P2P + Server downloading
  void _setupChunkDownloadQueue() {
    // Add all chunks to download queue
    for (int i = 0; i < totalChunks; i++) {
      _downloadQueue.add(i);
    }
    
    print('📦 MEMBER: Download queue ready with $totalChunks chunks');
  }
  
  /// Request chunk from peer (P2P)
  Future<Uint8List?> requestChunkFromPeer(String peerId, int chunkIndex) async {
    if (webrtcService == null) {
      print('⚠️ WebRTC service not available for P2P transfer');
      return null;
    }
    
    try {
      print('📤 MEMBER: Requesting chunk $chunkIndex from $peerId via WebRTC');
      
      // Ensure data channel is ready before registering a pending request
      final ready = await webrtcService!.waitForDataChannelOpen(timeout: const Duration(seconds: 3));
      if (!ready) {
        print('⚠️ MEMBER: Data channel not open; skipping P2P for chunk $chunkIndex');
        return null;
      }

      _requestedChunks.add(chunkIndex);
      
      // Create completer for async response
      final completer = Completer<Uint8List?>();
      _pendingRequests[chunkIndex] = completer;
      print('📝 MEMBER: Registered pending request for chunk $chunkIndex');
      
      // Send chunk request via WebRTC data channel
      print('📡 MEMBER: Calling webrtcService.requestChunk($chunkIndex)');
      await webrtcService!.requestChunk(chunkIndex);
      print('✅ MEMBER: Request sent via data channel');
      
      // Wait for response with timeout (5 seconds)
      final chunk = await completer.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          print('⏱️ MEMBER: Chunk $chunkIndex request timed out (no response after 5s)');
          _pendingRequests.remove(chunkIndex);
          _requestedChunks.remove(chunkIndex);
          return null;
        },
      );
      
      if (chunk != null) {
        print('✅ MEMBER: Got chunk $chunkIndex from peer (P2P - ${chunk.length} bytes)');
      } else {
        print('❌ MEMBER: Failed to get chunk $chunkIndex from peer');
      }
      
      return chunk;
    } catch (e) {
      print('❌ MEMBER: P2P chunk request failed: $e');
      _pendingRequests.remove(chunkIndex);
      _requestedChunks.remove(chunkIndex);
      return null;
    }
  }
  
  /// Download next chunk (hybrid: try P2P first, fallback to server)
  Future<void> downloadNextChunk() async {
    if (_isDownloading || _downloadQueue.isEmpty) return;
    
    _isDownloading = true;
    final chunkIndex = _downloadQueue.removeFirst();
    
    // Try to get from peer first
    Uint8List? chunk = await _tryGetChunkFromPeer(chunkIndex);
    
    // Fallback to server if P2P fails
    if (chunk == null) {
      print('⬇️ Chunk $chunkIndex: Falling back to server');
      chunk = await _downloadChunkFromServer(chunkIndex);
    }
    
    if (chunk != null) {
      _storeChunk(chunkIndex, chunk);
    }
    
    _isDownloading = false;
    
    // Continue downloading
    if (_downloadQueue.isNotEmpty) {
      downloadNextChunk();
    }
  }
  
  /// Try to get chunk from available peer
  Future<Uint8List?> _tryGetChunkFromPeer(int chunkIndex) async {
    // If no WebRTC service, can't do P2P
    if (webrtcService == null) return null;
    
    // For members: Assume host has all chunks and try to get from host
    // In a full implementation, the host would broadcast their chunk availability
    if (!isHost) {
      print('📤 MEMBER: Trying to get chunk $chunkIndex from host via P2P');
      final chunk = await requestChunkFromPeer('host', chunkIndex);
      if (chunk != null) {
        _bytesFromPeers += chunk.length;
        print('✅ Got chunk $chunkIndex from host (P2P)');
        return chunk;
      }
    }
    
    // Alternative: Check _peerChunks map for peers that have this chunk
    for (final entry in _peerChunks.entries) {
      if (entry.value.contains(chunkIndex)) {
        final chunk = await requestChunkFromPeer(entry.key, chunkIndex);
        if (chunk != null) {
          _bytesFromPeers += chunk.length;
          print('✅ Got chunk $chunkIndex from peer ${entry.key} (P2P)');
          return chunk;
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
    
    print('💾 Stored chunk $chunkIndex (${_availableChunks.length}/$totalChunks downloaded)');
  }
  
  /// Update peer chunk availability (Module 6.14: Peer Log Manager)
  void updatePeerChunks(String peerId, Set<int> chunks) {
    _peerChunks[peerId] = chunks;
    onPeerChunksUpdated?.call(peerId, chunks);
    
    print('📊 Peer $peerId has ${chunks.length} chunks available');
  }
  
  /// Register peer connection (Module 6.14: Peer Logging)
  void registerPeerConnection(String peerId, String peerName, String? ipAddress) {
    _peerConnectTimes[peerId] = DateTime.now();
    _peerBytesTransferred[peerId] = 0;
    
    // Call logging callback to persist peer connection
    onPeerLogged?.call(peerId, peerName, ipAddress);
    
    print('🔗 [P2P LOG] Peer connected: $peerId ($peerName) from $ipAddress');
  }
  
  /// Log chunk transfer between peers (Module 6.14: Peer Logging)
  void logChunkTransfer(String fromPeerId, String toPeerId, int chunkIndex, int chunkSize, int durationMs) {
    // Update transfer statistics
    _peerBytesTransferred[fromPeerId] = (_peerBytesTransferred[fromPeerId] ?? 0) + chunkSize;
    _bytesFromPeers += chunkSize;
    
    // Call logging callback to persist transfer
    onChunkTransferLogged?.call(fromPeerId, toPeerId, chunkIndex, chunkSize, durationMs);
    
    print('📦 [P2P LOG] Chunk transfer: $fromPeerId → $toPeerId, Index: $chunkIndex, Size: ${chunkSize ~/ 1024}KB, Duration: ${durationMs}ms');
  }
  
  /// Remove peer when they disconnect
  void removePeer(String peerId) {
    _peerChunks.remove(peerId);
    
    // Log final statistics
    if (_peerBytesTransferred.containsKey(peerId)) {
      final totalBytes = _peerBytesTransferred[peerId] ?? 0;
      final connectionDuration = _peerConnectTimes[peerId] != null
          ? DateTime.now().difference(_peerConnectTimes[peerId]!).inSeconds
          : 0;
      print('🔌 [P2P LOG] Peer disconnected: $peerId (${totalBytes ~/ 1024}KB transferred in ${connectionDuration}s)');
    }
    
    _peerBytesTransferred.remove(peerId);
    _peerConnectTimes.remove(peerId);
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
  }
  
  /// Get P2P statistics (Module 6.4: Load Balancing via P2P)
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
    };
  }
  
  /// Dispose resources
  void dispose() {
    _localChunks.clear();
    _availableChunks.clear();
    _requestedChunks.clear();
    _peerChunks.clear();
    _downloadQueue.clear();
  }
}
