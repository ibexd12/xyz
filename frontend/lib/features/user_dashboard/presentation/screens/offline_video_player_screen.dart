import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:dio/dio.dart';
import '../../data/services/offline_media_service.dart';
import '../../../../core/auth/env.dart';
import '../../../../services/auth_service.dart';
import '../../data/datasources/user_content_api_service.dart';
import 'package:subtitle_wrapper_package/subtitle_wrapper_package.dart';

class OfflineVideoPlayerScreen extends StatefulWidget {
  final String videoId;
  final String title;
  final String localPath;

  const OfflineVideoPlayerScreen({super.key, required this.videoId, required this.title, required this.localPath});

  @override
  State<OfflineVideoPlayerScreen> createState() => _OfflineVideoPlayerScreenState();
}

class _OfflineVideoPlayerScreenState extends State<OfflineVideoPlayerScreen> {
  late VideoPlayerController _controller;
  ChewieController? _chewie;
  bool _isLoading = true;
  String? _error;
  SubtitleController? _subtitleController;
  
  // Watch progress tracking
  Timer? _watchProgressTimer;
  int _lastSavedPosition = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final f = File(widget.localPath);
      if (!await f.exists()) {
        setState(() {
          _error = 'File not found';
          _isLoading = false;
        });
        return;
      }
      _controller = VideoPlayerController.file(f);
      await _controller.initialize();
      final last = await OfflineMediaService().getLastPosition(widget.videoId);
      if (last > Duration.zero) {
        await _controller.seekTo(last);
      }
      _chewie = ChewieController(
        videoPlayerController: _controller,
        autoPlay: true,
        looping: false,
        aspectRatio: _controller.value.aspectRatio,
        showControls: true,
      );
      try {
        final meta = await OfflineMediaService().getById(widget.videoId);
        if (meta != null && meta.subtitlePath != null && meta.subtitlePath!.isNotEmpty) {
          final sfile = File(meta.subtitlePath!);
          if (await sfile.exists()) {
            final raw = await sfile.readAsString();
            final isVtt = (meta.subtitleFormat?.toLowerCase() == 'vtt') || raw.trim().toUpperCase().startsWith('WEBVTT');
            _subtitleController = SubtitleController(
              subtitleUrl: '',
              subtitlesContent: raw,
              subtitleType: isVtt ? SubtitleType.webvtt : SubtitleType.srt,
              showSubtitles: true,
            );
          }
        }
      } catch (_) {}
      setState(() => _isLoading = false);
      
      // Start periodic watch progress tracking
      _startWatchProgressTracking();
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  /// Start periodic watch progress tracking
  void _startWatchProgressTracking() {
    _watchProgressTimer?.cancel();
    
    _watchProgressTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
      if (!mounted || !_controller.value.isInitialized) return;
      
      try {
        final position = _controller.value.position.inSeconds;
        final duration = _controller.value.duration.inSeconds;
        final isPlaying = _controller.value.isPlaying;
        
        if (isPlaying && duration > 0 && (position - _lastSavedPosition).abs() >= 5) {
          print('💾 Saving offline watch progress: ${position}s / ${duration}s');
          
          // Save to local storage
          await OfflineMediaService().setLastPosition(widget.videoId, Duration(seconds: position));
          
          // Also sync to server if online
          try {
            final dio = Dio(BaseOptions(baseUrl: Env.baseUrl));
            final authService = AuthService();
            final apiService = UserContentApiService(dio, authService);
            
            await apiService.updateWatchProgress(
              videoId: widget.videoId,
              watchedDuration: position,
              totalDuration: duration,
            );
          } catch (e) {
            print('⚠️ Failed to sync watch progress to server: $e');
          }
          
          _lastSavedPosition = position;
        }
      } catch (e) {
        print('⚠️ Failed to save watch progress: $e');
      }
    });
  }

  @override
  void dispose() {
    // Save final position
    if (_controller.value.isInitialized) {
      OfflineMediaService().setLastPosition(widget.videoId, _controller.value.position);
      
      // Also sync to server
      final position = _controller.value.position.inSeconds;
      final duration = _controller.value.duration.inSeconds;
      
      if (duration > 0) {
        final dio = Dio(BaseOptions(baseUrl: Env.baseUrl));
        final authService = AuthService();
        final apiService = UserContentApiService(dio, authService);
        
        apiService.updateWatchProgress(
          videoId: widget.videoId,
          watchedDuration: position,
          totalDuration: duration,
        ).catchError((e) => print('⚠️ Failed to sync final progress: $e'));
      }
    }
    
    _watchProgressTimer?.cancel();
    _controller.dispose();
    _chewie?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.surfaceColor,
        title: Text(widget.title, style: const TextStyle(color: Colors.white)),
      ),
      body: Center(
        child: _isLoading
            ? const CircularProgressIndicator(color: AppTheme.primaryColor)
            : (_error != null)
                ? Text(_error!, style: const TextStyle(color: Colors.white))
                : (_chewie != null
                    ? (_subtitleController != null
                        ? SubtitleWrapper(
                            videoPlayerController: _controller,
                            subtitleController: _subtitleController!,
                            subtitleStyle: SubtitleStyle(
                              textColor: Colors.white,
                              fontSize: MediaQuery.of(context).orientation == Orientation.landscape ? 22.0 : 16.0,
                              hasBorder: true,
                              position: SubtitlePosition(
                                bottom: MediaQuery.of(context).orientation == Orientation.landscape ? 20 : 40,
                              ),
                            ),
                            videoChild: Chewie(controller: _chewie!),
                          )
                        : Chewie(controller: _chewie!))
                    : const SizedBox.shrink()),
      ),
    );
  }
}
