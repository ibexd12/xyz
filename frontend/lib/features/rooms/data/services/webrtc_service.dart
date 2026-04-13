import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../../presentation/services/room_hub_service.dart';

/// WebRTC P2P Streaming Service
/// Handles peer-to-peer video streaming between host and members
class WebRTCService {
  final RoomHubService hubService;
  
  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  MediaStream? _remoteStream;
  RTCDataChannel? _dataChannel;
  final List<RTCDataChannel> _hostChannels = [];
  
  final List<RTCIceCandidate> _iceCandidates = [];
  bool _isHost = false;
  
  // Chunk transfer callbacks
  Function(int chunkIndex)? onChunkRequested;
  Function(int chunkIndex, Uint8List data)? onChunkReceived;
  
  // Connection State
  RTCIceConnectionState _connectionState = RTCIceConnectionState.RTCIceConnectionStateNew;
  // ignore: unused_field
  RTCPeerConnectionState _peerState = RTCPeerConnectionState.RTCPeerConnectionStateNew;
  bool _isConnected = false;
  bool _isReconnecting = false;
  int _reconnectAttempts = 0;
  final int _maxReconnectAttempts = 3;
  // ignore: unused_field
  DateTime _lastConnectionTime = DateTime.now();
  
  // Connection Quality Stats
  int _bytesReceived = 0;
  int _packetsLost = 0;
  double _currentBitrate = 0;
  
  // Callbacks
  Function(MediaStream stream)? onLocalStream;
  Function(MediaStream stream)? onRemoteStream;
  Function(String candidate)? onICECandidate;
  Function(String offer)? onOffer;
  Function(String answer)? onAnswer;
  Function(String error)? onError;
  Function(RTCIceConnectionState state)? onConnectionStateChanged;
  Function(Map<String, dynamic> stats)? onStatsUpdated;
  Function(bool isReconnecting)? onReconnecting;

  // Quick readiness helpers
  bool get hasOpenDataChannel =>
      _dataChannel != null && _dataChannel!.state == RTCDataChannelState.RTCDataChannelOpen;

  Future<bool> waitForDataChannelOpen({Duration timeout = const Duration(seconds: 3)}) async {
    if (hasOpenDataChannel) return true;

    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      if (hasOpenDataChannel) return true;
      await Future.delayed(const Duration(milliseconds: 200));
    }

