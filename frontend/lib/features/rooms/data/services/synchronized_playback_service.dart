import 'dart:async';
import 'package:video_player/video_player.dart';
import '../../../rooms/presentation/services/room_hub_service.dart';

/// Synchronized Playback Service for Room-Based P2P
/// Enforces buffer-based synchronization where members can only watch
/// what the host has buffered (Module 6.3: Synchronized P2P Streaming)
class SynchronizedPlaybackService {
  final String roomId;
  final bool isHost;
  final RoomHubService hubService;
  final VideoPlayerController videoController;
  
  // Host's playback state
  double _hostCurrentTime = 0.0;
  double _hostBufferEnd = 0.0;
  bool _hostIsPlaying = false;
  double _hostPlaybackRate = 1.0;
  DateTime _lastHostUpdate = DateTime.now();
  
  // Broadcast timer for host
  Timer? _broadcastTimer;
  
  // Callbacks
  Function(String message)? onError;
  Function(double currentTime, double bufferEnd)? onHostStateUpdate;
  Function(bool canSeek, String? reason)? onSeekValidation;
  
  SynchronizedPlaybackService({
    required this.roomId,
    required this.isHost,
    required this.hubService,
    required this.videoController,
  });
  
  /// Initialize synchronized playback
  Future<void> initialize() async {
    print('🎬 Synchronized Playback: Initializing (isHost: $isHost)');
    
    if (isHost) {
      _initializeAsHost();
    } else {
      _initializeAsMember();
    }
  }
  
