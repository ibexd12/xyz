import 'dart:async';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'content_hub_service.dart';
import 'content_webrtc_service.dart';
import 'content_p2p_manager.dart';
import 'network_change_service.dart';

/// Content Peer Tracker
/// Manages peer discovery and WebRTC connections for content-based P2P
/// Coordinates between ContentHubService, ContentWebRTCService, and ContentP2PManager
/// Supports network mobility with automatic reconnection
class ContentPeerTracker {
  final String videoId;
  final String userId;
  final ContentHubService hubService;
  final ContentWebRTCService webrtcService;
  final ContentP2PManager p2pManager;
  final NetworkChangeService? networkChangeService;
  
  // Peer tracking
  final Map<String, Map<String, dynamic>> _peers = {};
  final Set<String> _connectedPeers = {};
  
  // Subscriptions
  final List<StreamSubscription> _subscriptions = [];
  Timer? _chunkAnnouncementTimer;
  
  // Callbacks
  Function(int peerCount)? onPeerCountChanged;
  Function(String peerId, bool connected)? onPeerConnectionChanged;
  
  ContentPeerTracker({
    required this.videoId,
    required this.userId,
    required this.hubService,
    required this.webrtcService,
    required this.p2pManager,
    this.networkChangeService,
  });
  
  /// Initialize peer tracker
  Future<void> initialize() async {
    try {
      print('👥 Content Peer Tracker: Initializing for video $videoId');
      print('👥 Content Peer Tracker: User ID: $userId');
      print('👥 Content Peer Tracker: Hub connected: ${hubService.isConnected}');
      
      // Setup network change detection
      if (networkChangeService != null) {
        print('👥 Content Peer Tracker: Setting up network change detection...');
        networkChangeService!.onNetworkReconnected = _handleNetworkReconnection;
        networkChangeService!.onNetworkDisconnected = _handleNetworkDisconnection;
        print('✅ Content Peer Tracker: Network change detection ready');
      }
      
      // Setup SignalR event listeners FIRST
      print('👥 Content Peer Tracker: Setting up SignalR listeners...');
      _setupSignalRListeners();
      print('✅ Content Peer Tracker: SignalR listeners ready');
      
      // Setup WebRTC event listeners
      print('👥 Content Peer Tracker: Setting up WebRTC listeners...');
      _setupWebRTCListeners();
      print('✅ Content Peer Tracker: WebRTC listeners ready');
      
      // Small delay to ensure listeners are fully registered
      await Future.delayed(const Duration(milliseconds: 200));
      print('✅ Content Peer Tracker: Listeners stabilized');
      
      // Join video group on SignalR hub
      print('👥 Content Peer Tracker: Joining video group...');
      await hubService.joinVideo(videoId, userId);
      print('✅ Content Peer Tracker: Joined video group successfully');
      
      // Wait a moment for initial peer list to arrive
      await Future.delayed(const Duration(milliseconds: 500));
      print('✅ Content Peer Tracker: Initial peer discovery complete');
      print('✅ Content Peer Tracker: Current peer count: ${_peers.length}');
      
      print('✅ Content Peer Tracker: Full initialization complete');
    } catch (e, stackTrace) {
      print('❌ Content Peer Tracker initialization failed: $e');
      print('❌ Stack trace: $stackTrace');
      rethrow;
    }
  }
  
  /// Handle network reconnection (WiFi ↔ Mobile, etc.)
  Future<void> _handleNetworkReconnection() async {
    print('🔄 Content Peer Tracker: Network reconnected!');
    print('🔄 Network type: ${networkChangeService?.connectivityType}');
    
    try {
      // Call ResumeVideo to update connection ID and get updated peer list
      print('🔄 Content Peer Tracker: Calling ResumeVideo...');
      await hubService.resumeVideo(videoId, userId);
      print('✅ Content Peer Tracker: ResumeVideo completed');
      
      // Wait for updated peer list
      await Future.delayed(const Duration(milliseconds: 500));
      
      // Reconnect to all peers with new network
      print('🔄 Content Peer Tracker: Reconnecting to ${_peers.length} peers...');
      for (final peerId in _peers.keys.toList()) {
        if (peerId != userId) {
          print('🔄 Reconnecting to peer $peerId...');
          await _connectToPeer(peerId);
        }
      }
      
      print('✅ Content Peer Tracker: Network reconnection complete');
    } catch (e) {
      print('❌ Content Peer Tracker: Network reconnection failed: $e');
    }
  }
  
  /// Handle network disconnection
  void _handleNetworkDisconnection() {
    print('⚠️ Content Peer Tracker: Network disconnected!');
    print('⚠️ P2P will be unavailable until reconnection');
    // Don't close connections yet - wait for reconnection
  }
  
