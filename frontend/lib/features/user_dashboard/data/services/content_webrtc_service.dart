import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'content_hub_service.dart';

/// WebRTC service for content-based P2P (NOT room-based)
/// Used for sharing video content between peers watching the same video
/// No synchronization - each peer watches independently
/// Integrated with ContentHubService for load balancing and server fallback
class ContentWebRTCService {
  final ContentHubService? hubService;
  
  // WebRTC peer connections (peerId -> connection)
  final Map<String, RTCPeerConnection> _peerConnections = {};
  
  // Data channels for chunk transfer (peerId -> channel)
  final Map<String, RTCDataChannel> _dataChannels = {};
  
  // Connection states (peerId -> state)
  final Map<String, RTCIceConnectionState> _connectionStates = {};
  
  // Pending ICE candidates (peerId -> list of candidate strings)
  final Map<String, List<String>> _pendingCandidates = {};
  
  // Backoff policy from server (default values if not retrieved)
  int _backoffInitialMs = 200;
  double _backoffMultiplier = 2.0;
  int _backoffMaxMs = 3200;
  int _backoffMaxRetries = 5;
  
  // Callbacks
  Function(String peerId, RTCIceConnectionState state)? onConnectionStateChanged;
  Function(String peerId, String data)? onDataReceived;
  Function(String peerId, String candidate)? onIceCandidate;
  Function(String error)? onError;
  
  // Chunk transfer callbacks
  Function(String peerId, int chunkIndex)? onChunkRequested;
  Function(String peerId, int chunkIndex, dynamic data)? onChunkReceived;
  final Map<String, Completer<int?>> _pendingPings = {};
  
  ContentWebRTCService({this.hubService});
  
  /// Initialize and get backoff policy from server
  Future<void> initialize() async {
    if (hubService != null && hubService!.isConnected) {
      try {
        print('⏱️ Content WebRTC: Fetching backoff policy from server...');
        final policy = await hubService!.getBackoffPolicy();
        
        if (policy != null) {
          _backoffInitialMs = policy['initialMs'] ?? 500;
          _backoffMultiplier = (policy['multiplier'] ?? 2.0).toDouble();
          _backoffMaxMs = policy['maxMs'] ?? 8000;
          _backoffMaxRetries = policy['maxRetries'] ?? 5;
          
          print('✅ Content WebRTC: Backoff policy loaded - InitialMs: $_backoffInitialMs, Multiplier: $_backoffMultiplier, MaxMs: $_backoffMaxMs, MaxRetries: $_backoffMaxRetries');
        } else {
          print('⚠️ Content WebRTC: Using default backoff policy');
        }
      } catch (e) {
        print('❌ Content WebRTC: Failed to fetch backoff policy: $e');
        print('⚠️ Content WebRTC: Using default backoff policy');
      }
    }
  }
  final Map<String, DateTime> _pingSentAt = {};
  static const int _maxFrameSize = 32 * 1024;
  final Map<String, Map<int, _ChunkAssembly>> _rxAssemblies = {};
  