  /// Initialize as host - broadcast playback state periodically
  void _initializeAsHost() {
    print('👑 Synchronized Playback: Initializing as HOST');
    
    // Broadcast playback state every second
    _broadcastTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _broadcastPlaybackState();
    });
    
    print('✅ Host broadcasting started (every 1 second)');
  }
  
  /// Initialize as member - listen for host's playback state
  void _initializeAsMember() {
    print('👤 Synchronized Playback: Initializing as MEMBER');
    
    // Listen for host's playback state
    hubService.onHostPlaybackState = (data) {
      _handleHostPlaybackState(data);
    };
    
    // Listen for seek approval/denial
    hubService.onSeekApproved = (data) {
      final targetTime = data['targetTime'] as double;
      print('✅ Seek approved by host: ${targetTime}s');
      videoController.seekTo(Duration(milliseconds: (targetTime * 1000).toInt()));
    };
    
    hubService.onSeekDenied = (data) {
      final targetTime = data['targetTime'] as double;
      final reason = data['reason'] as String?;
      print('❌ Seek denied by host: ${targetTime}s - $reason');
      onError?.call(reason ?? 'Seek not allowed');
      onSeekValidation?.call(false, reason);
    };
    
    print('✅ Member listening for host state updates');
  }
  
  /// Host: Broadcast current playback state with buffer info
  void _broadcastPlaybackState() {
    if (!isHost || !videoController.value.isInitialized) return;
    
    final currentTime = videoController.value.position.inMilliseconds / 1000.0;
    final duration = videoController.value.duration.inMilliseconds / 1000.0;
    final buffered = videoController.value.buffered;
    
    // Calculate buffer end (furthest buffered position)
    double bufferEnd = currentTime;
    for (final range in buffered) {
      final rangeEnd = range.end.inMilliseconds / 1000.0;
      if (rangeEnd > bufferEnd) {
        bufferEnd = rangeEnd;
      }
    }
    
    // Ensure buffer end doesn't exceed video duration
    if (bufferEnd > duration) {
      bufferEnd = duration;
    }
    
    final isPlaying = videoController.value.isPlaying;
    final playbackRate = videoController.value.playbackSpeed;
    
    // Only broadcast if state changed significantly
    final timeDiff = (currentTime - _hostCurrentTime).abs();
    final bufferDiff = (bufferEnd - _hostBufferEnd).abs();
    final playingChanged = isPlaying != _hostIsPlaying;
    final rateChanged = playbackRate != _hostPlaybackRate;
    
    if (timeDiff > 0.5 || bufferDiff > 1.0 || playingChanged || rateChanged) {
      print('📡 Host broadcasting: time=${currentTime.toStringAsFixed(1)}s, buffer=${bufferEnd.toStringAsFixed(1)}s, playing=$isPlaying');
      
      hubService.broadcastPlaybackState(
        roomId: roomId,
        currentTime: currentTime,
        bufferEnd: bufferEnd,
        isPlaying: isPlaying,
        playbackRate: playbackRate,
      );
      
      _hostCurrentTime = currentTime;
      _hostBufferEnd = bufferEnd;
      _hostIsPlaying = isPlaying;
      _hostPlaybackRate = playbackRate;
    }
  }
  
  /// Member: Handle host's playback state update
  void _handleHostPlaybackState(Map<String, dynamic> data) {
    final currentTime = (data['currentTime'] ?? data['CurrentTime']) as double;
    final bufferEnd = (data['bufferEnd'] ?? data['BufferEnd']) as double;
    final isPlaying = (data['isPlaying'] ?? data['IsPlaying']) as bool;
    final playbackRate = (data['playbackRate'] ?? data['PlaybackRate'] ?? 1.0) as double;
    
    print('📥 Member received host state: time=${currentTime.toStringAsFixed(1)}s, buffer=${bufferEnd.toStringAsFixed(1)}s, playing=$isPlaying');
    
    _hostCurrentTime = currentTime;
    _hostBufferEnd = bufferEnd;
    _hostIsPlaying = isPlaying;
    _hostPlaybackRate = playbackRate;
    _lastHostUpdate = DateTime.now();
    
    // Notify UI
    onHostStateUpdate?.call(currentTime, bufferEnd);
    
    // Enforce buffer limits
    _enforceBufferLimits();
  }
  
  /// Member: Enforce buffer limits - pause if ahead of host's buffer
  void _enforceBufferLimits() {
    if (isHost || !videoController.value.isInitialized) return;
    
    final memberTime = videoController.value.position.inMilliseconds / 1000.0;
    
    // If member is ahead of host's buffer, pause and wait
    if (memberTime > _hostBufferEnd) {
      print('⏸️ Member ahead of host buffer (${memberTime.toStringAsFixed(1)}s > ${_hostBufferEnd.toStringAsFixed(1)}s) - pausing');
      videoController.pause();
      onError?.call('Waiting for host to buffer...');
    }
    // If member is behind and host is playing, sync up
    else if (_hostIsPlaying && !videoController.value.isPlaying) {
      final timeDiff = (_hostCurrentTime - memberTime).abs();
      if (timeDiff < 5.0) { // Only auto-play if within 5 seconds
        print('▶️ Host is playing, syncing member playback');
        videoController.play();
      }
    }
    // If host paused, member should pause too
    else if (!_hostIsPlaying && videoController.value.isPlaying) {
      print('⏸️ Host paused, pausing member');
      videoController.pause();
    }
  }
  
  /// Member: Request seek (must be approved by host)
  Future<bool> requestSeek(double targetTime) async {
    if (isHost) {
      // Host can seek freely
      await videoController.seekTo(Duration(milliseconds: (targetTime * 1000).toInt()));
      return true;
    }
    
    // Member must request permission
    print('📤 Member requesting seek to ${targetTime.toStringAsFixed(1)}s');
    
    // Validate locally first
    if (targetTime < _hostCurrentTime || targetTime > _hostBufferEnd) {
      final reason = targetTime < _hostCurrentTime
          ? 'Cannot seek backwards (host at ${_hostCurrentTime.toStringAsFixed(1)}s)'
          : 'Cannot seek ahead of buffer (buffer at ${_hostBufferEnd.toStringAsFixed(1)}s)';
      
      print('❌ Local validation failed: $reason');
      onError?.call(reason);
      onSeekValidation?.call(false, reason);
      return false;
    }
    
    // Send request to host
    await hubService.requestSeek(roomId, targetTime);
    
    // Wait for response (timeout after 3 seconds)
    final completer = Completer<bool>();
    Timer? timeout;
    
    void approvedHandler(Map<String, dynamic> data) {
      timeout?.cancel();
      completer.complete(true);
    }
    
    void deniedHandler(Map<String, dynamic> data) {
      timeout?.cancel();
      completer.complete(false);
    }
    
    // Temporarily override callbacks
    final originalApproved = hubService.onSeekApproved;
    final originalDenied = hubService.onSeekDenied;
    
    hubService.onSeekApproved = approvedHandler;
    hubService.onSeekDenied = deniedHandler;
    
    timeout = Timer(const Duration(seconds: 3), () {
      if (!completer.isCompleted) {
        print('⏱️ Seek request timeout');
        completer.complete(false);
      }
    });
    
    final approved = await completer.future;
    
    // Restore original callbacks
    hubService.onSeekApproved = originalApproved;
    hubService.onSeekDenied = originalDenied;
    
    return approved;
  }
  
  /// Host: Validate and respond to member seek request
  void handleMemberSeekRequest(Map<String, dynamic> data) {
    if (!isHost) return;
    
    final memberConnectionId = data['memberConnectionId'] as String;
    final memberUserName = data['memberUserName'] as String;
    final targetTime = data['targetTime'] as double;
    
    print('📥 Host received seek request from $memberUserName: ${targetTime.toStringAsFixed(1)}s');
    
    // Validate if within buffer range
    final currentTime = videoController.value.position.inMilliseconds / 1000.0;
    final buffered = videoController.value.buffered;
    
    double bufferEnd = currentTime;
    for (final range in buffered) {
      final rangeEnd = range.end.inMilliseconds / 1000.0;
      if (rangeEnd > bufferEnd) {
        bufferEnd = rangeEnd;
      }
    }
    
    final approved = targetTime >= currentTime && targetTime <= bufferEnd;
    final reason = !approved
        ? (targetTime < currentTime
            ? 'Cannot seek backwards'
            : 'Not buffered yet (buffer at ${bufferEnd.toStringAsFixed(1)}s)')
        : null;
    
    print(approved
        ? '✅ Host approving seek to ${targetTime.toStringAsFixed(1)}s'
        : '❌ Host denying seek: $reason');
    
    hubService.respondToSeekRequest(
      roomId: roomId,
      memberConnectionId: memberConnectionId,
      approved: approved,
      targetTime: targetTime,
      reason: reason,
    );
  }
  
  /// Check if member can seek to target time
  bool canSeekTo(double targetTime) {
    if (isHost) return true;
    
    // Member can only seek within host's buffer range
    return targetTime >= _hostCurrentTime && targetTime <= _hostBufferEnd;
  }
  
  /// Get host's current buffer range
  Map<String, double> getHostBufferRange() {
    return {
      'currentTime': _hostCurrentTime,
      'bufferEnd': _hostBufferEnd,
    };
  }
  
  /// Check if host state is stale (no update in 5 seconds)
  bool isHostStateStale() {
    if (isHost) return false;
    return DateTime.now().difference(_lastHostUpdate).inSeconds > 5;
  }
  
  /// Dispose resources
  void dispose() {
    print('🧹 Synchronized Playback: Disposing');
    _broadcastTimer?.cancel();
    _broadcastTimer = null;
  }
}
