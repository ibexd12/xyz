import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:chewie/chewie.dart';
import 'package:video_player/video_player.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subtitle_wrapper_package/subtitle_wrapper_package.dart';
import '../models/room_model.dart';
import '../services/room_hub_service.dart';
import '../services/room_api_service.dart';
import '../widgets/enhanced_chat_panel.dart';
import '../widgets/member_list_drawer.dart';
import '../../data/models/subtitle_model.dart' as subtitle_model;
import '../../data/datasources/subtitle_api_service.dart';
import '../../data/models/srt_subtitle.dart';
import '../../data/models/audio_track_model.dart';
import '../../data/datasources/audio_track_api_service.dart';
import '../../../../core/auth/env.dart';
import '../../../../core/theme/app_theme.dart';
// REMOVED: Client-side subtitle generation (now using backend Whisper)
// import '../../data/services/subtitle_generation_orchestrator.dart';
// HLS Adaptive Streaming
import '../../data/services/hls_integration_service.dart';
import '../widgets/quality_selector_sheet.dart';
// P2P WebRTC Streaming
import '../../data/services/webrtc_service.dart';
import '../../data/services/p2p_chunk_manager.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:qr_flutter/qr_flutter.dart';
// Network Mobility Detection
import '../../data/services/network_mobility_service.dart';

class RoomDetailScreen extends StatefulWidget {
  final Room room;

  const RoomDetailScreen({
    Key? key,
    required this.room,
  }) : super(key: key);

