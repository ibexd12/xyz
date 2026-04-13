import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Network Change Service
/// Detects network connectivity changes (WiFi ↔ Mobile ↔ None)
/// Triggers callbacks for reconnection handling
class NetworkChangeService {
  static final NetworkChangeService _instance = NetworkChangeService._internal();
  factory NetworkChangeService() => _instance;
  NetworkChangeService._internal();

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  
  List<ConnectivityResult> _currentConnectivity = [];
  bool _wasConnected = false;
  
  // Callbacks
  Function()? onNetworkReconnected;
  Function()? onNetworkDisconnected;
  Function(List<ConnectivityResult> previousResult, List<ConnectivityResult> currentResult)? onNetworkChanged;
  
  /// Initialize network monitoring
  Future<void> initialize() async {
    try {
      // Get initial connectivity status
      _currentConnectivity = await _connectivity.checkConnectivity();
      _wasConnected = _isConnected(_currentConnectivity);
      
      print('🌐 Network Change Service: Initial connectivity - $_currentConnectivity');
      print('🌐 Network Change Service: Was connected: $_wasConnected');
      
      // Listen to connectivity changes
      _subscription = _connectivity.onConnectivityChanged.listen(_onConnectivityChanged);
      
      print('✅ Network Change Service: Initialized successfully');
    } catch (e, stackTrace) {
      print('❌ Network Change Service: Initialization failed - $e');
      print('❌ Stack trace: $stackTrace');
      rethrow;
    }
  }
  
  /// Handle connectivity change
  void _onConnectivityChanged(List<ConnectivityResult> result) {
    print('🌐 Network Change Service: Connectivity changed!');
    print('🌐 Previous: $_currentConnectivity');
    print('🌐 Current: $result');
    
    final previousConnectivity = _currentConnectivity;
    final wasConnected = _wasConnected;
    final nowConnected = _isConnected(result);
    
    _currentConnectivity = result;
    _wasConnected = nowConnected;
    
    // Notify general network change
    onNetworkChanged?.call(previousConnectivity, result);
    
    // Detect reconnection (was disconnected, now connected)
    if (!wasConnected && nowConnected) {
      print('✅ Network Change Service: RECONNECTED!');
      print('   Previous: $previousConnectivity → Current: $result');
      onNetworkReconnected?.call();
    }
    
    // Detect disconnection (was connected, now disconnected)
    else if (wasConnected && !nowConnected) {
      print('⚠️ Network Change Service: DISCONNECTED!');
      print('   Previous: $previousConnectivity → Current: $result');
      onNetworkDisconnected?.call();
    }
    
    // Detect network type change (both connected but different type)
    else if (wasConnected && nowConnected && _networkTypeChanged(previousConnectivity, result)) {
      print('🔄 Network Change Service: Network TYPE CHANGED!');
      print('   Previous: $previousConnectivity → Current: $result');
      print('   Triggering reconnection for P2P...');
      onNetworkReconnected?.call();
    }
  }
  
  /// Check if connectivity result means "connected"
  bool _isConnected(List<ConnectivityResult> result) {
    return result.any((r) => 
      r == ConnectivityResult.wifi || 
      r == ConnectivityResult.mobile ||
      r == ConnectivityResult.ethernet
    );
  }
  
  /// Check if network type changed (WiFi ↔ Mobile, etc.)
  bool _networkTypeChanged(List<ConnectivityResult> previous, List<ConnectivityResult> current) {
    // Convert to sets for easy comparison
    final prevSet = previous.toSet();
    final currSet = current.toSet();
    
    // Remove 'none' from comparison
    prevSet.remove(ConnectivityResult.none);
    currSet.remove(ConnectivityResult.none);
    
    // If sets are different, network type changed
    return prevSet != currSet;
  }
  
  /// Get current connectivity status
  List<ConnectivityResult> get currentConnectivity => _currentConnectivity;
  
  /// Check if currently connected
  bool get isConnected => _isConnected(_currentConnectivity);
  
  /// Get connectivity type as string
  String get connectivityType {
    if (!isConnected) return 'Disconnected';
    
    if (_currentConnectivity.contains(ConnectivityResult.wifi)) {
      return 'WiFi';
    } else if (_currentConnectivity.contains(ConnectivityResult.mobile)) {
      return 'Mobile';
    } else if (_currentConnectivity.contains(ConnectivityResult.ethernet)) {
      return 'Ethernet';
    }
    
    return 'Unknown';
  }
  
  /// Dispose resources
  void dispose() {
    _subscription?.cancel();
    _subscription = null;
    onNetworkReconnected = null;
    onNetworkDisconnected = null;
    onNetworkChanged = null;
    print('🧹 Network Change Service: Disposed');
  }
}
