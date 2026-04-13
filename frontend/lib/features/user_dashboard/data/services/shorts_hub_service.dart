import 'dart:async';
import 'package:signalr_netcore/signalr_client.dart';
import '../../../../core/auth/env.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ShortsHubService {
  static final ShortsHubService _instance = ShortsHubService._internal();
  factory ShortsHubService() => _instance;
  ShortsHubService._internal();

  final _secure = const FlutterSecureStorage();
  HubConnection? _hub;
  bool _connected = false;

  final _likeController = StreamController<Map<String, dynamic>>.broadcast();
  final _commentController = StreamController<Map<String, dynamic>>.broadcast();
  final _viewController = StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get likes => _likeController.stream;
  Stream<Map<String, dynamic>> get comments => _commentController.stream;
  Stream<Map<String, dynamic>> get views => _viewController.stream;

  bool get isConnected => _connected;

  Future<void> connect() async {
    if (_connected && _hub != null && _hub!.state == HubConnectionState.Connected) return;
    final token = await _secure.read(key: 'access_token');
    _hub = HubConnectionBuilder()
        .withUrl('${Env.baseUrl}/hubs/shorts', options: HttpConnectionOptions(accessTokenFactory: () async => token ?? ''))
        .build();
    _hub!.serverTimeoutInMilliseconds = 30000;
    _hub!.keepAliveIntervalInMilliseconds = 15000;

    _hub!.on('ShortLiked', (args) {
      if (args != null && args.isNotEmpty) {
        _likeController.add(args[0] as Map<String, dynamic>);
      }
    });
    _hub!.on('ShortCommentAdded', (args) {
      if (args != null && args.isNotEmpty) {
        _commentController.add(args[0] as Map<String, dynamic>);
      }
    });
    _hub!.on('ShortViewIncremented', (args) {
      if (args != null && args.isNotEmpty) {
        _viewController.add(args[0] as Map<String, dynamic>);
      }
    });

    await _hub!.start();
    _connected = true;
  }

  Future<void> disconnect() async {
    await _hub?.stop();
    _connected = false;
  }
}