  @override
  State<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends State<RoomDetailScreen> {
  late VideoPlayerController _videoPlayerController;
  ChewieController? _chewieController;
  final RoomHubService _hubService = RoomHubService();
  final RoomApiService _apiService = RoomApiService();
  final SubtitleApiService _subtitleApiService = SubtitleApiService();
  // REMOVED: Client-side subtitle generation (now using backend Whisper)
  // final SubtitleGenerationOrchestrator _subtitleOrchestrator = SubtitleGenerationOrchestrator();
  // HLS Adaptive Streaming
  late HLSIntegrationService _hlsService;
  bool _isHLSEnabled = false;
  List<String> _availableQualities = [];
  String? _currentQuality;
  
  bool _isLoading = true;
  bool _isHost = false;
  String? _currentUserId;
  String? _currentUserName;
  // ignore: unused_field
  List<RoomMember> _members = [];
  bool _isSyncing = false;
  Timer? _syncTimer;
  bool _hasJoinedRoom = false; // Flag to prevent premature host disconnect handling
  bool _hostHasRejoined = false; // Track if host has rejoined after disconnect
  
  // Subtitle management
  List<subtitle_model.Subtitle> _availableSubtitles = [];
  subtitle_model.Subtitle? _selectedSubtitle;
  SubtitleController? _subtitleController;
  bool _subtitlesEnabled = false;
  SrtSubtitle? _parsedSrt;
  String _currentSubtitleText = '';
  final ValueNotifier<String> _subtitleNotifier = ValueNotifier('');
  bool _isGeneratingSubtitles = false;
  double _subtitleGenerationProgress = 0.0;
  String _subtitleGenerationMessage = '';
  
  // Audio track management
  final AudioTrackApiService _audioTrackApiService = AudioTrackApiService();
  List<AudioTrack> _availableAudioTracks = [];
  AudioTrack? _selectedAudioTrack;
  
  // Throttle video sync to prevent flooding SignalR
  DateTime _lastSyncTime = DateTime.now();
  bool _lastIsPlaying = false;
  double _lastPosition = 0;
  
  // Connection monitoring removed
  
  // P2P WebRTC Streaming & Chunk Manager (Module 6.3 & 6.4)
  late WebRTCService _webrtcService;
  late P2PChunkManager _chunkManager;
  bool _isChunkManagerInitialized = false; // Track if chunk manager is ready
  bool _isP2PEnabled = false;
  RTCVideoRenderer? _remoteRenderer; // For members to display P2P stream
  String _p2pConnectionState = 'Disconnected';
  bool _p2pIsConnected = false;
  bool _p2pIsReconnecting = false;
  Map<String, dynamic>? _p2pStats;
  // ignore: unused_field
  double _chunkDownloadProgress = 0.0;
  String? _peerConnectionId; // Store connection ID of the peer we're talking to
  
  // Network Mobility
  late NetworkMobilityService _networkMobility;
  // ignore: unused_field
  bool _isReconnecting = false;
  String? _networkStatus;
  
  // Auto-Play Next Episode
  bool _showNextEpisodeCountdown = false;
  int _autoPlayCountdown = 5;
  Timer? _autoPlayTimer;
  Map<String, dynamic>? _nextEpisodeData;
  
  // Skip Intro
  bool _showSkipIntro = false;
  int? _introStartTime;
  int? _introEndTime;
  
  StreamSubscription? _videoStateSubscription;
  StreamSubscription? _userJoinedSubscription;
  StreamSubscription? _userLeftSubscription;
  StreamSubscription? _memberCountSubscription;
  StreamSubscription? _removedFromRoomSubscription;
  StreamSubscription? _hostDisconnectedSubscription;
  StreamSubscription? _roomClosedSubscription;
  StreamSubscription? _webrtcOfferSubscription;
  StreamSubscription? _webrtcAnswerSubscription;
  StreamSubscription? _iceCandidateSubscription;

  @override
  void initState() {
    super.initState();
    
    print('');
    print('╔══════════════════════════════════════════════════════════════════════╗');
    print('║             🎬 RoomDetailScreen.initState() STARTED                  ║');
    print('║  Room ID: ${widget.room.id}');
    print('║  Room Host User ID: ${widget.room.hostUserId}');
    print('║  Room Host Name: ${widget.room.hostUserName}');
    print('╚══════════════════════════════════════════════════════════════════════╝');
    print('');
    
    _hlsService = HLSIntegrationService(baseUrl: Env.baseUrl);
    
    // Initialize WebRTC service
    _webrtcService = WebRTCService(hubService: _hubService);
    
    // Initialize Network Mobility service
    _networkMobility = NetworkMobilityService();
    _setupNetworkCallbacks();
    
    _initializeRoom();
    
    // Add listener for video completion (auto-play next episode)
    _setupVideoCompletionListener();
  }
  
  void _setupVideoCompletionListener() {
    // Will be initialized after video player is ready
    // Listener added in _initializeVideoPlayer() method
  }
  
  void _checkForAutoPlayNextEpisode() {
    if (!_videoPlayerController.value.isInitialized) return;
    
    final position = _videoPlayerController.value.position.inSeconds;
    final duration = _videoPlayerController.value.duration.inSeconds;
    
    // Check for skip intro
    if (_introStartTime != null && _introEndTime != null) {
      if (position >= _introStartTime! && position <= _introEndTime!) {
        if (!_showSkipIntro) {
          setState(() => _showSkipIntro = true);
        }
      } else {
        if (_showSkipIntro) {
          setState(() => _showSkipIntro = false);
        }
      }
    }
    
    // Check for auto-play next episode (5 seconds before end)
    if (duration > 0 && position >= duration - 5 && position < duration) {
      if (!_showNextEpisodeCountdown && !_isP2PEnabled) { // Only for host or non-P2P members
        _fetchNextEpisode();
      }
    }
  }
  
  Future<void> _fetchNextEpisode() async {
    try {
      final response = await http.get(
        Uri.parse('${Env.baseUrl}/api/file/${widget.room.videoId}/next-episode'),
      );
      
      if (response.statusCode == 200) {
        final nextEpisode = json.decode(response.body);
        setState(() {
          _nextEpisodeData = nextEpisode;
          _showNextEpisodeCountdown = true;
          _autoPlayCountdown = 5;
        });
        
        _startAutoPlayCountdown();
      }
    } catch (e) {
      print('❌ Error fetching next episode: $e');
    }
  }
  
  void _startAutoPlayCountdown() {
    _autoPlayTimer?.cancel();
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_autoPlayCountdown > 0) {
        setState(() => _autoPlayCountdown--);
      } else {
        timer.cancel();
        _playNextEpisode();
      }
    });
  }
  
  void _cancelAutoPlay() {
    _autoPlayTimer?.cancel();
    setState(() {
      _showNextEpisodeCountdown = false;
      _autoPlayCountdown = 5;
    });
  }
  
  Future<void> _playNextEpisode() async {
    if (_nextEpisodeData == null) return;
    
    // For host: Create new room or update current room with next episode
    if (_isHost) {
      // Update room video
      try {
        await _apiService.updateRoomVideo(
          widget.room.id,
          _nextEpisodeData!['id'],
        );
        
        // Reload room data
        await _initializeRoom();
      } catch (e) {
        print('❌ Error playing next episode: $e');
      }
    }
  }
  
  void _skipIntro() {
    if (_introEndTime != null) {
      _videoPlayerController.seekTo(Duration(seconds: _introEndTime!));
      setState(() => _showSkipIntro = false);
    }
  }

  void _broadcastVideoState() {
    if (!_isHost) return;
    
    final position = _videoPlayerController.value.position.inMilliseconds / 1000.0;
    final isPlaying = _videoPlayerController.value.isPlaying;
    final speed = _videoPlayerController.value.playbackSpeed;
    
    print('📺 HOST BROADCASTING: position=${position.toStringAsFixed(1)}s, playing=$isPlaying');
    
    // Only broadcast if connected
    if (_hubService.isConnected) {
      _hubService.syncVideoState(
        widget.room.id,
        isPlaying ? 'playing' : 'paused',
        position,
        speed,
      );
    } else {
      print('⚠️ HOST: SignalR not connected, skipping broadcast');
    }
  }

  void _startPeriodicSync() {
    if (!_isHost) return;
    
    print('📺 HOST: Starting video sync broadcasting');
    
    // Reduced sync frequency: Broadcast every 3 seconds for smoother playback
    _syncTimer = Timer.periodic(Duration(seconds: 3), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_hubService.isConnected) {
        _broadcastVideoState();
      }
    });
  }

  // Connection monitoring removed - causing instability

  void _setupNetworkCallbacks() {
    _networkMobility.onConnected = () async {
      print('🌐 Network reconnected');
      setState(() {
        _isReconnecting = false;
        _networkStatus = 'Connected';
      });
      
      Env.clearCache();
      await Env.initialize();
      _hlsService = HLSIntegrationService(baseUrl: Env.baseUrl);
      
      // Get saved state BEFORE reconnecting
      final lastPosition = _networkMobility.getLastPosition();
      final wasPlaying = _networkMobility.wasPlaying();
      
      print('💾 Attempting to resume: position=${lastPosition?.toStringAsFixed(1)}s, wasPlaying=$wasPlaying');
      
      // Reconnect SignalR
      await _hubService.connect();
      await _hubService.joinRoom(
        widget.room.id,
        _currentUserId ?? 'anonymous',
        _currentUserName ?? 'Anonymous',
        isHost: _isHost,
      );
      
      // Wait for SignalR to stabilize
      await Future.delayed(Duration(milliseconds: 500));
      
      // Reinitialize video player if not initialized
      if (!_videoPlayerController.value.isInitialized) {
        print('🔄 Video player not initialized, reinitializing...');
        try {
          await _videoPlayerController.initialize();
          print('✅ Video player reinitialized successfully');
        } catch (e) {
          print('❌ Failed to reinitialize video player: $e');
          // If reinitialization fails, try recreating the video player
          print('🔄 Attempting to recreate video player...');
          await _initializeVideo();
        }
      }
      
      // Resume playback if it was playing
      if (lastPosition != null && lastPosition > 0) {
        try {
          // Ensure video player is initialized
          if (_videoPlayerController.value.isInitialized) {
            print('📺 Seeking to saved position: ${lastPosition.toStringAsFixed(1)}s');
            await _videoPlayerController.seekTo(
              Duration(milliseconds: (lastPosition * 1000).toInt()),
            );
            
            if (wasPlaying == true) {
              print('▶️ Resuming playback');
              await _videoPlayerController.play();
            }
            
            print('✅ Position restored successfully');
          } else {
            print('❌ Video player still not initialized after retry');
          }
        } catch (e) {
          print('❌ Failed to resume position: $e');
        }
      }
      
      // Clear saved state AFTER successfully resuming
      _networkMobility.clearSavedState();
    };
    
    _networkMobility.onDisconnected = () {
      print('⚠️ Network disconnected');
      
      // Save current state
      final position = _videoPlayerController.value.position.inSeconds.toDouble();
      final isPlaying = _videoPlayerController.value.isPlaying;
      
      _networkMobility.savePlaybackState(
        position: position,
        isPlaying: isPlaying,
        roomId: widget.room.id,
      );
      
      setState(() {
        _isReconnecting = true;
        _networkStatus = 'Disconnected - Reconnecting...';
      });
    };
    
    _networkMobility.onNetworkChanged = (oldType, newType) {
      print('🔀 Network switched: $oldType → $newType');
      
      setState(() {
        _networkStatus = 'Switched to ${_networkMobility.currentConnection}';
      });
      
      () async {
        Env.clearCache();
        await Env.initialize();
        _hlsService = HLSIntegrationService(baseUrl: Env.baseUrl);
        await _initializeVideo();
      }();
      
      // Show quality recommendation
      final recommendedQuality = _networkMobility.getRecommendedQuality();
      if (_isHLSEnabled && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Network changed. Recommended quality: $recommendedQuality'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    };
    
    _networkMobility.onNetworkInfo = (message) {
      setState(() => _networkStatus = message);
    };
  }

  Future<void> _initializeWebRTC() async {
    try {
      print('🎥 Initializing P2P Chunk Manager for ${_isHost ? "HOST" : "MEMBER"}');
      
      // Initialize P2P Chunk Manager (Module 6.3: P2P Streaming)
      _chunkManager = P2PChunkManager(
        videoUrl: widget.room.videoUrl,
        roomId: widget.room.id,
        isHost: _isHost,
        webrtcService: _webrtcService, // Pass WebRTC service for P2P transfer
      );
      
      // Set up chunk manager callbacks
      _chunkManager.onDownloadProgress = (progress) {
        setState(() {
          _chunkDownloadProgress = progress;
        });
        print('📦 Chunk download progress: ${progress.toStringAsFixed(1)}%');
      };
      
      _chunkManager.onStatsUpdate = (stats) {
        setState(() {
          _p2pStats = stats;
        });
        
        if (_isHost) {
          print('📊 HOST Stats: ${stats['downloadedChunks']}/${stats['totalChunks']} chunks ready to share');
        } else {
          print('📊 MEMBER Stats: P2P ratio ${stats['p2pRatio'].toStringAsFixed(1)}% | Server load reduction: ${stats['serverLoadReduction']}');
        }
      };
      
      _chunkManager.onPeerChunksUpdated = (peerId, chunks) {
        print('📊 Peer $peerId has ${chunks.length} chunks available');
      };
      
      // Initialize chunk manager
      await _chunkManager.initialize();
      
      // Mark chunk manager as initialized
      setState(() {
        _isChunkManagerInitialized = true;
      });
      
      // Set up WebRTC for P2P chunk transfer
      _webrtcService.onConnectionStateChanged = (state) {
        setState(() {
          _p2pConnectionState = state.toString().split('.').last;
          _p2pIsConnected = state == RTCIceConnectionState.RTCIceConnectionStateConnected;
        });
        print('🔗 P2P Connection State: $_p2pConnectionState');
        
        if (_p2pIsConnected) {
          // Exchange chunk availability when P2P connected
          _exchangeChunkAvailability();
        }
      };
      
      _webrtcService.onError = (error) {
        print('❌ P2P Error: $error');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: AppTheme.warningColor,
            duration: const Duration(seconds: 3),
          ),
        );
        
        // Fall back to HTTP streaming
        setState(() {
          _isP2PEnabled = false;
        });
      };
      
      // CRITICAL: Set up ICE candidate sending via SignalR
      _webrtcService.onICECandidate = (candidateString) {
        if (_peerConnectionId != null) {
          print('🧊 Sending ICE candidate to peer $_peerConnectionId');
          _hubService.sendICECandidate(widget.room.id, _peerConnectionId!, candidateString);
        } else {
          print('⚠️ Cannot send ICE candidate: peerConnectionId is null');
        }
      };
      
      // Listen for WebRTC signaling events from SignalR
      // WebRTC listeners are in _listenToHubEvents() to avoid duplicate subscriptions
      
      if (_isHost) {
        // Host: Initialize as broadcaster
        await _webrtcService.initializeAsHost();
        
        // ⚠️ CRITICAL: The chunk manager already set onChunkRequested callback
        // in _setupWebRTCCallbacks() during initialize(). DO NOT overwrite it!
        // The callback chain is: WebRTC receives request → calls onChunkRequested 
        // → chunk manager handles it → sends chunk back
        
        print('✅ HOST: WebRTC initialized - Ready to share ${_chunkManager.getAvailableChunks().length} chunks');
        setState(() => _isP2PEnabled = true);
        
        // WebRTC offer creation is handled in _userJoinedSubscription below
      } else {
        // Member: Initialize as receiver
        await _webrtcService.initializeAsMember(
          onStreamReceived: (stream) {
            // Not used for chunk-based P2P
            print('✅ MEMBER: P2P connection established');
          },
        );
        
        print('✅ MEMBER: WebRTC initialized for P2P chunk receiving');
        setState(() => _isP2PEnabled = true);
        
        // Start monitoring WebRTC status
        _startWebRTCStatusMonitoring();
        
        // Request connection from host
        await _requestP2PConnectionFromHost();
        
        // Start downloading remaining chunks
        _chunkManager.downloadNextChunk();
      }
    } catch (e) {
      print('❌ WebRTC initialization failed: $e');
      setState(() => _isP2PEnabled = false);
    }
  }
  
  /// Exchange chunk availability with connected peers (Module 6.14: Peer Log Manager)
  void _exchangeChunkAvailability() {
    final availableChunks = _chunkManager.getAvailableChunks();
    print('📤 Broadcasting chunk availability: ${availableChunks.length} chunks');
    
    // This will be sent via WebRTC data channel or SignalR
    // For now, just log it
  }
  
  Future<void> _requestP2PConnectionFromHost() async {
    // For now, members will wait for host to send offer
    // The host will send offer when member joins
    print('⏳ Waiting for WebRTC offer from host...');
  }

  Future<void> _initializeRoom() async {
    print('');
    print('╔══════════════════════════════════════════════════════════════════════╗');
    print('║             🚀 _initializeRoom() STARTING                            ║');
    print('╚══════════════════════════════════════════════════════════════════════╝');
    
    final prefs = await SharedPreferences.getInstance();
    _currentUserId = prefs.getString('userId');
    _currentUserName = prefs.getString('userName');
    
    // Fallback to room host info if user info not found
    if (_currentUserId == null || _currentUserId!.isEmpty) {
      _currentUserId = widget.room.hostUserId;
    }
    if (_currentUserName == null || _currentUserName!.isEmpty) {
      _currentUserName = widget.room.hostUserName;
    }
    
    _isHost = widget.room.hostUserId == _currentUserId;
    
    print('📋 Room initialized with:');
    print('   - Room ID: ${widget.room.id}');
    print('   - User ID: $_currentUserId');
    print('   - User Name: $_currentUserName');
    print('   - Is Host: $_isHost');
    print('   - Room Host: ${widget.room.hostUserId}');

    // Initialize network monitoring
    await _networkMobility.initialize();
    
    await _loadVideoMetadata();
    await _initializeVideo();
    await _loadSubtitles();
    await _loadAudioTracks();
    
    // Initialize WebRTC BEFORE connecting
    // This ensures peer connection is ready when offer arrives
    await _initializeWebRTC();
    
    // Set up event listeners BEFORE connecting/joining
    // This ensures WebRTC offer can be received when member joins
    _listenToHubEvents();
    
    await _connectToHub();
    
    print('');
    print('╔══════════════════════════════════════════════════════════════════════╗');
    print('║             ✅ _initializeRoom() COMPLETE                            ║');
    print('╚══════════════════════════════════════════════════════════════════════╝');
  }
  
  Future<void> _loadVideoMetadata() async {
    try {
      print('📹 Loading video metadata for: ${widget.room.videoId}');
      final response = await http.get(
        Uri.parse('${Env.baseUrl}/api/file/${widget.room.videoId}'),
      );
      
      if (response.statusCode == 200) {
        final videoData = json.decode(response.body);
        setState(() {
          _introStartTime = videoData['introStartTime'];
          _introEndTime = videoData['introEndTime'];
        });
        print('✅ Video metadata loaded - Intro: ${_introStartTime}s to ${_introEndTime}s');
      }
    } catch (e) {
      print('⚠️ Error loading video metadata: $e');
    }
  }
  
  Future<void> _loadSubtitles() async {
    try {
      print('📝 Loading subtitles for video: ${widget.room.videoId}');
      final subtitles = await _subtitleApiService.getSubtitlesForVideo(widget.room.videoId);
      setState(() {
        _availableSubtitles = subtitles;
      });
      print('✅ Loaded ${subtitles.length} subtitles');
    } catch (e) {
      print('❌ Error loading subtitles: $e');
    }
  }

  Future<void> _loadAudioTracks() async {
    try {
      print('🔊 Loading audio tracks for video: ${widget.room.videoId}');
      final audioTracks = await _audioTrackApiService.getAudioTracksByVideoId(widget.room.videoId);
      print('✅ Loaded ${audioTracks.length} audio tracks');
      
      setState(() {
        _availableAudioTracks = audioTracks;
        // Select default audio track if available
        if (_availableAudioTracks.isNotEmpty) {
          _selectedAudioTrack = _availableAudioTracks.firstWhere(
            (track) => track.isDefault,
            orElse: () => _availableAudioTracks.first,
          );
        }
      });
    } catch (e) {
      print('❌ Error loading audio tracks: $e');
    }
  }

  Future<void> _initializeVideo() async {
    String videoUrl = widget.room.videoUrl;
    print('🎬 ${_isHost ? "HOST" : "MEMBER"}: ========== VIDEO INITIALIZATION DEBUG ==========');
    print('🎬 ${_isHost ? "HOST" : "MEMBER"}: Room ID: ${widget.room.id}');
    print('🎬 ${_isHost ? "HOST" : "MEMBER"}: Video ID: ${widget.room.videoId}');
    print('🎬 ${_isHost ? "HOST" : "MEMBER"}: Original video URL: $videoUrl');
    print('🎬 ${_isHost ? "HOST" : "MEMBER"}: Video duration from database: ${widget.room.videoDuration} seconds');
    
    // Validate video URL
    if (videoUrl.isEmpty) {
      print('❌ Video URL is empty!');
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Video URL is missing. Please select a valid video.'),
            backgroundColor: AppTheme.errorColor,
            duration: Duration(seconds: 5),
          ),
        );
      }
      return;
    }
    
    // Try to initialize HLS if available
    try {
      print('🔍 Checking HLS availability for video: ${widget.room.videoId}');
      final playbackInfo = await _hlsService.initializeVideo(widget.room.videoId);
      print('🔍 HLS check result: isHLS=${playbackInfo.isHLS}, videoUrl=${playbackInfo.videoUrl}');
      
      if (playbackInfo.isHLS) {
        videoUrl = _normalizeToCurrentBase(playbackInfo.videoUrl);
        _isHLSEnabled = true;
        _availableQualities = playbackInfo.availableQualities;
        _currentQuality = _hlsService.isAdaptiveMode ? 'Auto' : _hlsService.selectedQuality;
        print('✅ HLS enabled with ${_availableQualities.length} qualities');
        print('🎬 Using HLS URL: $videoUrl');
      } else {
        print('ℹ️ HLS not available, using original video');
        print('🔍 Original URL before processing: $videoUrl');
        if (!videoUrl.startsWith('http')) {
          videoUrl = videoUrl.startsWith('/') 
              ? '${Env.baseUrl}$videoUrl'
              : '${Env.baseUrl}/$videoUrl';
        }
        videoUrl = _normalizeToCurrentBase(videoUrl);
        print('🔍 Original URL after processing: $videoUrl');
      }
    } catch (e) {
      print('⚠️ HLS initialization failed: $e, using original video');
      print('🔍 Original URL before processing: $videoUrl');
      if (!videoUrl.startsWith('http')) {
        videoUrl = videoUrl.startsWith('/') 
            ? '${Env.baseUrl}$videoUrl'
            : '${Env.baseUrl}/$videoUrl';
      }
      videoUrl = _normalizeToCurrentBase(videoUrl);
      print('🔍 Original URL after processing: $videoUrl');
    }
    
    print('🎬 ${_isHost ? "HOST" : "MEMBER"}: Final video URL: $videoUrl');
    
    // Validate final URL format
    Uri? videoUri;
    try {
      videoUri = Uri.parse(videoUrl);
      if (!videoUri.hasScheme || (!videoUri.scheme.startsWith('http') && !videoUri.scheme.startsWith('file'))) {
        throw FormatException('Invalid URL scheme: ${videoUri.scheme}');
      }
    } catch (e) {
      print('❌ Invalid video URL format: $e');
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Invalid video URL: $videoUrl'),
            backgroundColor: AppTheme.errorColor,
            duration: const Duration(seconds: 5),
          ),
        );
      }
      return;
    }
    
    print('🎬 ${_isHost ? "HOST" : "MEMBER"}: Initializing video player with URL: $videoUrl');
    _videoPlayerController = VideoPlayerController.networkUrl(videoUri);

    try {
      print('🎬 ${_isHost ? "HOST" : "MEMBER"}: Starting video initialization...');
      await _videoPlayerController.initialize();
      print('✅ ${_isHost ? "HOST" : "MEMBER"}: Video initialized successfully!');
      print('🎬 ${_isHost ? "HOST" : "MEMBER"}: Video duration from file: ${_videoPlayerController.value.duration}');
      print('🎬 ${_isHost ? "HOST" : "MEMBER"}: Video size: ${_videoPlayerController.value.size}');
      
      // Check if video file has corrupted duration metadata
      final fileDuration = _videoPlayerController.value.duration.inSeconds;
      if (fileDuration == 0 && widget.room.videoDuration > 0) {
        print('⚠️ ${_isHost ? "HOST" : "MEMBER"}: Video file has corrupted duration metadata!');
        print('⚠️ ${_isHost ? "HOST" : "MEMBER"}: File duration: $fileDuration seconds');
        print('⚠️ ${_isHost ? "HOST" : "MEMBER"}: Database duration: ${widget.room.videoDuration} seconds');
        print('✅ ${_isHost ? "HOST" : "MEMBER"}: Will use database duration for subtitle timing');
      }
    } catch (e) {
      print('❌ ${_isHost ? "HOST" : "MEMBER"}: Video initialization FAILED: $e');
      setState(() => _isLoading = false);
      
      // Show error to user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load video: $e'),
            backgroundColor: AppTheme.errorColor,
            duration: Duration(seconds: 5),
          ),
        );
      }
      return;
    }

    print('🎬 ${_isHost ? "HOST" : "MEMBER"}: Creating Chewie controller...');
    print('🎬 ${_isHost ? "HOST" : "MEMBER"}: Video aspect ratio: ${_videoPlayerController.value.aspectRatio}');
    print('🎬 ${_isHost ? "HOST" : "MEMBER"}: Show controls: $_isHost');
    
    // Add video position listener for auto-play and skip intro
    _videoPlayerController.addListener(_checkForAutoPlayNextEpisode);
    
    _chewieController = ChewieController(
      videoPlayerController: _videoPlayerController,
      autoPlay: false, // Never auto-play, wait for sync
      looping: false,
      allowFullScreen: true,
      allowMuting: true,
      showControls: _isHost, // Only host can control
      aspectRatio: _videoPlayerController.value.aspectRatio,
      overlay: _buildSubtitleOverlay(),
    );
    
    print('✅ ${_isHost ? "HOST" : "MEMBER"}: Chewie controller created successfully!');

    // For HOST: Start from stored position and state
    if (_isHost) {
      // Seek to current position
      if (widget.room.currentPosition > 0) {
        await _videoPlayerController.seekTo(
          Duration(milliseconds: (widget.room.currentPosition * 1000).toInt()),
        );
      }

      if (widget.room.isPlaying) {
        await _videoPlayerController.play();
        Future.delayed(Duration(milliseconds: 100), () => _broadcastVideoState());
      }
    } else {
      // For MEMBERS: Start paused at beginning, wait for host sync
      print('📺 Member initialized video - waiting for host sync');
      await _videoPlayerController.seekTo(Duration.zero);
      await _videoPlayerController.pause();
    }

    // Listen to video state changes for hosts
    if (_isHost) {
      _videoPlayerController.addListener(_onVideoStateChange);
      // Start periodic sync broadcasting
      _startPeriodicSync();
    }

    _videoPlayerController.addListener(_onSubtitleTick);
    _onSubtitleTick();

    setState(() => _isLoading = false);
  }
  
  String _normalizeToCurrentBase(String url) {
    try {
      final base = Uri.parse(Env.baseUrl);
      final u = Uri.parse(url);
      if (!u.hasScheme || u.host.isEmpty) {
        return url.startsWith('/') ? '${Env.baseUrl}$url' : '${Env.baseUrl}/$url';
      }
      if (u.host == base.host && (base.hasPort ? u.port == base.port : true) && u.scheme == base.scheme) {
        return url;
      }
      final normalized = Uri(
        scheme: base.scheme,
        host: base.host,
        port: base.hasPort ? base.port : null,
        path: u.path,
        query: u.query,
        fragment: u.fragment,
      ).toString();
      return normalized;
    } catch (_) {
      return url;
    }
  }

  Future<void> _connectToHub() async {
    try {
      print('');
      print('╔══════════════════════════════════════════════════════════════════════╗');
      print('║             📡 _connectToHub() STARTING                              ║');
      print('║  Room ID: ${widget.room.id}');
      print('║  User: $_currentUserName ($_currentUserId)');
      print('║  Is Host: $_isHost');
      print('╚══════════════════════════════════════════════════════════════════════╝');
      print('');
      
      // CRITICAL: Reset room state to ensure clean join
      _hubService.resetRoomState();
      
      print('🔗 Step 1: Connecting to SignalR hub...');
      await _hubService.connect();
      print('✅ Step 1 Complete: SignalR connected');
      
      print('🔗 Step 2: Calling joinRoom...');
      
      await _hubService.joinRoom(
        widget.room.id,
        _currentUserId ?? 'anonymous',
        _currentUserName ?? 'Anonymous',
        isHost: _isHost,
      );
      
      print('✅ Step 2 Complete: joinRoom returned');
      print('');
      
      setState(() {
        _hasJoinedRoom = true;
      });

      // For members: Request initial video state once, then rely on periodic broadcasts
      if (!_isHost) {
        print('📺 MEMBER: Requesting initial video state');
        
        // Wait for join to complete
        await Future.delayed(Duration(milliseconds: 1000));
        
        // Request initial state once
        _hubService.requestVideoState(widget.room.id);
        
        // Request again after 3 seconds if still at position 0 (fallback)
        Future.delayed(Duration(seconds: 3), () {
          if (mounted && _videoPlayerController.value.position.inMilliseconds == 0) {
            print('📺 MEMBER: Still at position 0, requesting state again');
            _hubService.requestVideoState(widget.room.id);
          }
        });
      }
    } catch (e) {
      print('❌ Failed to connect: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Connection failed: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _listenToHubEvents() {
    // Video state changes
    _videoStateSubscription = _hubService.videoStateChanged.listen((data) {
      if (!_isHost && !_isSyncing) {
        // Handle both lowercase and PascalCase keys (backend sends lowercase)
        // Convert to double safely (handles both int and double from JSON)
        final positionValue = data['position'] ?? data['Position'] ?? 0.0;
        final position = (positionValue is int) ? positionValue.toDouble() : positionValue as double;
        
        final state = (data['state'] ?? data['State'] ?? 'paused') as String;
        final isPlaying = state == 'playing';
        final isInitialSync = (data['isInitialSync'] ?? data['IsInitialSync']) == true;
        print('📺 MEMBER RECEIVED ${isInitialSync ? "INITIAL" : "BROADCAST"}: position=${position.toStringAsFixed(1)}s, playing=$isPlaying');
        _syncToState(data);
      }
    });

    // Video state requested (for host only)
    if (_isHost) {
      _hubService.videoStateRequested.listen((requesterId) {
        print('📺 Host received video state request from: $requesterId');
        final position = _videoPlayerController.value.position.inMilliseconds / 1000.0;
        final isPlaying = _videoPlayerController.value.isPlaying;
        final speed = _videoPlayerController.value.playbackSpeed;
        
        print('📺 Host sending video state response: position=${position.toStringAsFixed(1)}s, playing=$isPlaying, speed=$speed');
        
        _hubService.sendVideoStateResponse(
          widget.room.id,
          requesterId,
          isPlaying ? 'playing' : 'paused',
          position,
          speed,
        );
      });
    }
    
    // For members: Listen to periodic broadcasts from host
    if (!_isHost) {
      print('📺 MEMBER: Listening for video state broadcasts from host');
    }

    // User joined
    _userJoinedSubscription = _hubService.userJoined.listen((data) async {
      try {
        final userName = data['UserName'] ?? 'Unknown';
        final userId = data['UserId'] ?? 'Unknown';
        final connectionId = data['ConnectionId'] ?? 'Unknown';
        final isHostJoining = data['IsHost'] == true;
        
        print('\n\n🔔🔔🔔 USER JOINED EVENT 🔔🔔🔔');
        print('👤 User joined: $userName (UserId: $userId, ConnectionId: $connectionId), isHost: $isHostJoining');
        print('🔍 MY _isHost value: $_isHost');
        print('🔍 Should send offer? _isHost($_isHost) && !isHostJoining(!$isHostJoining) = ${_isHost && !isHostJoining}');
        
        // If I'm the host and a member joined, create and send WebRTC offer
        if (_isHost && !isHostJoining) {
          print('✅ CONDITIONS MET: I am HOST, a MEMBER joined - creating WebRTC offer');
          print('📤 Creating and sending WebRTC offer to member: $userName');
          
          // Store member connection ID for ICE candidate exchange
          _peerConnectionId = connectionId;
          print('📝 HOST: Stored peer (member) connection ID: $_peerConnectionId');
          
          try {
            // Create offer using existing peer connection (already initialized with data channel)
            print('📡 HOST: Creating offer for member: $userName');
            final offer = await _webrtcService.createOffer();
            print('📡 HOST: Offer created, length: ${offer.length} chars');
            
            // Send offer to the member
            print('📡 HOST: Sending offer to ${connectionId}...');
            await _hubService.sendWebRTCOffer(widget.room.id, connectionId, offer);
            
            print('✅ WebRTC offer sent to $userName (ConnectionId: $connectionId)');
            print('⏳ HOST: Waiting for answer from member...');
            
            // Set a timeout to check if we received an answer
            Future.delayed(Duration(seconds: 10), () {
              if (mounted && _webrtcService.connectionState == RTCIceConnectionState.RTCIceConnectionStateNew) {
                print('\n⚠️⚠️⚠️ HOST WARNING: No answer received after 10 seconds! ⚠️⚠️⚠️');
                print('⚠️ ICE state still at: ${_webrtcService.connectionState}');
                print('⚠️ Check if member sent answer and if backend forwarded it');
                print('⚠️ Member should have logged "✅ MEMBER: WebRTC answer sent to host"');
                print('⚠️ Backend should have logged "📡 WebRTC: SendWebRTCAnswer"');
              }
            });
          } catch (e, stackTrace) {
            print('❌ Failed to send WebRTC offer to $userName: $e');
            print('❌ Stack trace: $stackTrace');
          }
        } else {
          print('🚫 NOT sending offer: _isHost=$_isHost, isHostJoining=$isHostJoining');

          // Special case: host joins after members are already in the room.
          // In that scenario `isHostJoining` is true (self join) so the guard above blocks sending.
          // If there are existing members, immediately create/send an offer to them.
          final memberCount = ((data['MemberCount'] ?? data['memberCount'] ?? 0) as num?)?.toInt() ?? 0;
          // If we joined as host and there are already members present, immediately send offers
          // to everyone except the host. Use >=1 so we handle the common case of one member already waiting.
          if (_isHost && isHostJoining && memberCount >= 1) {
            print('⚡ HOST JOINED LATE: $memberCount members present. Sending offer to existing members.');
            try {
              final members = await _hubService.getRoomMembers(widget.room.id);
              final existingMembers = members.where((m) {
                final id = (m['UserId'] ?? m['userId'] ?? '').toString();
                final isHostUser = id == widget.room.hostUserId;
                return !isHostUser;
              }).toList();

              if (existingMembers.isEmpty) {
                print('⚠️ HOST JOINED LATE: No non-host members found despite memberCount=$memberCount');
              }

              for (final member in existingMembers) {
                final targetConnectionId = (member['ConnectionId'] ?? member['connectionId'] ?? '').toString();
                final targetUserName = (member['UserName'] ?? member['userName'] ?? 'Member').toString();

                if (targetConnectionId.isEmpty) {
                  print('❌ HOST JOINED LATE: Missing connectionId for $targetUserName, skipping offer');
                  continue;
                }

                _peerConnectionId = targetConnectionId;
                print('📡 HOST JOINED LATE: Creating offer for existing member $targetUserName ($targetConnectionId)');
                final offer = await _webrtcService.createOffer();
                await _hubService.sendWebRTCOffer(widget.room.id, targetConnectionId, offer);
                print('✅ HOST JOINED LATE: Offer sent to $targetUserName ($targetConnectionId)');
              }
            } catch (e, stackTrace) {
              print('❌ HOST JOINED LATE: Failed to send offers to existing members: $e');
              print('❌ Stack trace: $stackTrace');
            }
          }
        }
        
        // If I'm not the host and the host rejoined, request video state
        if (!_isHost && isHostJoining && data['UserId'] == widget.room.hostUserId) {
          print('📺 Host rejoined, requesting video state');
          _hostHasRejoined = true;
          
          Future.delayed(Duration(milliseconds: 500), () {
            _hubService.requestVideoState(widget.room.id);
          });
        }
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$userName joined'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } catch (e, stackTrace) {
        print('❌ Error handling user joined: $e');
        print('Stack trace: $stackTrace');
      }
    });

    // User left
    _userLeftSubscription = _hubService.userLeft.listen((data) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${data['UserName']} left'),
          duration: const Duration(seconds: 2),
        ),
      );
    });

    // Member count
    _memberCountSubscription = _hubService.memberCount.listen((count) {
      // Update member count UI if needed
    });

    // Removed from room
    _removedFromRoomSubscription = _hubService.removedFromRoom.listen((data) {
      _showDialogAndExit('Removed from Room', data['Reason'] ?? 'You have been removed');
    });

    // Host disconnected - with 10 second grace period on backend
    // Only show dialog if backend confirms host is truly gone (not just a temp disconnect)
    if (!_isHost) {
      _hostDisconnectedSubscription = _hubService.hostDisconnected.listen((roomId) async {
        // Debug print removed
        if (roomId == widget.room.id && _hasJoinedRoom && mounted) {
          // Reset the rejoin flag
          _hostHasRejoined = false;
          
          // Wait 5 more seconds to give host time to rejoin
          // Debug print removed
          await Future.delayed(Duration(seconds: 5));
          
          // Check if host has rejoined
          if (_hostHasRejoined) {
            // Debug print removed
            return;
          }
          
          // Check if we're still connected and receiving updates
          if (_hubService.isConnected && mounted) {
            // Debug print removed
            return;
          }
          
          // Host is truly gone
          if (mounted) {
            // Debug print removed
            _showDialogAndExit('Host Disconnected', 'The room host has left. The room will close.');
          }
        }
      });
    }

    // Room closed by host - kicks everyone out
    _roomClosedSubscription = _hubService.roomClosed.listen((data) {
      print('🚪 Room closed event received in room detail screen: $data');
      print('🚪 Current room ID: ${widget.room.id}');
      print('🚪 Event room ID: ${data['RoomId'] ?? data['roomId']}');
      
      // Check both PascalCase and camelCase
      final eventRoomId = data['RoomId'] ?? data['roomId'];
      
      if (mounted && eventRoomId == widget.room.id) {
        print('✅ Room IDs match, showing close dialog');
        final message = data['Message'] ?? data['message'] ?? 'The host has closed the room';
        _showDialogAndExit('Room Closed', message);
      } else {
        print('⚠️ Room IDs do not match or not mounted');
      }
    });
    
    // WebRTC Offer (for members)
    _webrtcOfferSubscription = _hubService.webrtcOffer.listen((data) async {
      print('\n\n🎯🎯🎯 WEBRTC OFFER EVENT RECEIVED 🎯🎯🎯');
      print('📨 Is Host: $_isHost');
      print('📨 Offer data keys: ${data.keys.toList()}');
      
      if (!_isHost) {
        final fromConnectionId = data['FromConnectionId'] ?? data['fromConnectionId'] ?? data['FromUserId'] ?? '';
        final offer = (data['Offer'] ?? data['offer'] ?? '') as String;
        print('📨 MEMBER: Received WebRTC offer from $fromConnectionId');
        print('📨 MEMBER: Offer length: ${offer.length} chars');
        
        // Store host connection ID for ICE candidate exchange
        _peerConnectionId = fromConnectionId;
        print('📝 MEMBER: Stored peer (host) connection ID: $_peerConnectionId');
        
        if (offer.isNotEmpty && fromConnectionId.isNotEmpty) {
          try {
            // handleOffer returns the answer SDP - we need to send it back!
            final answerSdp = await _webrtcService.handleOffer(offer);
            print('✅ MEMBER: handleOffer() completed successfully');
            print('📤 MEMBER: Answer SDP length: ${answerSdp.length} chars');
            
            // CRITICAL: Send answer back to host via SignalR
            if (answerSdp.isNotEmpty) {
              print('📤 MEMBER: Sending WebRTC answer back to host ($fromConnectionId)...');
              await _hubService.sendWebRTCAnswer(widget.room.id, fromConnectionId, answerSdp);
              print('✅ MEMBER: WebRTC answer sent to host');
            } else {
              print('❌ MEMBER: Answer is empty');
            }
          } catch (e) {
            print('❌ MEMBER: handleOffer() failed: $e');
          }
        } else {
          print('❌ MEMBER: Offer is empty or fromConnectionId is missing!');
        }
      } else {
        print('🚫 Ignoring offer because I am the host');
      }
      print('🎯🎯🎯 WEBRTC OFFER EVENT PROCESSING COMPLETE 🎯🎯🎯\n\n');
    });

    // WebRTC Answer (for host)
    _webrtcAnswerSubscription = _hubService.webrtcAnswer.listen((data) async {
      if (_isHost) {
        final fromConnectionId = data['FromConnectionId'] ?? data['fromConnectionId'] ?? data['FromUserId'] ?? 'Unknown';
        final answer = (data['Answer'] ?? data['answer'] ?? '') as String;
        print('\n📨📨📨 HOST: Received WebRTC ANSWER from member $fromConnectionId 📨📨📨');
        print('📨 Answer length: ${answer.length} chars');
        
        if (answer.isNotEmpty) {
          print('📥 HOST: Processing answer...');
          await _webrtcService.handleAnswer(answer);
          print('✅ HOST: Answer processed - ICE negotiation should start now');
        } else {
          print('❌ HOST: Answer is empty!');
        }
      }
    });

    // ICE Candidate
    _iceCandidateSubscription = _hubService.iceCandidate.listen((data) async {
      final fromConnectionId = data['FromConnectionId'] ?? data['fromConnectionId'] ?? data['FromUserId'] ?? 'Unknown';
      final candidate = (data['Candidate'] ?? data['candidate'] ?? '') as String;
      print('🧊 Received ICE candidate from $fromConnectionId');
      
      if (candidate.isNotEmpty) {
        await _webrtcService.addICECandidate(candidate);
        print('✅ ICE candidate added');
      }
    });
  }

  Widget _buildNetworkStatusIndicator() {
    if (_networkStatus == null) return const SizedBox.shrink();
    
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingS,
        vertical: AppTheme.spacingXS,
      ),
      margin: const EdgeInsets.only(left: AppTheme.spacingXS),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _networkMobility.isConnected
              ? [
                  AppTheme.successColor.withOpacity(0.2),
                  AppTheme.successColor.withOpacity(0.1),
                ]
              : [
                  AppTheme.warningColor.withOpacity(0.2),
                  AppTheme.warningColor.withOpacity(0.1),
                ],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusS),
        border: Border.all(
          color: _networkMobility.isConnected
              ? AppTheme.successColor
              : AppTheme.warningColor,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _networkMobility.isOnWiFi
                ? Icons.wifi
                : _networkMobility.isOnMobileData
                    ? Icons.signal_cellular_alt
                    : Icons.signal_wifi_off,
            color: _networkMobility.isConnected
                ? AppTheme.successColor
                : AppTheme.warningColor,
            size: 14,
          ),
          const SizedBox(width: AppTheme.spacingXS),
          Flexible(
            child: Text(
              _networkStatus!,
              style: TextStyle(
                color: _networkMobility.isConnected
                    ? AppTheme.successColor
                    : AppTheme.warningColor,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  void _showDialogAndExit(String title, String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _syncToState(Map<String, dynamic> state) async {
    if (_isSyncing || _isHost) return; // Host should never sync to others
    
    _isSyncing = true;
    
    try {
      // Handle both lowercase and PascalCase keys (backend sends lowercase)
      // Convert to double safely (handles both int and double from JSON)
      final positionValue = state['position'] ?? state['Position'] ?? 0.0;
      final position = (positionValue is int) ? positionValue.toDouble() : positionValue as double;
      
      final stateStr = (state['state'] ?? state['State'] ?? 'paused') as String;
      final isPlaying = stateStr == 'playing';
      
      final speedValue = state['speed'] ?? state['Speed'] ?? 1.0;
      final speed = (speedValue is int) ? speedValue.toDouble() : speedValue as double;

      // Check if we're already close to the target position (within 3 seconds)
      final currentPosition = _videoPlayerController.value.position.inMilliseconds / 1000.0;
      final drift = (position - currentPosition).abs();
      
      // Only sync if drift is significant (more than 3 seconds) or play/pause state changed
      final currentlyPlaying = _videoPlayerController.value.isPlaying;
      final stateChanged = isPlaying != currentlyPlaying;
      
      if (drift < 3.0 && !stateChanged) {
        // We're close enough and state is correct - just let it play naturally
        print('✅ MEMBER: Already in sync (drift: ${drift.toStringAsFixed(1)}s)');
        _isSyncing = false;
        return;
      }

      print('🎬 MEMBER SYNC: position=${position.toStringAsFixed(1)}s, playing=$isPlaying, drift=${drift.toStringAsFixed(1)}s');

      // Only seek if drift is significant
      if (drift >= 3.0) {
        // Pause first for clean sync
        if (_videoPlayerController.value.isPlaying) {
          await _videoPlayerController.pause();
        }

        // Seek to exact position
        final seekPosition = Duration(milliseconds: (position * 1000).round());
        await _videoPlayerController.seekTo(seekPosition);
        
        // Set playback speed
        await _videoPlayerController.setPlaybackSpeed(speed);
        
        // Minimal wait for seek
        await Future.delayed(Duration(milliseconds: 100));
        
        print('✅ MEMBER: Seeked to ${position.toStringAsFixed(1)}s');
      }
      
      // Set play/pause state
      if (isPlaying && !_videoPlayerController.value.isPlaying) {
        print('▶️ MEMBER: Playing');
        await _videoPlayerController.play();
      } else if (!isPlaying && _videoPlayerController.value.isPlaying) {
        print('⏸️ MEMBER: Paused');
        await _videoPlayerController.pause();
      }
    } catch (e) {
      print('❌ MEMBER: Sync error: $e');
    } finally {
      // Quick reset of sync flag
      _syncTimer?.cancel();
      _syncTimer = Timer(Duration(milliseconds: 200), () {
        _isSyncing = false;
      });
    }
  }

  void _onVideoStateChange() {
    if (!_isHost || _isSyncing) return;

    final position = _videoPlayerController.value.position.inMilliseconds / 1000.0;
    final isPlaying = _videoPlayerController.value.isPlaying;
    final speed = _videoPlayerController.value.playbackSpeed;
    
    final now = DateTime.now();
    final timeSinceLastSync = now.difference(_lastSyncTime).inMilliseconds;
    
    // Check if play/pause state changed
    final stateChanged = isPlaying != _lastIsPlaying;
    
    // Check if position jumped (seek)
    final positionJumped = (position - _lastPosition).abs() > 2.0;
    
    // Sync less frequently to prevent connection overload
    if (stateChanged || positionJumped || timeSinceLastSync > 2000) {
      _lastSyncTime = now;
      _lastIsPlaying = isPlaying;
      _lastPosition = position;

      // Broadcast only if connected
      if (_hubService.isConnected) {
        _broadcastVideoState();
      }

      // Update API less frequently
      if (stateChanged || timeSinceLastSync > 10000) {
        _apiService.updateRoomSyncState(
          widget.room.id,
          position,
          isPlaying,
          speed,
        );
      }
    }
  }

  // Old quality selector methods removed - now using HLS quality selector
  // See _showQualitySelector() and _switchQuality() for the working implementation
  
  void _showSubtitleSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.closed_caption, color: Colors.white),
                const SizedBox(width: 12),
                const Text(
                  'Subtitles',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(color: AppTheme.textTertiary),
            const SizedBox(height: 8),
            
            // Off option
            ListTile(
              leading: Icon(
                Icons.closed_caption_disabled,
                color: !_subtitlesEnabled ? AppTheme.primaryColor : AppTheme.textTertiary,
              ),
              title: const Text(
                'Off',
                style: TextStyle(color: Colors.white),
              ),
              trailing: !_subtitlesEnabled
                  ? const Icon(Icons.check, color: AppTheme.primaryColor)
                  : null,
              onTap: () {
                setState(() {
                  _subtitlesEnabled = false;
                  _selectedSubtitle = null;
                  _subtitleController = null;
                  _parsedSrt = null;
                  _currentSubtitleText = '';
                  _subtitleNotifier.value = '';
                });
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Subtitles disabled'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
            ),
            
            const Divider(color: AppTheme.textTertiary),
            
            // Auto-generated subtitle section
            if (_availableSubtitles.isNotEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  'Manual Subtitles',
                  style: TextStyle(
                    color: AppTheme.textTertiary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            
            // Available manual subtitles
            ..._availableSubtitles.map((subtitle) {
              final isSelected = _selectedSubtitle?.id == subtitle.id;
              return ListTile(
                leading: Icon(
                  Icons.subtitles,
                  color: isSelected ? AppTheme.primaryColor : AppTheme.textTertiary,
                ),
                title: Text(
                  '${subtitle.languageName} (Manual)',
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  subtitle.language.toUpperCase(),
                  style: const TextStyle(color: AppTheme.textTertiary),
                ),
                trailing: isSelected
                    ? const Icon(Icons.check, color: AppTheme.primaryColor)
                    : null,
                onTap: () => _selectSubtitle(subtitle),
              );
            }).toList(),
            
            // Auto-generated section
            const Divider(color: AppTheme.textTertiary),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Auto-Generated',
                style: TextStyle(
                  color: AppTheme.textTertiary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            
            // English auto-generated option
            ListTile(
              leading: const Icon(
                Icons.mic,
                color: AppTheme.successColor,
              ),
              title: const Row(
                children: [
                  Text(
                    'English (Auto-generated)',
                    style: TextStyle(color: Colors.white),
                  ),
                  SizedBox(width: 8),
                  Text(
                    '🤖',
                    style: TextStyle(fontSize: 16),
                  ),
                ],
              ),
              subtitle: const Text(
                'Generated from video audio',
                style: TextStyle(color: AppTheme.textTertiary, fontSize: 12),
              ),
              trailing: _selectedSubtitle == null && _subtitlesEnabled
                  ? const Icon(Icons.check, color: AppTheme.primaryColor)
                  : null,
              onTap: () => _selectAutoGeneratedSubtitle(),
            ),
            
            // Disclaimer
            const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: AppTheme.warningColor, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Auto-generated subtitles may contain errors',
                      style: TextStyle(
                        color: AppTheme.warningColor,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Future<void> _selectSubtitle(subtitle_model.Subtitle subtitle) async {
    Navigator.pop(context);
    
    try {
      // Show loading
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Loading ${subtitle.languageName} subtitles...'),
            duration: const Duration(seconds: 1),
          ),
        );
      }
      
      print('📝 Loading subtitle: ${subtitle.languageName}');
      print('📝 Subtitle ID: ${subtitle.id}');
      
      // Download subtitle file using API
      var subtitleContent = await _subtitleApiService.downloadSubtitle(subtitle.id);
      
      print('✅ Subtitle content loaded: ${subtitleContent.length} characters');
      print('📝 First 500 chars: ${subtitleContent.substring(0, subtitleContent.length > 500 ? 500 : subtitleContent.length)}');
      
      // Clean and normalize SRT content
      subtitleContent = subtitleContent.trim();
      
      // Ensure proper line endings (some files may have \r\n)
      subtitleContent = subtitleContent.replaceAll('\r\n', '\n');
      
      // Ensure there are blank lines between subtitle blocks
      subtitleContent = subtitleContent.replaceAll(RegExp(r'\n{3,}'), '\n\n');
      
      // Determine subtitle type from format
      SubtitleType subtitleType = SubtitleType.srt;
      if (subtitle.format.toLowerCase() == 'vtt') {
        subtitleType = SubtitleType.webvtt;
      }
      
      print('📝 Creating subtitle controller with type: $subtitleType');
      
      // Create subtitle controller
      final controller = SubtitleController(
        subtitleUrl: '', // We'll use subtitlesContent instead
        subtitlesContent: subtitleContent,
        subtitleType: subtitleType,
        showSubtitles: true, // Ensure subtitles are shown
      );
      
      // Parse SRT for custom overlay
      final parsed = _parseSrtContent(subtitleContent);

      setState(() {
        _selectedSubtitle = subtitle;
        _subtitleController = controller;
        _subtitlesEnabled = true;
        _parsedSrt = parsed;
      });
      
      _onSubtitleTick();
      print('✅ Subtitle controller created and enabled');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${subtitle.languageName} subtitles enabled'),
            duration: const Duration(seconds: 2),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      print('❌ Error loading subtitle: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load subtitles: $e'),
            duration: const Duration(seconds: 3),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
  
  Future<void> _selectAutoGeneratedSubtitle() async {
    Navigator.pop(context);
    
    setState(() {
      _isGeneratingSubtitles = true;
      _subtitleGenerationProgress = 0.0;
      _subtitleGenerationMessage = 'Initializing...';
    });
    
    // NOTE: Auto-generated subtitles are now created on the BACKEND using OpenAI Whisper
    // Admin must generate subtitles via: POST /api/Admin/videos/{videoId}/generate-subtitles
    // This function now just shows a message to the user
    
    setState(() {
      _isGeneratingSubtitles = false;
    });
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Auto-generated subtitles are created by the admin.\n'
            'Please contact the admin to generate subtitles for this video.',
          ),
          duration: Duration(seconds: 4),
          backgroundColor: AppTheme.warningColor,
        ),
      );
    }
  }
  
  // Audio Track Selector (Module 6.10)
  void _showAudioTrackSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.audiotrack, color: Colors.white),
                const SizedBox(width: 12),
                const Text(
                  'Audio Tracks',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(color: AppTheme.textTertiary),
            const SizedBox(height: 8),
            
            if (_availableAudioTracks.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No audio tracks available',
                  style: TextStyle(color: AppTheme.textTertiary),
                ),
              ),
            
            ..._availableAudioTracks.map((track) {
              final isSelected = _selectedAudioTrack?.id == track.id;
              return ListTile(
                leading: Icon(
                  Icons.music_note,
                  color: isSelected ? AppTheme.primaryColor : AppTheme.textTertiary,
                ),
                title: Row(
                  children: [
                    Text(
                      track.language,
                      style: const TextStyle(color: Colors.white),
                    ),
                    if (track.isDefault)
                      Container(
                        margin: const EdgeInsets.only(left: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'DEFAULT',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                subtitle: Text(
                  '${track.format} • ${(track.bitrate / 1000).toStringAsFixed(0)} kbps',
                  style: const TextStyle(color: AppTheme.textTertiary, fontSize: 12),
                ),
                trailing: isSelected
                    ? const Icon(Icons.check, color: AppTheme.primaryColor)
                    : null,
                onTap: () => _selectAudioTrack(track),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }
  
  Future<void> _selectAudioTrack(AudioTrack track) async {
    Navigator.pop(context);
    
    try {
      setState(() {
        _selectedAudioTrack = track;
      });
      
      // In a real implementation, you would switch the audio track here
      // For HLS/DASH streams, this would involve switching to a different rendition
      // For multi-track MP4, this would select a different audio track
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Switched to ${track.language} audio'),
            duration: const Duration(seconds: 2),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
      
      // Notify other room members of audio track change via SignalR
      await _hubService.sendAudioTrackChange(widget.room.id, track.id);
    } catch (e) {
      print('❌ Error switching audio track: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to switch audio track: $e'),
            duration: const Duration(seconds: 3),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  // HLS Quality Selector
  void _showQualitySelector() {
    if (!_isHLSEnabled || _availableQualities.isEmpty) return;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => QualitySelectorSheet(
        qualities: _hlsService.getAvailableQualities(),
        currentQuality: _currentQuality,
        isAdaptiveMode: _hlsService.isAdaptiveMode,
        onQualitySelected: (quality) async {
          Navigator.pop(context);
          await _switchQuality(quality);
        },
        onAdaptiveModeSelected: () async {
          Navigator.pop(context);
          await _enableAdaptiveMode();
        },
      ),
    );
  }

  Future<void> _switchQuality(String quality) async {
    try {
      print('🎬 Switching to quality: $quality');
      
      // Save current playback position
      final currentPosition = _videoPlayerController.value.position;
      final wasPlaying = _videoPlayerController.value.isPlaying;
      
      // Show loading indicator
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Switching to $quality...'),
            duration: const Duration(seconds: 1),
          ),
        );
      }
      
      // Select quality in HLS service
      _hlsService.selectQuality(quality);
      
      // Get new quality URL
      final newUrl = _hlsService.getQualityUrl(quality);
      if (newUrl == null) {
        throw Exception('Quality URL not found');
      }
      
      print('🎬 New URL: $newUrl');
      
      // Dispose old controller
      await _videoPlayerController.pause();
      _chewieController?.dispose();
      _videoPlayerController.dispose();
      
      // Create new controller with new URL
      _videoPlayerController = VideoPlayerController.networkUrl(Uri.parse(newUrl));
      await _videoPlayerController.initialize();
      
      // Seek to saved position
      await _videoPlayerController.seekTo(currentPosition);
      
      // Resume playback if was playing
      if (wasPlaying) {
        await _videoPlayerController.play();
      }
      
      // Recreate Chewie controller
      _chewieController = ChewieController(
        videoPlayerController: _videoPlayerController,
        autoPlay: wasPlaying,
        looping: false,
        allowFullScreen: true,
        allowMuting: true,
        showControls: _isHost,
        aspectRatio: _videoPlayerController.value.aspectRatio,
        overlay: _buildSubtitleOverlay(),
      );

      _videoPlayerController.addListener(_checkForAutoPlayNextEpisode);
      _videoPlayerController.addListener(_onSubtitleTick);
      _onSubtitleTick();
      
      // Re-add listeners for host
      if (_isHost) {
        _videoPlayerController.addListener(_onVideoStateChange);
      }
      
      // Update UI
      setState(() {
        _currentQuality = quality;
      });
      
      print('✅ Quality switched successfully to $quality');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Quality changed to $quality'),
            duration: const Duration(seconds: 2),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      print('❌ Failed to switch quality: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to switch quality: $e'),
            duration: const Duration(seconds: 3),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _enableAdaptiveMode() async {
    try {
      print('🎬 Enabling adaptive mode');
      
      _hlsService.enableAdaptiveMode();
      
      // Get recommended quality
      final recommendedQuality = _hlsService.getRecommendedQuality();
      if (recommendedQuality != null && recommendedQuality != _currentQuality) {
        await _switchQuality(recommendedQuality);
      }
      
      setState(() {
        _currentQuality = 'Auto';
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Adaptive quality mode enabled'),
            duration: Duration(seconds: 2),
            backgroundColor: AppTheme.primaryColor,
          ),
        );
      }
    } catch (e) {
      print('❌ Failed to enable adaptive mode: $e');
    }
  }

  // Format duration as MM:SS or HH:MM:SS
  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    
    if (hours > 0) {
      return '$hours:${twoDigits(minutes)}:${twoDigits(seconds)}';
    }
    return '${twoDigits(minutes)}:${twoDigits(seconds)}';
  }

  void _onSubtitleTick() {
    if (!_subtitlesEnabled || _parsedSrt == null) {
      if (_currentSubtitleText.isNotEmpty) {
        _currentSubtitleText = '';
        _subtitleNotifier.value = '';
      }
      return;
    }
    final pos = _videoPlayerController.value.position;
    final entry = _parsedSrt!.getEntryAtTime(pos);
    final text = entry?.text ?? '';
    if (text != _currentSubtitleText) {
      _currentSubtitleText = text;
      _subtitleNotifier.value = text;
    }
  }

  SrtSubtitle _parseSrtContent(String raw) {
    final trimmed = raw.trim();
    if (trimmed.toUpperCase().startsWith('WEBVTT')) {
      final lines = trimmed.split(RegExp(r'\r?\n')).where((l) => l.trim().isNotEmpty).toList();
      int idx = 1;
      final entries = <SrtEntry>[];
      for (int i = 0; i < lines.length; i++) {
        final line = lines[i].trim();
        final tsMatch = RegExp(r'^(\d{1,2}:\d{2}(?::\d{2})?[\.,]\d{1,3})\s*-->\s*(\d{1,2}:\d{2}(?::\d{2})?[\.,]\d{1,3})').firstMatch(line);
        if (tsMatch != null) {
          final start = tsMatch.group(1)!;
          final end = tsMatch.group(2)!;
          final textLines = <String>[];
          int j = i + 1;
          while (j < lines.length && !RegExp(r'^(\d{1,2}:\d{2}(?::\d{2})?[\.,]\d{1,3})\s*-->').hasMatch(lines[j].trim())) {
            if (lines[j].trim().isEmpty) break;
            textLines.add(lines[j]);
            j++;
          }
          entries.add(SrtEntry(
            index: idx++,
            startTime: _parseTs(start.replaceAll('.', ',')),
            endTime: _parseTs(end.replaceAll('.', ',')),
            text: textLines.join('\n').trim(),
          ));
          i = j - 1;
        }
      }
      return SrtSubtitle(entries);
    }
    final srtParsed = SrtSubtitle.parse(trimmed);
    if (srtParsed.entries.isNotEmpty) return srtParsed;
    final blocks = trimmed.split(RegExp(r'\n\s*\n'));
    final entries = <SrtEntry>[];
    int idx = 1;
    for (final block in blocks) {
      final lines = block.trim().split(RegExp(r'\r?\n')).where((l) => l.trim().isNotEmpty).toList();
      if (lines.length < 2) continue;
      final tsLine = lines[0].contains('-->') ? lines[0] : (lines.length > 1 && lines[1].contains('-->') ? lines[1] : '');
      if (tsLine.isEmpty) continue;
      final m = RegExp(r'^(\d{1,2}:\d{2}(?::\d{2})?[\.,]\d{1,3})\s*-->\s*(\d{1,2}:\d{2}(?::\d{2})?[\.,]\d{1,3})').firstMatch(tsLine.trim());
      if (m == null) continue;
      final textStartIndex = tsLine == lines[0] ? 1 : 2;
      final text = lines.sublist(textStartIndex).join('\n').trim();
      if (text.isEmpty) continue;
      entries.add(SrtEntry(
        index: idx++,
        startTime: _parseTs(m.group(1)!.replaceAll('.', ',')),
        endTime: _parseTs(m.group(2)!.replaceAll('.', ',')),
        text: text,
      ));
    }
    return SrtSubtitle(entries);
  }

  Duration _parseTs(String ts) {
    final n = ts.replaceAll(',', '.');
    final parts = n.split(':');
    if (parts.length < 2) return Duration.zero;
    final hasH = parts.length == 3;
    final h = hasH ? (int.tryParse(parts[0]) ?? 0) : 0;
    final min = int.tryParse(hasH ? parts[1] : parts[0]) ?? 0;
    final sp = (hasH ? parts[2] : parts[1]).split('.');
    final s = int.tryParse(sp[0]) ?? 0;
    final ms = sp.length > 1 ? int.tryParse(sp[1].padRight(3, '0').substring(0, 3)) ?? 0 : 0;
    return Duration(hours: h, minutes: min, seconds: s, milliseconds: ms);
  }

  Widget _buildSubtitleOverlay() {
    return IgnorePointer(
      child: ValueListenableBuilder<String>(
        valueListenable: _subtitleNotifier,
        builder: (context, text, _) {
          if (text.isEmpty) return const SizedBox.shrink();
          return Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 50),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.0,
                    fontWeight: FontWeight.w500,
                    shadows: [
                      Shadow(offset: Offset(1, 1), blurRadius: 3, color: Colors.black),
                      Shadow(offset: Offset(-1, -1), blurRadius: 3, color: Colors.black),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildVideoPlayerWithSubtitles() {
    return Chewie(controller: _chewieController!);
  }

  Future<void> _leaveRoom() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_isHost ? 'Close Room' : 'Leave Room'),
        content: Text(_isHost 
            ? 'You are the host. Leaving will close the room for everyone.' 
            : 'Are you sure you want to leave?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: _isHost ? AppTheme.errorColor : null,
            ),
            child: Text(_isHost ? 'Close Room' : 'Leave'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (_isHost) {
        // Host closes the room for everyone
        try {
          await _hubService.closeRoom(widget.room.id);
          await _apiService.leaveRoom(widget.room.id);
        } catch (e) {
          print('Error closing room: $e');
        }
      } else {
        // Member just leaves
        await _hubService.leaveRoom(widget.room.id);
        await _apiService.leaveRoom(widget.room.id);
      }
      
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.surfaceColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: _leaveRoom,
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                widget.room.name,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            _buildNetworkStatusIndicator(),
          ],
        ),
        centerTitle: false,
        actions: [
          // Members button with gradient
          Container(
            margin: const EdgeInsets.symmetric(
              horizontal: AppTheme.spacingXS,
              vertical: AppTheme.spacingS,
            ),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(AppTheme.radiusS),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => MemberListDrawer(
                      roomId: widget.room.id,
                      isHost: _isHost,
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(AppTheme.radiusS),
                child: const Padding(
                  padding: EdgeInsets.all(AppTheme.spacingS),
                  child: Icon(Icons.people, color: AppTheme.textPrimary, size: 20),
                ),
              ),
            ),
          ),
          // Subtitles button
          if (_availableSubtitles.isNotEmpty)
            IconButton(
              icon: Icon(
                _subtitlesEnabled
                    ? Icons.closed_caption
                    : Icons.closed_caption_disabled,
                color: _subtitlesEnabled
                    ? AppTheme.primaryColor
                    : AppTheme.textSecondary,
              ),
              onPressed: _showSubtitleSelector,
              tooltip: 'Subtitles',
            ),
          // Audio tracks button
          if (_availableAudioTracks.isNotEmpty)
            IconButton(
              icon: Icon(
                Icons.audiotrack,
                color: _selectedAudioTrack != null
                    ? AppTheme.primaryColor
                    : AppTheme.textSecondary,
              ),
              onPressed: _showAudioTrackSelector,
              tooltip: 'Audio Tracks',
            ),
          // Quality selector button - available for both host and members
          if (_isHLSEnabled && _availableQualities.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingXS,
                vertical: AppTheme.spacingS,
              ),
              child: QualitySelectorButton(
                currentQuality: _currentQuality,
                isAdaptiveMode: _hlsService.isAdaptiveMode,
                onPressed: _showQualitySelector,
              ),
            ),
          const SizedBox(width: AppTheme.spacingXS),
        ],
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppTheme.spacingL),
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const CircularProgressIndicator(
                      color: AppTheme.textPrimary,
                      strokeWidth: 3,
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingL),
                  Text(
                    'Loading room...',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                  ),
                ],
              ),
            )
          : SafeArea(
              child: Column(
                children: [
                  // Video Player with Subtitles
                  AspectRatio(
                    aspectRatio: _videoPlayerController.value.aspectRatio > 0
                        ? _videoPlayerController.value.aspectRatio
                        : 16 / 9, // Fallback aspect ratio
                    child: _chewieController != null
                        ? Stack(
                            children: [
                              _buildVideoPlayerWithSubtitles(),

                              // P2P Connection Status Indicator (top-left) - Show for both host and members
                              if (_isP2PEnabled || true) // Always show for debugging
                                Positioned(
                                  top: AppTheme.spacingM,
                                  left: AppTheme.spacingM,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppTheme.spacingM,
                                      vertical: AppTheme.spacingS,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: _p2pIsConnected
                                            ? [
                                                AppTheme.primaryColor.withValues(alpha: 0.9),
                                                AppTheme.primaryColor.withValues(alpha: 0.7),
                                              ]
                                            : _p2pIsReconnecting
                                                ? [
                                                    AppTheme.warningColor.withOpacity(0.9),
                                                    AppTheme.warningColor.withOpacity(0.7),
                                                  ]
                                                : [
                                                    AppTheme.errorColor.withValues(alpha: 0.8),
                                                    AppTheme.errorColor.withValues(alpha: 0.6),
                                                  ],
                                      ),
                                      borderRadius: BorderRadius.circular(AppTheme.radiusM),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.3),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _p2pIsConnected
                                              ? Icons.cast_connected
                                              : (_p2pIsReconnecting
                                                  ? Icons.sync
                                                  : Icons.cast),
                                          color: AppTheme.textPrimary,
                                          size: 16,
                                        ),
                                        const SizedBox(width: AppTheme.spacingS),
                                        Flexible(
                                          child: Text(
                                            _isHost
                                                ? 'Sharing ${_isChunkManagerInitialized ? _chunkManager.getAvailableChunks().length : 0} chunks'
                                                : (_p2pIsReconnecting
                                                    ? 'Reconnecting...'
                                                    : (_p2pIsConnected
                                                        ? 'P2P: ${_p2pStats?['p2pRatio']?.toStringAsFixed(0) ?? "0"}%'
                                                        : 'HTTP Stream')),
                                            style: const TextStyle(
                                              color: AppTheme.textPrimary,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (!_isHost &&
                                            _p2pStats != null &&
                                            _p2pStats!['p2pRatio'] > 0)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              left: AppTheme.spacingS,
                                            ),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: AppTheme.spacingXS,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withValues(alpha: 0.2),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                '↓${_p2pStats!['serverLoadReduction']}',
                                                style: const TextStyle(
                                                  color: AppTheme.textPrimary,
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              
                              // Duration info overlay (shows when file metadata is corrupted)
                              if (_videoPlayerController.value.duration.inSeconds == 0 && widget.room.videoDuration > 0)
                                Positioned(
                                  top: 16,
                                  right: 16,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: AppTheme.lightTextPrimary,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: AppTheme.warningColor, width: 1),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.info_outline, color: AppTheme.warningColor, size: 16),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Duration: ${_formatDuration(Duration(seconds: widget.room.videoDuration))}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              
                              // Subtitle generation progress overlay
                              if (_isGeneratingSubtitles)
                                Positioned(
                                  bottom: 80,
                                  left: 16,
                                  right: 16,
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: AppTheme.lightTextPrimary,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.mic,
                                              color: AppTheme.successColor,
                                              size: 20,
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Text(
                                                _subtitleGenerationMessage,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        LinearProgressIndicator(
                                          value: _subtitleGenerationProgress,
                                          backgroundColor: AppTheme.lightTextPrimary,
                                          valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.successColor),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          '${(_subtitleGenerationProgress * 100).toInt()}%',
                                          style: const TextStyle(
                                            color: AppTheme.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              
                              // Skip Intro Button
                              if (_showSkipIntro)
                                Positioned(
                                  bottom: 120,
                                  right: 16,
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: _skipIntro,
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.95),
                                          borderRadius: BorderRadius.circular(8),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.3),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.fast_forward, color: AppTheme.lightTextPrimary, size: 20),
                                            const SizedBox(width: 8),
                                            const Text(
                                              'Skip Intro',
                                              style: TextStyle(
                                                color: AppTheme.lightTextPrimary,
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              
                              // Auto-Play Next Episode Countdown
                              if (_showNextEpisodeCountdown && _nextEpisodeData != null)
                                Positioned(
                                  bottom: 80,
                                  left: 16,
                                  right: 16,
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.9),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: AppTheme.primaryColor, width: 2),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(Icons.play_circle_filled, color: AppTheme.primaryColor, size: 24),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  const Text(
                                                    'Up Next',
                                                    style: TextStyle(
                                                      color: AppTheme.textSecondary,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    _nextEpisodeData!['title'] ?? 'Next Episode',
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 16,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                  if (_nextEpisodeData!['episodeNumber'] != null)
                                                    Text(
                                                      'Episode ${_nextEpisodeData!['episodeNumber']}',
                                                      style: const TextStyle(
                                                        color: AppTheme.textSecondary,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Playing in $_autoPlayCountdown seconds...',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                            TextButton(
                                              onPressed: _cancelAutoPlay,
                                              child: const Text(
                                                'Cancel',
                                                style: TextStyle(color: AppTheme.errorColor),
                                              ),
                                            ),
                                          ],
                                        ),
                                        LinearProgressIndicator(
                                          value: 1 - (_autoPlayCountdown / 5),
                                          backgroundColor: AppTheme.lightTextPrimary,
                                          valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              
                              // Fullscreen button for members (bottom-right)
                              if (!_isHost)
                                Positioned(
                                  bottom: AppTheme.spacingM,
                                  right: AppTheme.spacingM,
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: () {
                                        // Toggle fullscreen
                                        _chewieController?.enterFullScreen();
                                      },
                                      borderRadius: BorderRadius.circular(AppTheme.radiusM),
                                      child: Container(
                                        padding: const EdgeInsets.all(AppTheme.spacingM),
                                        decoration: BoxDecoration(
                                          gradient: AppTheme.primaryGradient,
                                          borderRadius: BorderRadius.circular(AppTheme.radiusM),
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppTheme.primaryColor.withValues(alpha: 0.4),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.fullscreen,
                                          color: AppTheme.textPrimary,
                                          size: 28,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          )
                        : Container(
                            color: Colors.black,
                            child: const Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircularProgressIndicator(color: Colors.white),
                                  SizedBox(height: 16),
                                  Text(
                                    'Loading video...',
                                    style: TextStyle(color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                  
                  // Room Info with gradient design
                  Container(
                    margin: const EdgeInsets.all(AppTheme.spacingM),
                    padding: const EdgeInsets.all(AppTheme.spacingM),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.surfaceColor,
                          AppTheme.cardColor,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(AppTheme.radiusL),
                      border: Border.all(
                        color: AppTheme.borderColor.withOpacity(0.3),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        // Video icon with gradient
                        Container(
                          padding: const EdgeInsets.all(AppTheme.spacingM),
                          decoration: BoxDecoration(
                            gradient: AppTheme.primaryGradient,
                            borderRadius: BorderRadius.circular(AppTheme.radiusM),
                          ),
                          child: const Icon(
                            Icons.play_circle_filled,
                            color: AppTheme.textPrimary,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingM),
                        // Video info with proper overflow handling
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.room.videoTitle,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      color: AppTheme.textPrimary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: AppTheme.spacingXS),
                              Row(
                                children: [
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppTheme.spacingS,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryColor
                                            .withValues(alpha: 0.2),
                                        borderRadius:
                                            BorderRadius.circular(AppTheme.radiusS),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.person,
                                            size: 12,
                                            color: AppTheme.primaryColor,
                                          ),
                                          const SizedBox(width: AppTheme.spacingXS),
                                          Flexible(
                                            child: Text(
                                              widget.room.hostUserName,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: AppTheme.primaryColor,
                                                fontWeight: FontWeight.w600,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppTheme.spacingS),
                                  if (_isHost)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppTheme.spacingS,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: AppTheme.primaryGradient,
                                        borderRadius:
                                            BorderRadius.circular(AppTheme.radiusS),
                                      ),
                                      child: const Text(
                                        'HOST',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: AppTheme.textPrimary,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingS),
                        // Invite code with gradient
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: _showInviteQrCode,
                            borderRadius: BorderRadius.circular(AppTheme.radiusM),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTheme.spacingM,
                                vertical: AppTheme.spacingS,
                              ),
                              decoration: BoxDecoration(
                                gradient: AppTheme.primaryGradient,
                                borderRadius: BorderRadius.circular(AppTheme.radiusM),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.primaryColor.withOpacity(0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.qr_code,
                                    size: 14,
                                    color: AppTheme.textPrimary,
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'CODE',
                                    style: TextStyle(
                                      fontSize: 9,
                                      color: AppTheme.textPrimary,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.room.inviteCode,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textPrimary,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(AppTheme.radiusS),
                                    ),
                                    child: const Text(
                                      'Show QR',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppTheme.textPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Chat Panel
                Expanded(
                  child: EnhancedChatPanel(
                    roomId: widget.room.id,
                    currentUserId: _currentUserId!,
                    currentUserName: _currentUserName ?? 'Anonymous',
                  ),
                ),
              ],
            ),
          ),
    );
  }

  Timer? _webrtcStatusTimer;

  String get _inviteQrPayload =>
      'swiftshare://join-room?code=${widget.room.inviteCode}';

  void _showInviteQrCode() {
    final inviteCode = widget.room.inviteCode.trim();
    if (inviteCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invite code is not available for this room.'),
        ),
      );
      return;
    }

    if (!mounted) return;

    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('Room QR Code'),
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  QrImageView(
                    data: _inviteQrPayload,
                    version: QrVersions.auto,
                    size: 260,
                    gapless: true,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Invite code: $inviteCode',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
  
  void _startWebRTCStatusMonitoring() {
    if (!_isHost) {
      _webrtcStatusTimer = Timer.periodic(Duration(seconds: 10), (timer) {
        print('\n📊 === WEBRTC STATUS CHECK ===');
        print('📊 Data channel exists: ${_webrtcService.hasDataChannel}');
        print('📊 Connection state: ${_webrtcService.connectionStateString}');
        print('📊 P2P enabled: $_isP2PEnabled');
        print('📊 =========================\n');
      });
    }
  }
  
  @override
  void dispose() {
    _webrtcStatusTimer?.cancel();
    // Connection monitoring removed
    _videoStateSubscription?.cancel();
    _userJoinedSubscription?.cancel();
    _userLeftSubscription?.cancel();
    _memberCountSubscription?.cancel();
    _removedFromRoomSubscription?.cancel();
    _hostDisconnectedSubscription?.cancel();
    _roomClosedSubscription?.cancel();
    _webrtcOfferSubscription?.cancel();
    _webrtcAnswerSubscription?.cancel();
    _iceCandidateSubscription?.cancel();
    _syncTimer?.cancel();
    _autoPlayTimer?.cancel(); // Cancel auto-play timer
    _videoPlayerController.removeListener(_onVideoStateChange);
    _videoPlayerController.removeListener(_checkForAutoPlayNextEpisode); // Remove auto-play listener
    _videoPlayerController.removeListener(_onSubtitleTick);
    _videoPlayerController.dispose();
    _chewieController?.dispose();
    _subtitleNotifier.dispose();
    _hubService.leaveRoom(widget.room.id);
    _hlsService.dispose(); // Dispose HLS service
    
    // Clean up WebRTC
    _webrtcService.dispose();
    _remoteRenderer?.dispose();
    
    // Clean up P2P Chunk Manager (Module 6.3)
    _chunkManager.dispose();
    
    // Clean up Network Mobility
    _networkMobility.dispose();
    
    super.dispose();
  }
}