  /// Setup SignalR event listeners
  void _setupSignalRListeners() {
    print('🎧 Content Peer Tracker: Setting up stream listeners...');
    
    // Peer joined
    _subscriptions.add(
      hubService.peerJoined.listen(
        (data) {
          print('🎧 LISTENER TRIGGERED: PeerJoined stream received data!');
          print('🎧 Data: $data');
          // Backend sends lowercase fields
          final peerId = (data['userId'] ?? data['UserId']) as String;
          final connectionId = (data['connectionId'] ?? data['ConnectionId']) as String;
          
          if (peerId != userId) {
            print('👥 Peer joined: $peerId');
            _peers[peerId] = {
              'userId': peerId,
              'connectionId': connectionId,
              'chunks': <int>{},
            };
            _notifyPeerCountChanged();
            
            // Initiate WebRTC connection with new peer
            _connectToPeer(peerId);
          } else {
            print('⚠️ Ignoring self peer: $peerId');
          }
        },
        onError: (error) {
          print('❌ PeerJoined stream error: $error');
        },
        onDone: () {
          print('⚠️ PeerJoined stream closed');
        },
      ),
    );
    
    // Peer left
    _subscriptions.add(
      hubService.peerLeft.listen((data) {
        final peerId = (data['userId'] ?? data['UserId']) as String;
        
        if (peerId != userId) {
          print('👋 Peer left: $peerId');
          _peers.remove(peerId);
          _connectedPeers.remove(peerId);
          p2pManager.removePeer(peerId);
          webrtcService.closePeerConnection(peerId);
          _notifyPeerCountChanged();
        }
      }),
    );
    
    // Peer reconnected (after network change)
    _subscriptions.add(
      hubService.peerReconnected.listen((data) {
        final peerId = (data['userId'] ?? data['UserId']) as String;
        final connectionId = (data['connectionId'] ?? data['ConnectionId']) as String;
        
        if (peerId != userId) {
          print('🔄 Peer reconnected: $peerId (new connectionId: $connectionId)');
          
          // Update peer connection info
          if (_peers.containsKey(peerId)) {
            _peers[peerId]!['connectionId'] = connectionId;
            print('✅ Updated connection ID for peer $peerId');
            
            // Re-establish WebRTC connection
            _connectToPeer(peerId);
          }
        }
      }),
    );
    
    // Peer list (initial peers when joining)
    _subscriptions.add(
      hubService.peerList.listen(
        (data) {
          print('🎧 LISTENER TRIGGERED: PeerList stream received data!');
          print('🎧 Data: $data');
          print('🎧 Raw peers data type: ${data.runtimeType}');
          // Backend sends lowercase 'peers'
          final peersData = data['peers'] ?? data['Peers'];
          if (peersData == null) {
            print('📋 Received peer list: 0 peers (null)');
            print('📋 Calling _notifyPeerCountChanged with empty list');
            _notifyPeerCountChanged();
            return;
          }
          
          final peers = peersData as List<dynamic>;
          print('📋 Received peer list: ${peers.length} peers');
          print('📋 Peer data: $peers');
          
          for (final peer in peers) {
            final peerData = peer as Map<String, dynamic>;
            print('📋 Processing peer: $peerData');
            // Backend sends lowercase fields
            final peerId = (peerData['userId'] ?? peerData['UserId']) as String;
            final connectionId = (peerData['connectionId'] ?? peerData['ConnectionId']) as String;
            
            if (peerId != userId) {
              print('📋 Adding peer: $peerId');
              _peers[peerId] = {
                'userId': peerId,
                'connectionId': connectionId,
                'chunks': <int>{},
              };
              
              // Connect to existing peers
              _connectToPeer(peerId);
            } else {
              print('⚠️ Ignoring self in peer list: $peerId');
            }
          }
          
          print('📋 Total peers after processing: ${_peers.length}');
          _notifyPeerCountChanged();
        },
        onError: (error) {
          print('❌ PeerList stream error: $error');
        },
        onDone: () {
          print('⚠️ PeerList stream closed');
        },
      ),
    );
    
    // WebRTC offer received
    _subscriptions.add(
      hubService.webrtcOffer.listen((data) async {
        final fromUserId = (data['fromUserId'] ?? data['FromUserId']) as String?;
        final offer = (data['offer'] ?? data['Offer']) as String?;
        
        if (fromUserId == null || offer == null) {
          print('! WebRTC offer missing fields: fromUserId=$fromUserId');
          return;
        }
        
        print('📨 WebRTC offer from $fromUserId');
        
        // Initialize peer connection
        await webrtcService.initializePeerConnection(fromUserId);
        
        // Handle offer and create answer
        final answer = await webrtcService.handleOffer(fromUserId, offer);
        await hubService.sendWebRTCAnswer(videoId, fromUserId, answer);
      }),
    );
    
    // WebRTC answer received
    _subscriptions.add(
      hubService.webrtcAnswer.listen((data) async {
        final fromUserId = (data['fromUserId'] ?? data['FromUserId']) as String?;
        final answer = (data['answer'] ?? data['Answer']) as String?;
        
        if (fromUserId == null || answer == null) {
          print('! WebRTC answer missing fields: fromUserId=$fromUserId');
          return;
        }
        
        print('📨 WebRTC answer from $fromUserId');
        
        await webrtcService.handleAnswer(fromUserId, answer);
      }),
    );
    
    // ICE candidate received
    _subscriptions.add(
      hubService.iceCandidate.listen((data) async {
        final fromUserId = (data['fromUserId'] ?? data['FromUserId']) as String?;
        final candidate = (data['candidate'] ?? data['Candidate']) as String?;
        
        if (fromUserId == null || candidate == null) {
          print('! ICE candidate missing fields: fromUserId=$fromUserId, candidate=$candidate');
          return;
        }
        
        await webrtcService.addICECandidate(fromUserId, candidate);
      }),
    );
    
    // Chunk advertisements (when peers advertise their available chunks)
    _subscriptions.add(
      hubService.chunksAdvertised.listen(
        (data) {
          print('🎧 CHUNK ADVERTISEMENT RECEIVED!');
          print('🎧 Data: $data');
          // Backend sends lowercase fields
          final peerId = (data['userId'] ?? data['UserId']) as String;
          final chunkIndices = ((data['chunkIndices'] ?? data['ChunkIndices']) as List<dynamic>).cast<int>();
          
          if (peerId != userId) {
            print('📢 ✅ Received chunk advertisement from $peerId: ${chunkIndices.length} chunks');
            print('📢 Chunks: ${chunkIndices.take(10).join(", ")}${chunkIndices.length > 10 ? "..." : ""}');
            p2pManager.updatePeerChunks(peerId, chunkIndices.toSet());
            print('📊 Peer $peerId now has ${chunkIndices.length} chunks available');
          } else {
            print('⚠️ Ignoring self advertisement from $peerId');
          }
        },
        onError: (error) {
          print('❌ ChunksAdvertised stream error: $error');
        },
      ),
    );
    
    print('✅ Content Peer Tracker: All SignalR listeners registered');
  }
  