  // Configuration
  final Map<String, dynamic> _configuration = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
      {'urls': 'stun:stun2.l.google.com:19302'},
      {'urls': 'stun:stun3.l.google.com:19302'},
      {'urls': 'stun:stun4.l.google.com:19302'},
    ],
    'sdpSemantics': 'unified-plan',
    'encodedInsertableStreams': false,
  };

  String _timestamp() => DateTime.now().toIso8601String();

  /// Initialize peer connection with another peer
  Future<RTCPeerConnection> initializePeerConnection(String peerId) async {
    try {
      print('${_timestamp()} 📹 Content WebRTC: Initializing connection with peer $peerId');
      
      // Create peer connection
      final pc = await createPeerConnection(_configuration);
      _peerConnections[peerId] = pc;

      // Create negotiated data channel (ID: 1)
      // This ensures channel is ready on both sides without negotiation delay
      final dcInit = RTCDataChannelInit()
        ..negotiated = true
        ..id = 1;
      
      // LOGIC: Using negotiated channel means both sides create it with same ID
      print('${_timestamp()} 📹 Content WebRTC: Creating negotiated data channel "content_chunks" (id: 1) for $peerId');
      final dataChannel = await pc.createDataChannel('content_chunks', dcInit);
      _setupDataChannel(peerId, dataChannel);
      
      // Set up connection state listener
      pc.onIceConnectionState = (state) {
        print('${_timestamp()} 📹 Content WebRTC: Connection state with $peerId: $state');
        _connectionStates[peerId] = state;
        onConnectionStateChanged?.call(peerId, state);
        
        // Handle disconnection
        if (state == RTCIceConnectionState.RTCIceConnectionStateFailed ||
            state == RTCIceConnectionState.RTCIceConnectionStateDisconnected) {
          _handleDisconnection(peerId);
        }
      };
      
      pc.onIceGatheringState = (state) {
        print('${_timestamp()} 📹 Content WebRTC: ICE Gathering state with $peerId: $state');
      };

      pc.onSignalingState = (state) {
        print('${_timestamp()} 📹 Content WebRTC: Signaling state with $peerId: $state');
      };

      // Set up ICE candidate listener
      pc.onIceCandidate = (candidate) {
        print('${_timestamp()} 📹 Content WebRTC: Generated ICE candidate for $peerId: ${candidate.candidate}');
        final candidateString = '${candidate.candidate}|${candidate.sdpMid}|${candidate.sdpMLineIndex}';
        onIceCandidate?.call(peerId, candidateString);
      };
      
      // Process pending ICE candidates
      final pending = _pendingCandidates[peerId];
      if (pending != null && pending.isNotEmpty) {
        print('${_timestamp()} 📹 Content WebRTC: Processing ${pending.length} pending ICE candidates for $peerId');
        for (final candidate in pending) {
          await addICECandidate(peerId, candidate);
        }
        _pendingCandidates.remove(peerId);
      }
      
      return pc;
    } catch (e) {
      print('${_timestamp()} ❌ Content WebRTC: Failed to initialize peer connection: $e');
      onError?.call('Failed to initialize peer connection: $e');
      rethrow;
    }
  }

  /// Create offer to connect to peer
  Future<String> createOffer(String peerId) async {
    try {
      final pc = _peerConnections[peerId];
      if (pc == null) {
        throw Exception('Peer connection not found for $peerId');
      }
      
      // Data channel is already created in initializePeerConnection (negotiated)
      
      // Create offer
      final offer = await pc.createOffer();
      await pc.setLocalDescription(offer);
      
      print('${_timestamp()} 📹 Content WebRTC: Created offer for peer $peerId');
      return offer.sdp ?? '';
    } catch (e) {
      print('${_timestamp()} ❌ Content WebRTC: Failed to create offer: $e');
      onError?.call('Failed to create offer: $e');
      rethrow;
    }
  }

  /// Handle offer from peer and create answer
  Future<String> handleOffer(String peerId, String offerSdp) async {
    try {
      final pc = _peerConnections[peerId];
      if (pc == null) {
        throw Exception('Peer connection not found for $peerId');
      }
      
      // Set remote description
      await pc.setRemoteDescription(
        RTCSessionDescription(offerSdp, 'offer'),
      );
      
      // Create answer
      final answer = await pc.createAnswer();
      await pc.setLocalDescription(answer);
      
      print('${_timestamp()} 📹 Content WebRTC: Created answer for peer $peerId');
      return answer.sdp ?? '';
    } catch (e) {
      print('${_timestamp()} ❌ Content WebRTC: Failed to handle offer: $e');
      onError?.call('Failed to handle offer: $e');
      rethrow;
    }
  }

  /// Handle answer from peer
  Future<void> handleAnswer(String peerId, String answerSdp) async {
    try {
      final pc = _peerConnections[peerId];
      if (pc == null) {
        throw Exception('Peer connection not found for $peerId');
      }
      
      await pc.setRemoteDescription(
        RTCSessionDescription(answerSdp, 'answer'),
      );
      
      print('${_timestamp()} 📹 Content WebRTC: Handled answer from peer $peerId');
    } catch (e) {
      print('${_timestamp()} ❌ Content WebRTC: Failed to handle answer: $e');
      onError?.call('Failed to handle answer: $e');
      rethrow;
    }
  }

  /// Add ICE candidate
  Future<void> addICECandidate(String peerId, String candidateString) async {
    try {
      final pc = _peerConnections[peerId];
      if (pc == null) {
        print('${_timestamp()} ⚠️ Content WebRTC: Peer connection not found for $peerId. Queuing candidate.');
        _pendingCandidates.putIfAbsent(peerId, () => []).add(candidateString);
        return;
      }
      
      final parts = candidateString.split('|');
      if (parts.length != 3) {
        print('${_timestamp()} ⚠️ Content WebRTC: Invalid candidate format');
        return;
      }
      
      final candidate = RTCIceCandidate(
        parts[0], // candidate
        parts[1], // sdpMid
        int.parse(parts[2]), // sdpMLineIndex
      );
      
      await pc.addCandidate(candidate);
      print('${_timestamp()} 📹 Content WebRTC: Added remote ICE candidate from $peerId');
    } catch (e) {
      print('${_timestamp()} ❌ Content WebRTC: Failed to add ICE candidate: $e');
    }
  }

  /// Send data to peer via data channel
  Future<void> sendData(String peerId, String data) async {
    try {
      final channel = _dataChannels[peerId];
      if (channel == null) {
        print('${_timestamp()} ⚠️ Content WebRTC: Data channel not found for $peerId');
        return;
      }
      
      if (channel.state == RTCDataChannelState.RTCDataChannelOpen) {
        await channel.send(RTCDataChannelMessage(data));
      } else {
        print('${_timestamp()} ⚠️ Content WebRTC: Data channel not open for $peerId (state: ${channel.state})');
      }
    } catch (e) {
      print('${_timestamp()} ❌ Content WebRTC: Failed to send data: $e');
    }
  }

  /// Retry sending data with exponential backoff if channel is not ready (using server policy)
  Future<bool> sendDataSafe(String peerId, String data, {String? videoId, int? chunkIndex}) async {
    int attempt = 0;
    int delayMs = _backoffInitialMs;
    
    while (attempt < _backoffMaxRetries) {
      final channel = _dataChannels[peerId];
      if (channel != null && channel.state == RTCDataChannelState.RTCDataChannelOpen) {
        try {
          await channel.send(RTCDataChannelMessage(data));
          return true;
        } catch (e) {
          print('${_timestamp()} ⚠️ Content WebRTC: Send failed (attempt ${attempt+1}): $e');
        }
      } else {
         print('${_timestamp()} ⏳ Content WebRTC: Channel not ready for $peerId (attempt ${attempt+1}), waiting ${delayMs}ms');
      }
      
      // Notify hub about retry
      if (videoId != null && chunkIndex != null && hubService != null) {
        await hubService!.notifyRetry(videoId, chunkIndex, attempt + 1);
      }
      
      await Future.delayed(Duration(milliseconds: delayMs));
      
      // Calculate next backoff with server policy
      delayMs = (delayMs * _backoffMultiplier).toInt();
      if (delayMs > _backoffMaxMs) {
        delayMs = _backoffMaxMs;
      }
      
      attempt++;
    }
    
    // Notify hub that retries exhausted
    if (videoId != null && chunkIndex != null && hubService != null) {
      await hubService!.notifyRetryExhausted(videoId, chunkIndex, attempt);
    }
    
    print('${_timestamp()} ❌ Content WebRTC: Failed to send data after $_backoffMaxRetries attempts');
    return false;
  }

  /// Set up data channel
  void _setupDataChannel(String peerId, RTCDataChannel channel) {
    _dataChannels[peerId] = channel;
    print('${_timestamp()} 📹 Content WebRTC: Setting up data channel for $peerId (Initial State: ${channel.state})');
    
    channel.onMessage = (message) {
      try {
        if (message.isBinary) {
          // Binary message - framed chunk data
          // Header: [chunkIndex: int32][totalFrames: int16][seq: int16][payload]
          final binary = message.binary;
          if (binary.length >= 8) {
            final header = ByteData.sublistView(binary, 0, 8);
            final chunkIndex = header.getInt32(0, Endian.big);
            final totalFrames = header.getInt16(4, Endian.big);
            final seq = header.getInt16(6, Endian.big);
            final payload = binary.sublist(8);
            if (totalFrames <= 1) {
              onChunkReceived?.call(peerId, chunkIndex, payload);
            } else {
              final peerMap = _rxAssemblies.putIfAbsent(peerId, () => {});
              final asm = peerMap.putIfAbsent(chunkIndex, () => _ChunkAssembly(totalFrames));
              asm.addFrame(seq, payload);
              if (asm.isComplete) {
                final data = asm.combine();
                peerMap.remove(chunkIndex);
                onChunkReceived?.call(peerId, chunkIndex, data);
              }
            }
          }
        } else {
            // Text message - this is a request or other control message
            final text = message.text;
            print('${_timestamp()} 📥 Content WebRTC: Received text from $peerId: $text');
          
          if (text.startsWith('REQUEST_CHUNK:')) {
            final chunkIndex = int.parse(text.split(':')[1]);
            onChunkRequested?.call(peerId, chunkIndex);
          } else if (text == 'PING') {
            print('${_timestamp()} 🏓 Content WebRTC: Received PING from $peerId, sending PONG');
            sendData(peerId, 'PONG');
          } else if (text == 'PONG') {
            print('${_timestamp()} 🏓 Content WebRTC: Received PONG from $peerId');
            onDataReceived?.call(peerId, text);
            if (_pendingPings.containsKey(peerId) && _pingSentAt.containsKey(peerId)) {
              final start = _pingSentAt[peerId]!;
              final rtt = DateTime.now().difference(start).inMilliseconds;
              _pingSentAt.remove(peerId);
              _pendingPings.remove(peerId)!.complete(rtt);
            }
          } else if (text == 'HELLO') {
            print('${_timestamp()} 🤝 Content WebRTC: Received handshake HELLO from $peerId');
            // Reply with advertisement or just ack?
          } else {
            onDataReceived?.call(peerId, text);
          }
        }
      } catch (e) {
        print('${_timestamp()} ❌ Content WebRTC: Error processing message from $peerId: $e');
      }
    };
    
    channel.onDataChannelState = (state) {
      print('${_timestamp()} 📹 Content WebRTC: Data channel state with $peerId changed to: $state');
      // If channel opens, we should log it prominently
      if (state == RTCDataChannelState.RTCDataChannelOpen) {
         print('${_timestamp()} ✅✅✅ DATA CHANNEL OPENED CONFIRMED for $peerId');
         // Send handshake
         sendData(peerId, 'HELLO');
      }
    };
  }
  
  /// Request chunk from peer
  Future<void> requestChunk(String peerId, int chunkIndex) async {
    await sendData(peerId, 'REQUEST_CHUNK:$chunkIndex');
  }
  
  /// Send chunk to peer
  Future<void> sendChunk(String peerId, int chunkIndex, dynamic data) async {
    try {
      final channel = _dataChannels[peerId];
      if (channel == null || channel.state != RTCDataChannelState.RTCDataChannelOpen) {
        print('${_timestamp()} ⚠️ Content WebRTC: Cannot send chunk - channel not ready');
        return;
      }
      final Uint8List rawData = data is Uint8List ? data : Uint8List.fromList(data);
      final totalFrames = (rawData.length / _maxFrameSize).ceil();
      for (int seq = 0; seq < totalFrames; seq++) {
        final start = seq * _maxFrameSize;
        final end = start + _maxFrameSize;
        final payload = rawData.sublist(start, end > rawData.length ? rawData.length : end);
        final totalLength = 8 + payload.length;
        final ByteData header = ByteData(8);
        header.setInt32(0, chunkIndex, Endian.big);
        header.setInt16(4, totalFrames, Endian.big);
        header.setInt16(6, seq, Endian.big);
        final frame = Uint8List(totalLength);
        final view = frame.buffer.asUint8List();
        view.setRange(0, 8, header.buffer.asUint8List());
        view.setRange(8, totalLength, payload);
        await channel.send(RTCDataChannelMessage.fromBinary(view));
      }
      print('${_timestamp()} ✅ Content WebRTC: Sent chunk $chunkIndex to peer $peerId in $totalFrames frames (${rawData.length} bytes)');
    } catch (e) {
      print('${_timestamp()} ❌ Content WebRTC: Failed to send chunk: $e');
    }
  }
  
  /// Wait for data channel to open
  Future<bool> waitForDataChannelOpen(String peerId, {Duration timeout = const Duration(seconds: 5)}) async {
    print('${_timestamp()} ⏳ Content WebRTC: Waiting for data channel with $peerId (timeout: ${timeout.inSeconds}s)');
    
    // Initial check
    var channel = _dataChannels[peerId];
    if (channel != null && channel.state == RTCDataChannelState.RTCDataChannelOpen) {
      print('${_timestamp()} ✅ Content WebRTC: Data channel already open for $peerId');
      return true;
    }
    
    final endTime = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(endTime)) {
      // Re-fetch channel in case it was created late
      channel = _dataChannels[peerId];
      
      if (channel != null) {
        if (channel.state == RTCDataChannelState.RTCDataChannelOpen) {
          print('${_timestamp()} ✅ Content WebRTC: Data channel opened for $peerId');
          return true;
        }
        // print('⏳ Content WebRTC: Channel state: ${channel.state}');
      } else {
        // print('⏳ Content WebRTC: Channel not yet created');
      }
      
      await Future.delayed(const Duration(milliseconds: 100));
    }
    
    print('${_timestamp()} ❌ Content WebRTC: Data channel wait timed out for $peerId');
    if (channel != null) {
       print('${_timestamp()} ❌ Final state: ${channel.state}');
    } else {
       print('${_timestamp()} ❌ Final state: Channel not created');
    }
    return false;
  }

  /// Handle peer disconnection
  void _handleDisconnection(String peerId) {
    print('${_timestamp()} 📹 Content WebRTC: Handling disconnection from $peerId');
    
    // Clean up resources
    _dataChannels[peerId]?.close();
    _dataChannels.remove(peerId);
    
    _peerConnections[peerId]?.close();
    _peerConnections.remove(peerId);
    
    _connectionStates.remove(peerId);
  }

  /// Close connection with specific peer
  Future<void> closePeerConnection(String peerId) async {
    print('${_timestamp()} 📹 Content WebRTC: Closing connection with $peerId');
    
    _dataChannels[peerId]?.close();
    _dataChannels.remove(peerId);
    
    await _peerConnections[peerId]?.close();
    _peerConnections.remove(peerId);
    
    _connectionStates.remove(peerId);
  }

  /// Check connection health
  Future<bool> checkConnectionHealth(String peerId) async {
    try {
      final channel = _dataChannels[peerId];
      if (channel == null || channel.state != RTCDataChannelState.RTCDataChannelOpen) {
        return false;
      }
      
      final iceState = _connectionStates[peerId];
      if (iceState == RTCIceConnectionState.RTCIceConnectionStateConnected ||
          iceState == RTCIceConnectionState.RTCIceConnectionStateCompleted) {
        return true;
      }
      
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Measure RTT by sending PING and waiting for PONG
  Future<int?> pingPeer(String peerId, {Duration timeout = const Duration(seconds: 3)}) async {
    try {
      final channel = _dataChannels[peerId];
      if (channel == null || channel.state != RTCDataChannelState.RTCDataChannelOpen) {
        return null;
      }
      // Avoid overlapping pings
      if (_pendingPings.containsKey(peerId)) {
        return null;
      }
      final completer = Completer<int?>();
      _pendingPings[peerId] = completer;
      _pingSentAt[peerId] = DateTime.now();
      await sendData(peerId, 'PING');
      try {
        final rtt = await completer.future.timeout(timeout, onTimeout: () {
          _pendingPings.remove(peerId);
          _pingSentAt.remove(peerId);
          return null;
        });
        return rtt;
      } catch (e) {
        _pendingPings.remove(peerId);
        _pingSentAt.remove(peerId);
        return null;
      }
    } catch (_) {
      return null;
    }
  }

  /// Get connection state for peer
  RTCIceConnectionState? getConnectionState(String peerId) {
    return _connectionStates[peerId];
  }

  /// Check if connected to peer
  bool isConnectedToPeer(String peerId) {
    final state = _connectionStates[peerId];
    return state == RTCIceConnectionState.RTCIceConnectionStateConnected;
  }

  /// Get list of connected peers
  List<String> getConnectedPeers() {
    return _connectionStates.entries
        .where((e) => e.value == RTCIceConnectionState.RTCIceConnectionStateConnected)
        .map((e) => e.key)
        .toList();
  }

  /// Dispose all connections
  Future<void> dispose() async {
    print('${_timestamp()} 📹 Content WebRTC: Disposing all connections');
    
    for (final channel in _dataChannels.values) {
      channel.close();
    }
    _dataChannels.clear();
    
    for (final pc in _peerConnections.values) {
      await pc.close();
    }
    _peerConnections.clear();
    
    _connectionStates.clear();
  }
}

class _ChunkAssembly {
  final int totalFrames;
  final Map<int, Uint8List> frames = {};
  int received = 0;
  _ChunkAssembly(this.totalFrames);
  void addFrame(int seq, Uint8List data) {
    if (!frames.containsKey(seq)) {
      frames[seq] = data;
      received++;
    }
  }
  bool get isComplete => received >= totalFrames;
  Uint8List combine() {
    final length = frames.values.fold<int>(0, (acc, f) => acc + f.length);
    final out = Uint8List(length);
    int offset = 0;
    for (int i = 0; i < totalFrames; i++) {
      final f = frames[i]!;
      out.setRange(offset, offset + f.length, f);
      offset += f.length;
    }
    return out;
  }
}
