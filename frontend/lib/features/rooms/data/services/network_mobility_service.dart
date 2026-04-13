import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Network Mobility Management Service
/// Handles network changes, disconnection/reconnection, and seamless handoff
class NetworkMobilityService {
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  
  // Current network state
  ConnectivityResult _currentConnection = ConnectivityResult.none;
  bool _isConnected = false;
  
  // Callbacks
  Function()? onConnected;
  Function()? onDisconnected;
  Function(ConnectivityResult oldType, ConnectivityResult newType)? onNetworkChanged;
  Function(String message)? onNetworkInfo;
  
  // Last saved state before disconnect
  double? _lastPosition;
  bool? _wasPlaying;
  String? _lastRoomId;

  /// Initialize network monitoring
  Future<void> initialize() async {
    try {
      print('🌐 NetworkMobility: Initializing network monitoring...');
      
      // Get initial connection status
      final connectivityResult = await _connectivity.checkConnectivity();
      _currentConnection = connectivityResult.first;
      _isConnected = _currentConnection != ConnectivityResult.none;
      
      print('🌐 NetworkMobility: Initial connection: ${_getConnectionName(_currentConnection)}');
      onNetworkInfo?.call('Connected via ${_getConnectionName(_currentConnection)}');
      
      // Listen for network changes
      _connectivitySubscription = _connectivity.onConnectivityChanged.listen(_onConnectivityChanged);
      
      print('✅ NetworkMobility: Initialized successfully');
    } catch (e) {
      print('❌ NetworkMobility: Initialization failed: $e');
    }
  }

  /// Handle connectivity changes
  void _onConnectivityChanged(List<ConnectivityResult> results) {
    if (results.isEmpty) return;
    
    final newConnection = results.first;
    final wasConnected = _isConnected;
    final oldConnection = _currentConnection;
    
    print('🔄 NetworkMobility: Connection changed from ${_getConnectionName(oldConnection)} to ${_getConnectionName(newConnection)}');
    
    _currentConnection = newConnection;
    _isConnected = newConnection != ConnectivityResult.none;
    
    // Handle connection state changes
    if (!wasConnected && _isConnected) {
      // Reconnected
      print('✅ NetworkMobility: Network reconnected');
      onNetworkInfo?.call('Network reconnected via ${_getConnectionName(newConnection)}');
      onConnected?.call();
    } else if (wasConnected && !_isConnected) {
      // Disconnected
      print('⚠️ NetworkMobility: Network disconnected');
      onNetworkInfo?.call('Network disconnected - attempting to reconnect...');
      onDisconnected?.call();
    } else if (wasConnected && _isConnected && oldConnection != newConnection) {
      // Network type changed (WiFi ↔ Mobile)
      print('🔀 NetworkMobility: Network switched from ${_getConnectionName(oldConnection)} to ${_getConnectionName(newConnection)}');
      onNetworkInfo?.call('Switched from ${_getConnectionName(oldConnection)} to ${_getConnectionName(newConnection)}');
      onNetworkChanged?.call(oldConnection, newConnection);
    }
  }

  /// Get user-friendly connection name
  String _getConnectionName(ConnectivityResult result) {
    switch (result) {
      case ConnectivityResult.wifi:
        return 'WiFi';
      case ConnectivityResult.mobile:
        return 'Mobile Data';
      case ConnectivityResult.ethernet:
        return 'Ethernet';
      case ConnectivityResult.bluetooth:
        return 'Bluetooth';
      case ConnectivityResult.vpn:
        return 'VPN';
      case ConnectivityResult.none:
        return 'No Connection';
      default:
        return 'Unknown';
    }
  }

  /// Save playback state before disconnect
  void savePlaybackState({
    required double position,
    required bool isPlaying,
    required String roomId,
  }) {
    _lastPosition = position;
    _wasPlaying = isPlaying;
    _lastRoomId = roomId;
    print('💾 NetworkMobility: Saved playback state - Position: ${position.toStringAsFixed(1)}s, Playing: $isPlaying, Room: $roomId');
  }

  /// Get last saved position
  double? getLastPosition() => _lastPosition;

  /// Get last playing state
  bool? wasPlaying() => _wasPlaying;

  /// Get last room ID
  String? getLastRoomId() => _lastRoomId;

  /// Clear saved state
  void clearSavedState() {
    _lastPosition = null;
    _wasPlaying = null;
    _lastRoomId = null;
    print('🧹 NetworkMobility: Cleared saved state');
  }

  /// Check if network is available
  bool get isConnected => _isConnected;

  /// Get current connection type
  ConnectivityResult get currentConnection => _currentConnection;

  /// Check if on WiFi
  bool get isOnWiFi => _currentConnection == ConnectivityResult.wifi;

  /// Check if on Mobile Data
  bool get isOnMobileData => _currentConnection == ConnectivityResult.mobile;

  /// Get connection quality indicator
  String getConnectionQuality() {
    if (!_isConnected) return 'No Connection';
    
    switch (_currentConnection) {
      case ConnectivityResult.wifi:
      case ConnectivityResult.ethernet:
        return 'Excellent';
      case ConnectivityResult.mobile:
        return 'Good';
      case ConnectivityResult.vpn:
        return 'Fair';
      default:
        return 'Poor';
    }
  }

  /// Get recommended quality based on connection
  String getRecommendedQuality() {
    if (!_isConnected) return 'Auto';
    
    switch (_currentConnection) {
      case ConnectivityResult.wifi:
      case ConnectivityResult.ethernet:
        return '1080p'; // High quality for WiFi
      case ConnectivityResult.mobile:
        return '720p'; // Medium quality for mobile
      default:
        return '480p'; // Low quality for poor connections
    }
  }

  /// Dispose service
  void dispose() {
    print('🧹 NetworkMobility: Disposing network monitoring...');
    _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
    clearSavedState();
    print('✅ NetworkMobility: Disposed');
  }
}