  /// Setup WebRTC event listeners
  void _setupWebRTCListeners() {
    // ICE candidate generated
    webrtcService.onIceCandidate = (peerId, candidate) async {
      await hubService.sendICECandidate(videoId, peerId, candidate);
    };
    
    // Connection state changed
    webrtcService.onConnectionStateChanged = (peerId, state) {
      print('🔗 Peer $peerId connection state: $state');
      
      if (state == RTCIceConnectionState.RTCIceConnectionStateConnected) {
        _connectedPeers.add(peerId);
        onPeerConnectionChanged?.call(peerId, true);
        
        // Advertise our available chunks to this peer
        _advertiseChunksToAllPeers();
      } else if (state == RTCIceConnectionState.RTCIceConnectionStateDisconnected || 
                 state == RTCIceConnectionState.RTCIceConnectionStateFailed || 
                 state == RTCIceConnectionState.RTCIceConnectionStateClosed) {
        _connectedPeers.remove(peerId);
        onPeerConnectionChanged?.call(peerId, false);
      }
    };
    
    // Setup callback for when chunks are downloaded
    p2pManager.onChunkStored = () {
      print('📦 Content P2P: Chunk stored callback triggered');
      _advertiseChunksToAllPeers();
    };
    
    // Periodic chunk announcements (every 5 seconds) to keep peers updated
    _chunkAnnouncementTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_connectedPeers.isNotEmpty) {
        print('⏰ Content P2P: Periodic chunk announcement (${_connectedPeers.length} connected peers)');
        _advertiseChunksToAllPeers();
      }
    });
    print('✅ Content P2P: Chunk announcement timer started');
  }
  
  /// Connect to a peer via WebRTC
  Future<void> _connectToPeer(String peerId) async {
    // PREVENT GLARE: Only the user with the "lower" ID initiates the connection.
    // The user with the "higher" ID waits for an offer.
    // This prevents both sides from sending offers simultaneously.
    final comparison = userId.compareTo(peerId);
    if (comparison >= 0) {
      print('⏳ Content Peer Tracker: My ID ($userId) >= Peer ID ($peerId). Waiting for peer to initiate.');
      return;
    }

    try {
      print('🔗 Initiating WebRTC connection to peer $peerId');
      
      // Small delay to ensure SignalR connection is stable
      await Future.delayed(const Duration(milliseconds: 500));
      
      // Initialize peer connection
      print('🔗 Creating peer connection for $peerId...');
      await webrtcService.initializePeerConnection(peerId);
      print('✅ Peer connection created for $peerId');
      
      // Create offer
      print('🔗 Creating WebRTC offer for $peerId...');
      final offer = await webrtcService.createOffer(peerId);
      print('✅ WebRTC offer created for $peerId');
      
      // Send offer via SignalR
      print('🔗 Sending offer to $peerId via SignalR...');
      await hubService.sendWebRTCOffer(videoId, peerId, offer);
      print('✅ Offer sent to $peerId');
    } catch (e, stackTrace) {
      print('❌ Failed to connect to peer $peerId: $e');
      print('❌ Stack trace: $stackTrace');
    }
  }
  
  /// Advertise available chunks to all connected peers (Public for debug)
  void advertiseChunksToAllPeers() {
    _advertiseChunksToAllPeers();
  }

  /// Advertise available chunks to all connected peers
  void _advertiseChunksToAllPeers() {
    final availableChunks = p2pManager.getAvailableChunks();
    print('📢 Content P2P: Advertising chunks - have ${availableChunks.length} chunks');
    print('📢 Content P2P: Connected peers: ${_connectedPeers.length}');
    print('📢 Content P2P: Hub connected: ${hubService.isConnected}');
    
    // ALLOW advertising empty chunks if we want to signal we are alive?
    // But usually we only advertise if we have something.
    // However, if we just connected, we might want to send an empty list?
    // For now, keep the check.
    if (availableChunks.isEmpty) {
      print('⚠️ Content P2P: No chunks to advertise yet');
      return;
    }
    
    if (!hubService.isConnected) {
      print('⚠️ Content P2P: Hub not connected, cannot advertise');
      return;
    }
    
    // Force a small delay to ensure message ordering if called rapidly
    Future.delayed(const Duration(milliseconds: 50), () {
        // 1. Send via SignalR (Broadcasting - good for new peers)
        hubService.advertiseChunks(videoId, availableChunks.toList());
        
        // 2. Send via WebRTC Data Channel (Direct - faster/reliable for connected peers)
        // Only send if we have reasonable amount of data to avoid massive strings
        // If too many chunks, maybe we should compress or send ranges? 
        // For now, simple CSV is fine for < 1000 chunks.
        final chunkString = availableChunks.join(',');
        final message = 'ADVERTISE_CHUNKS:$chunkString';
        
        print('📢 Content P2P: Sending direct advertisement to ${_connectedPeers.length} peers');
        for (final peerId in _connectedPeers) {
           // Retry logic for robustness using sendDataSafe
           webrtcService.sendDataSafe(peerId, message).then((success) {
              if (!success) {
                print('⚠️ Direct advertisement to $peerId failed after retries');
              }
           });
        }

        print('✅ Content P2P: Advertised ${availableChunks.length} chunks to ${_connectedPeers.length} peers');
    });
  }
  
  /// Notify peer count changed
  void _notifyPeerCountChanged() {
    print('📊 Content P2P: Peer count notification - Total peers in map: ${_peers.length}');
    print('📊 Content P2P: Peer IDs: ${_peers.keys.toList()}');
    print('📊 Content P2P: Current user ID: $userId');
    onPeerCountChanged?.call(_peers.length);
  }
  
  /// Get connected peer count
  int getConnectedPeerCount() {
    return _connectedPeers.length;
  }
  
  /// Get total peer count
  int getTotalPeerCount() {
    return _peers.length;
  }
  
  /// Get peer list
  List<Map<String, dynamic>> getPeers() {
    return _peers.values.toList();
  }
  
  /// Dispose resources
  Future<void> dispose() async {
    print('🧹 Content Peer Tracker: Disposing');
    
    // Cancel timer
    _chunkAnnouncementTimer?.cancel();
    _chunkAnnouncementTimer = null;
    
    // Cancel all subscriptions
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    
    // Leave video group
    await hubService.leaveVideo(videoId, userId);
    
    // Close all peer connections
    for (final peerId in _connectedPeers) {
      webrtcService.closePeerConnection(peerId);
    }
    
    _peers.clear();
    _connectedPeers.clear();
    
    print('✅ Content Peer Tracker disposed');
  }
}