    print('⚠️ WebRTC: Timed out waiting for data channel to open (state: ${_dataChannel?.state})');
    return false;
  }
  
  // ICE Servers for NAT traversal
  final Map<String, dynamic> _iceServers = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
      {'urls': 'stun:stun2.l.google.com:19302'},
    ]
  };
  
  final Map<String, dynamic> _config = {
    'mandatory': {},
    'optional': [
      {'DtlsSrtpKeyAgreement': true},
    ]
  };
  
  final Map<String, dynamic> _sdpConstraints = {
    'mandatory': {
      'OfferToReceiveAudio': true,
      'OfferToReceiveVideo': true,
    },
    'optional': [],
  };
  
  WebRTCService({required this.hubService});

  /// Initialize WebRTC for host (broadcaster)
  /// Host will share video file chunks via Data Channels
  Future<void> initializeAsHost() async {
    try {
      _isHost = true;
      print('🎥 WebRTC: Initializing as HOST for P2P chunk sharing');
      
      // Create peer connection with data channel support
      _peerConnection = await createPeerConnection(_iceServers, _config);
      
      // Set up ICE candidate generation
      _peerConnection!.onIceCandidate = (RTCIceCandidate candidate) {
        print('🧊 WebRTC: HOST generated ICE candidate');
        if (onICECandidate != null) {
          // Send JSON so the receiver can parse the fields correctly
          onICECandidate!(jsonEncode(candidate.toMap()));
        }
      };
      
      // Set up connection state listeners
      _peerConnection!.onIceConnectionState = (RTCIceConnectionState state) {
        print('🔗 WebRTC: ICE Connection State: $state');
        _handleConnectionStateChange(state);
      };
      
      _peerConnection!.onConnectionState = (RTCPeerConnectionState state) {
        print('🔗 WebRTC: Peer Connection State: $state');
        _peerState = state;
        _handlePeerStateChange(state);
      };
      
      // Create data channel for P2P chunk transfer
      print('📡 HOST: Creating data channel "videoChunks"...');
      final dataChannelDict = RTCDataChannelInit();
      dataChannelDict.ordered = true;
      dataChannelDict.binaryType = 'arraybuffer';
      _dataChannel = await _peerConnection!.createDataChannel('videoChunks', dataChannelDict);
      print('✅ HOST: Data channel created: ${_dataChannel != null}');
      print('✅ HOST: Data channel label: ${_dataChannel?.label}');
      print('✅ HOST: Initial state: ${_dataChannel?.state}');

      if (_dataChannel != null) {
        _hostChannels.add(_dataChannel!);
      }

      // Attach handlers for the channel we create
      _attachHostDataChannelHandlers(_dataChannel!);

      // Also listen for a data channel initiated by the member (in case both sides create one)
      _peerConnection!.onDataChannel = (RTCDataChannel channel) {
        print('\n🎉🎉🎉 HOST: onDataChannel CALLBACK FIRED! 🎉🎉🎉');
        print('🎉 HOST: Data channel received from member: ${channel.label}');

        _hostChannels.add(channel);
        _attachHostDataChannelHandlers(channel);

        // Prefer first open channel for sending; if current is closed, switch
        if (_dataChannel == null || _dataChannel!.state == RTCDataChannelState.RTCDataChannelClosed) {
          print('📡 HOST: Switching to member-provided data channel for sending');
          _dataChannel = channel;
        } else {
          print('✅ HOST: Keeping existing primary channel; extra channel still handled for incoming requests');
        }
      };
      
      print('✅ WebRTC: Host initialized for P2P chunk sharing');
    } catch (e) {
      print('❌ WebRTC: Host initialization failed: $e');
      onError?.call('Failed to initialize WebRTC: $e');
      rethrow;
    }
  }
  
  /// Handle chunk request from member
  void _handleChunkRequest(String request) {
    try {
      final requestData = jsonDecode(request);
      final chunkIndex = requestData['chunkIndex'] as int;
      print('📤 HOST: Processing chunk request for chunk $chunkIndex');
      print('🔍 HOST: onChunkRequested callback is ${onChunkRequested != null ? "SET" : "NULL"}');
      
      // Notify chunk manager to send chunk
      if (onChunkRequested != null) {
        print('✅ HOST: Calling onChunkRequested callback for chunk $chunkIndex');
        onChunkRequested?.call(chunkIndex);
        print('✅ HOST: onChunkRequested callback completed');
      } else {
        print('❌ HOST: onChunkRequested callback is NULL - cannot send chunk!');
      }
    } catch (e) {
      print('❌ HOST: Failed to parse chunk request: $e');
    }
  }

  /// Attach handlers to a host data channel (for both self-created and remote-provided)
  void _attachHostDataChannelHandlers(RTCDataChannel channel) {
    channel.onMessage = (RTCDataChannelMessage message) {
      // Handle chunk requests from members; support both text and binary payloads
      String? payload;
      if (message.text.isNotEmpty) {
        payload = message.text;
      } else if (message.isBinary) {
        try {
          payload = String.fromCharCodes(message.binary);
        } catch (e) {
          print('❌ HOST: Failed to decode binary message: $e');
        }
      }

      if (payload != null && payload.isNotEmpty) {
        print('📥 HOST: Received message on data channel: $payload');
        _handleChunkRequest(payload);
      } else {
        print('⚠️ HOST: Received empty/unknown data channel message');
      }
    };

    channel.onDataChannelState = (RTCDataChannelState state) {
      print('\n🔔🔔🔔 HOST: Data Channel State Changed: $state 🔔🔔🔔\n');
      if (state == RTCDataChannelState.RTCDataChannelOpen) {
        print('✅✅✅ HOST: Data channel OPEN - ready to receive requests and send chunks! ✅✅✅');
      } else if (state == RTCDataChannelState.RTCDataChannelConnecting) {
        print('⏳ HOST: Data channel connecting...');
      } else if (state == RTCDataChannelState.RTCDataChannelClosing || 
                 state == RTCDataChannelState.RTCDataChannelClosed) {
        print('❌ HOST: Data channel closed');
      }
    };
  }
  
  /// Send chunk data to member via data channel
  Future<void> sendChunk(int chunkIndex, Uint8List chunkData) async {
    // Pick any open channel (primary or extras) to increase robustness
    RTCDataChannel? channelToUse;
    for (final ch in _hostChannels) {
      if (ch.state == RTCDataChannelState.RTCDataChannelOpen) {
        channelToUse = ch;
        break;
      }
    }

    // Fallback to primary reference if none found
    channelToUse ??= _dataChannel;

    if (channelToUse == null || channelToUse.state != RTCDataChannelState.RTCDataChannelOpen) {
      print('⚠️ HOST: No open data channel, cannot send chunk $chunkIndex');
      return;
    }
    
    try {
      // Send chunk metadata first
      final metadata = jsonEncode({
        'type': 'chunk',
        'chunkIndex': chunkIndex,
        'size': chunkData.length,
      });
      channelToUse.send(RTCDataChannelMessage(metadata));
      
      // Send actual chunk data
      channelToUse.send(RTCDataChannelMessage.fromBinary(chunkData));
      
      print('✅ HOST: Sent chunk $chunkIndex (${chunkData.length} bytes)');
    } catch (e) {
      print('❌ HOST: Failed to send chunk $chunkIndex: $e');
    }
  }

  /// Initialize WebRTC for member (receiver)
  /// Member will receive video chunks via Data Channels from host and other peers
  Future<void> initializeAsMember({required Function(MediaStream) onStreamReceived}) async {
    try {
      print('📺 WebRTC: Initializing as MEMBER for P2P chunk receiving');
      _isHost = false;
      
      // Create peer connection with data channel support
      _peerConnection = await createPeerConnection(_iceServers, _config);
      
      // Set up ICE candidate listener
      _peerConnection!.onIceCandidate = (RTCIceCandidate candidate) {
        print('🧊 WebRTC: New ICE candidate generated');
        // Send JSON so the receiver can parse the fields correctly
        onICECandidate?.call(jsonEncode(candidate.toMap()));
      };
      
      // APPROACH: Member creates data channel to ensure it exists
      // Both sides creating same channel label should merge during negotiation
      print('📡 MEMBER: Creating data channel "videoChunks"...');
      try {
        // Use a fully reliable, ordered channel to match the host side
        // (mixed reliability settings can prevent messages from being delivered).
        final RTCDataChannelInit dataChannelDict = RTCDataChannelInit()
          ..ordered = true;
        
        _dataChannel = await _peerConnection!.createDataChannel('videoChunks', dataChannelDict);
        print('✅ MEMBER: Data channel created: ${_dataChannel != null}');
        print('✅ MEMBER: Data channel label: ${_dataChannel?.label}');
        print('✅ MEMBER: Initial state: ${_dataChannel?.state}');
        
        // Set up message handler
        int? expectedChunkIndex;
        int? expectedChunkSize;
        
        _dataChannel!.onMessage = (RTCDataChannelMessage message) {
          // Handle incoming messages (metadata or chunk data)
          if (message.isBinary) {
            // This is chunk data
            if (expectedChunkIndex != null && expectedChunkSize != null) {
              final int chunkIdx = expectedChunkIndex!;
              print('📦 MEMBER: Received chunk $chunkIdx (${message.binary.length} bytes)');
              _handleReceivedChunk(chunkIdx, message.binary);
              expectedChunkIndex = null;
              expectedChunkSize = null;
            }
          } else if (message.text.isNotEmpty) {
            // This is metadata
            try {
              final metadata = jsonDecode(message.text);
              if (metadata['type'] == 'chunk') {
                expectedChunkIndex = metadata['chunkIndex'] as int;
                expectedChunkSize = metadata['size'] as int;
                print('📥 MEMBER: Expecting chunk $expectedChunkIndex ($expectedChunkSize bytes)');
              } else if (metadata['type'] == 'request') {
                // Member received request from host (shouldn't happen, but handle it)
                print('⚠️ MEMBER: Received chunk request from host - ignoring');
              }
            } catch (e) {
              print('❌ MEMBER: Failed to parse message: $e');
            }
          }
        };
        
        _dataChannel!.onDataChannelState = (RTCDataChannelState state) {
          print('\n🔔🔔🔔 MEMBER: Data Channel State Changed: $state 🔔🔔🔔\n');
          if (state == RTCDataChannelState.RTCDataChannelOpen) {
            print('✅✅✅ MEMBER: Data channel OPEN - ready to request/receive chunks! ✅✅✅');
          } else if (state == RTCDataChannelState.RTCDataChannelConnecting) {
            print('⏳ MEMBER: Data channel connecting...');
          } else if (state == RTCDataChannelState.RTCDataChannelClosing || 
                     state == RTCDataChannelState.RTCDataChannelClosed) {
            print('❌ MEMBER: Data channel closed');
          }
        };
        
        print('✅ MEMBER: Data channel handlers configured');
      } catch (e) {
        print('❌ MEMBER: Failed to create data channel: $e');
      }
      
      // Also listen for data channel from host (backup)
      print('📡 MEMBER: Setting up onDataChannel listener as backup...');
      _peerConnection!.onDataChannel = (RTCDataChannel channel) {
        print('\n\n🎉🎉🎉 MEMBER: onDataChannel CALLBACK FIRED! 🎉🎉🎉');
        print('🎉 MEMBER: Data channel received from host! Channel name: ${channel.label}');

        // Always prefer the host-provided channel for sending/receiving to ensure the
        // host has the matching endpoint. Keep handlers fresh even if we already had a
        // locally created channel.
        _dataChannel = channel;

        int? expectedChunkIndex;
        int? expectedChunkSize;

        channel.onMessage = (RTCDataChannelMessage message) {
          if (message.isBinary) {
            if (expectedChunkIndex != null && expectedChunkSize != null) {
              final int chunkIdx = expectedChunkIndex!;
              print('📦 MEMBER: Received chunk $chunkIdx (${message.binary.length} bytes)');
              _handleReceivedChunk(chunkIdx, message.binary);
              expectedChunkIndex = null;
              expectedChunkSize = null;
            }
          } else if (message.text.isNotEmpty) {
            try {
              final metadata = jsonDecode(message.text);
              if (metadata['type'] == 'chunk') {
                expectedChunkIndex = metadata['chunkIndex'] as int;
                expectedChunkSize = metadata['size'] as int;
                print('📥 MEMBER: Expecting chunk $expectedChunkIndex ($expectedChunkSize bytes)');
              }
            } catch (e) {
              print('❌ MEMBER: Failed to parse chunk metadata: $e');
            }
          }
        };

        channel.onDataChannelState = (RTCDataChannelState state) {
          print('📡 Data Channel State: $state');
          if (state == RTCDataChannelState.RTCDataChannelOpen) {
            print('✅ MEMBER: Data channel open - ready to receive chunks');
          }
        };
      };
      
      // Set up connection state listeners
      _peerConnection!.onIceConnectionState = (RTCIceConnectionState state) {
        print('🔗 WebRTC: ICE Connection State: $state');
        _handleConnectionStateChange(state);
      };
      
      _peerConnection!.onConnectionState = (RTCPeerConnectionState state) {
        print('🔗 WebRTC: Peer Connection State: $state');
        _peerState = state;
        _handlePeerStateChange(state);
      };
      
      print('✅ WebRTC: Member initialized for P2P chunk receiving');
    } catch (e) {
      print('❌ WebRTC: Member initialization failed: $e');
      onError?.call('Failed to initialize WebRTC: $e');
      rethrow;
    }
  }
  
  /// Handle received chunk from host
  void _handleReceivedChunk(int chunkIndex, Uint8List chunkData) {
    print('📦 MEMBER: Processing received chunk $chunkIndex: ${chunkData.length} bytes');
    // Notify chunk manager
    onChunkReceived?.call(chunkIndex, chunkData);
  }
  
  /// Request chunk from host via data channel
  Future<void> requestChunk(int chunkIndex) async {
    print('🔍 MEMBER: requestChunk called for chunk $chunkIndex');
    print('🔍 MEMBER: Data channel exists: ${_dataChannel != null}');
    print('🔍 MEMBER: Data channel state: ${_dataChannel?.state}');
    
    if (_dataChannel == null) {
      print('❌ MEMBER: Data channel is null, cannot request chunk');
      return;
    }
    
    if (_dataChannel!.state != RTCDataChannelState.RTCDataChannelOpen) {
      print('⚠️ MEMBER: Data channel not open (state: ${_dataChannel!.state}), cannot request chunk $chunkIndex');
      return;
    }
    
    try {
      final request = jsonEncode({
        'type': 'request',
        'chunkIndex': chunkIndex,
      });
      print('📡 MEMBER: Sending request: $request');
      _dataChannel!.send(RTCDataChannelMessage(request));
      print('✅ MEMBER: Successfully sent chunk $chunkIndex request via data channel');
    } catch (e) {
      print('❌ MEMBER: Failed to request chunk $chunkIndex: $e');
    }
  }

  /// Create WebRTC offer (Host sends to Member)
  Future<String> createOffer() async {
    if (_peerConnection == null) {
      throw Exception('Peer connection not initialized');
    }
    
    try {
      print('📤 WebRTC: Creating offer...');
      print('📤 WebRTC: Data channel before offer: ${_dataChannel != null} (state: ${_dataChannel?.state})');
      
      RTCSessionDescription offer = await _peerConnection!.createOffer(_sdpConstraints);
      await _peerConnection!.setLocalDescription(offer);
      
      // Log if SDP contains data channel (look for m=application)
      final sdp = offer.sdp ?? '';
      final hasDataChannel = sdp.contains('m=application');
      print('✅ WebRTC: Offer created successfully');
      print('📊 WebRTC: Offer SDP length: ${sdp.length} chars');
      print('📊 WebRTC: Offer includes data channel: $hasDataChannel');
      
      if (!hasDataChannel) {
        print('⚠️ WARNING: Offer does NOT include data channel! This will cause member to not receive onDataChannel callback.');
      }
      
      return sdp;
    } catch (e) {
      print('❌ WebRTC: Failed to create offer: $e');
      rethrow;
    }
  }

  /// Handle received offer (Member receives from Host)
  Future<String> handleOffer(String offerSdp) async {
    if (_peerConnection == null) {
      throw Exception('Peer connection not initialized');
    }
    
    try {
      print('📥 WebRTC: Handling received offer...');
      print('📊 MEMBER: Offer SDP length: ${offerSdp.length} chars');
      print('📊 MEMBER: Offer includes data channel: ${offerSdp.contains('m=application')}');
      
      // Verify onDataChannel is still registered
      print('🔍 MEMBER: Checking if onDataChannel callback is registered...');
      print('🔍 MEMBER: onDataChannel is ${_peerConnection!.onDataChannel == null ? "NULL" : "SET"}');
      
      if (!offerSdp.contains('m=application')) {
        print('⚠️ WARNING: Received offer does NOT include data channel! onDataChannel will NOT fire.');
        print('⚠️ This means the host did not create a data channel before creating the offer.');
      } else {
        print('✅ Offer contains data channel - onDataChannel SHOULD fire during setRemoteDescription');
      }
      
      print('📝 MEMBER: About to call setRemoteDescription...');
      RTCSessionDescription offer = RTCSessionDescription(offerSdp, 'offer');
      await _peerConnection!.setRemoteDescription(offer);
      print('✅ MEMBER: setRemoteDescription completed');
      print('✅ MEMBER: Remote description set - onDataChannel should have fired by now if offer had data channel');
      print('🔍 MEMBER: Data channel after setRemoteDescription: ${_dataChannel != null}');
      
      if (_dataChannel == null && offerSdp.contains('m=application')) {
        print('❌❌❌ CRITICAL: onDataChannel callback did NOT fire even though offer contains data channel!');
        print('❌ This suggests the onDataChannel callback is not properly registered or not being triggered by WebRTC');
      }
      
      print('📤 WebRTC: Creating answer...');
      RTCSessionDescription answer = await _peerConnection!.createAnswer(_sdpConstraints);
      await _peerConnection!.setLocalDescription(answer);
      
      print('✅ WebRTC: Answer created successfully');
      return answer.sdp ?? '';
    } catch (e) {
      print('❌ WebRTC: Failed to handle offer: $e');
      rethrow;
    }
  }

  /// Handle received answer (Host receives from Member)
  Future<void> handleAnswer(String answerSdp) async {
    if (_peerConnection == null) {
      throw Exception('Peer connection not initialized');
    }
    
    try {
      print('📥 WebRTC: Handling received answer...');
      RTCSessionDescription answer = RTCSessionDescription(answerSdp, 'answer');
      await _peerConnection!.setRemoteDescription(answer);
      print('✅ WebRTC: Answer set successfully');
    } catch (e) {
      print('❌ WebRTC: Failed to handle answer: $e');
      rethrow;
    }
  }

  /// Add ICE candidate
  Future<void> addICECandidate(String candidateString) async {
    if (_peerConnection == null) {
      print('⚠️ WebRTC: Peer connection not ready, queueing ICE candidate');
      return;
    }
    
    try {
      final candidateMap = _parseICECandidate(candidateString);
      if (candidateMap != null) {
        RTCIceCandidate candidate = RTCIceCandidate(
          candidateMap['candidate'],
          candidateMap['sdpMid'],
          candidateMap['sdpMLineIndex'],
        );
        await _peerConnection!.addCandidate(candidate);
        print('✅ WebRTC: ICE candidate added');
      }
    } catch (e) {
      print('❌ WebRTC: Failed to add ICE candidate: $e');
    }
  }

  /// Parse ICE candidate from string
  Map<String, dynamic>? _parseICECandidate(String candidateString) {
    try {
      // Expect JSON encoded map from candidate.toMap()
      final decoded = jsonDecode(candidateString);

      // Handle both camelCase and PascalCase keys defensively
      final candidate = decoded['candidate'] ?? decoded['Candidate'];
      final sdpMid = decoded['sdpMid'] ?? decoded['SdpMid'] ?? decoded['sdpMidLine'];
      final sdpMLineIndex = decoded['sdpMLineIndex'] ?? decoded['SdpMLineIndex'];

      if (candidate == null) {
        print('❌ WebRTC: ICE candidate payload missing "candidate" field: $decoded');
        return null;
      }

      return {
        'candidate': candidate,
        'sdpMid': sdpMid,
        'sdpMLineIndex': sdpMLineIndex is int
            ? sdpMLineIndex
            : int.tryParse(sdpMLineIndex?.toString() ?? '0') ?? 0,
      };
    } catch (e) {
      print('❌ WebRTC: Failed to parse ICE candidate: $e');
      return null;
    }
  }

  /// Add video track from local file (for host streaming)
  Future<void> addVideoTrack(RTCVideoRenderer videoRenderer) async {
    if (_peerConnection == null || _localStream == null) {
      print('⚠️ WebRTC: Peer connection or local stream not ready');
      return;
    }
    
    try {
      _localStream!.getVideoTracks().forEach((track) {
        _peerConnection!.addTrack(track, _localStream!);
      });
      
      _localStream!.getAudioTracks().forEach((track) {
        _peerConnection!.addTrack(track, _localStream!);
      });
      
      print('✅ WebRTC: Video/Audio tracks added to peer connection');
    } catch (e) {
      print('❌ WebRTC: Failed to add video track: $e');
    }
  }

  /// Get remote stream (for member to display)
  MediaStream? getRemoteStream() {
    return _remoteStream;
  }

  /// Handle connection state changes
  void _handleConnectionStateChange(RTCIceConnectionState state) {
    _connectionState = state;
    
    switch (state) {
      case RTCIceConnectionState.RTCIceConnectionStateChecking:
        print('⏳ WebRTC ICE: Checking connectivity...');
        onConnectionStateChanged?.call(state);
        break;
        
      case RTCIceConnectionState.RTCIceConnectionStateConnected:
        print('\n🎉🎉🎉 WebRTC ICE: Peer CONNECTED successfully! 🎉🎉🎉');
        print('🔗 P2P connection established - data channel should open now\n');
        _isConnected = true;
        _isReconnecting = false;
        _reconnectAttempts = 0;
        _lastConnectionTime = DateTime.now();
        onConnectionStateChanged?.call(state);
        break;
        
      case RTCIceConnectionState.RTCIceConnectionStateCompleted:
        print('✅✅✅ WebRTC ICE: Connection COMPLETED (all candidates processed)');
        onConnectionStateChanged?.call(state);
        break;
        
      case RTCIceConnectionState.RTCIceConnectionStateDisconnected:
        print('⚠️ WebRTC: Peer disconnected, will attempt to reconnect');
        _isConnected = false;
        onConnectionStateChanged?.call(state);
        _attemptReconnection();
        break;
        
      case RTCIceConnectionState.RTCIceConnectionStateFailed:
        print('❌ WebRTC: Connection failed');
        _isConnected = false;
        onConnectionStateChanged?.call(state);
        onError?.call('P2P connection failed. Falling back to HTTP streaming.');
        break;
        
      case RTCIceConnectionState.RTCIceConnectionStateClosed:
        print('🔴 WebRTC: Connection closed');
        _isConnected = false;
        onConnectionStateChanged?.call(state);
        break;
        
      case RTCIceConnectionState.RTCIceConnectionStateNew:
        print('🆕 WebRTC ICE: New connection - waiting for candidates');
        onConnectionStateChanged?.call(state);
        break;
        
      default:
        print('📊 WebRTC ICE: State = $state');
        onConnectionStateChanged?.call(state);
    }
  }
  
  /// Handle peer connection state changes
  void _handlePeerStateChange(RTCPeerConnectionState state) {
    switch (state) {
      case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
        print('✅ WebRTC: Peer connection established');
        _startStatsMonitoring();
        break;
        
      case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
        print('❌ WebRTC: Peer connection failed');
        onError?.call('Peer connection failed');
        break;
        
      case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
        print('⚠️ WebRTC: Peer connection disconnected');
        break;
        
      default:
        break;
    }
  }
  
  /// Attempt to reconnect
  Future<void> _attemptReconnection() async {
    if (_isReconnecting || _reconnectAttempts >= _maxReconnectAttempts) {
      print('❌ WebRTC: Max reconnection attempts reached');
      onError?.call('Unable to reconnect P2P. Please refresh the page.');
      return;
    }
    
    _isReconnecting = true;
    _reconnectAttempts++;
    onReconnecting?.call(true);
    
    print('🔄 WebRTC: Attempting reconnection (attempt $_reconnectAttempts/$_maxReconnectAttempts)...');
    
    await Future.delayed(Duration(seconds: 2 * _reconnectAttempts));
    
    try {
      // Try to restart ICE
      if (_peerConnection != null) {
        await _peerConnection!.restartIce();
        print('✅ WebRTC: ICE restart initiated');
      }
    } catch (e) {
      print('❌ WebRTC: Reconnection failed: $e');
      onReconnecting?.call(false);
      _isReconnecting = false;
    }
  }
  
  /// Start monitoring connection stats
  void _startStatsMonitoring() {
    if (_isHost) return; // Only monitor for members receiving stream
    
    // Monitor stats every 2 seconds
    Future.delayed(const Duration(seconds: 2), () async {
      if (_peerConnection != null && _isConnected) {
        try {
          final stats = await _peerConnection!.getStats();
          _updateStats(stats);
          _startStatsMonitoring(); // Continue monitoring
        } catch (e) {
          print('⚠️ WebRTC: Error getting stats: $e');
        }
      }
    });
  }
  
  /// Update connection statistics
  void _updateStats(List<StatsReport> reports) {
    for (var report in reports) {
      if (report.type == 'inbound-rtp' && report.values['mediaType'] == 'video') {
        final bytesReceived = report.values['bytesReceived'] ?? 0;
        final packetsLost = report.values['packetsLost'] ?? 0;
        
        if (_bytesReceived > 0) {
          final bytesDelta = bytesReceived - _bytesReceived;
          _currentBitrate = (bytesDelta * 8) / 2000; // kbps (2 second interval)
        }
        
        _bytesReceived = bytesReceived;
        _packetsLost = packetsLost;
        
        final statsData = {
          'bitrate': _currentBitrate.toStringAsFixed(0),
          'packetsLost': packetsLost,
          'bytesReceived': bytesReceived,
          'quality': _getQualityLevel(_currentBitrate, packetsLost),
        };
        
        onStatsUpdated?.call(statsData);
      }
    }
  }
  
  /// Get connection quality level
  String _getQualityLevel(double bitrate, int packetsLost) {
    if (packetsLost > 100 || bitrate < 500) return 'Poor';
    if (packetsLost > 50 || bitrate < 1000) return 'Fair';
    if (bitrate >= 2000) return 'Excellent';
    return 'Good';
  }
  
  /// Get current connection state
  RTCIceConnectionState get connectionState => _connectionState;
  
  /// Check if connected
  bool get isConnected => _isConnected;
  
  /// Check if reconnecting
  bool get isReconnecting => _isReconnecting;
  
  /// Get connection quality stats
  Map<String, dynamic>? get stats => {
    'bitrate': _currentBitrate.toStringAsFixed(0),
    'packetsLost': _packetsLost,
    'bytesReceived': _bytesReceived,
    'quality': _getQualityLevel(_currentBitrate, _packetsLost),
    'isConnected': _isConnected,
    'connectionState': _connectionState.toString(),
  };

  /// Check if peer is host
  bool get isHost => _isHost;

  /// Check if data channel exists and is open
  bool get hasDataChannel => _dataChannel != null;
  
  /// Get current connection state as string
  String get connectionStateString => _connectionState.toString();

  /// Dispose resources
  Future<void> dispose() async {
    print('🧹 WebRTC: Disposing resources...');
    
    await _localStream?.dispose();
    await _remoteStream?.dispose();
    await _peerConnection?.close();
    
    _localStream = null;
    _remoteStream = null;
    _peerConnection = null;
    _iceCandidates.clear();
    
    print('✅ WebRTC: Resources disposed');
  }
}
