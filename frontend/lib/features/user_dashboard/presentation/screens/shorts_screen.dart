import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:dio/dio.dart';
import '../../data/services/shorts_api_service.dart';
import '../../data/services/shorts_hub_service.dart';
import '../../data/models/trending_content_model.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/auth/env.dart';
import '../../../../../services/auth_service.dart';

class ShortsScreen extends StatefulWidget {
  const ShortsScreen({super.key});

  @override
  State<ShortsScreen> createState() => _ShortsScreenState();
}

class _ShortsScreenState extends State<ShortsScreen> {
  late ShortsApiService _shortsApiService;
  late AuthService _authService;
  List<TrendingContentModel> _shorts = [];
  bool _isLoading = true;
  String? _errorMessage;
  int _currentIndex = 0;
  final Map<int, VideoPlayerController> _videoControllers = {};
  final Map<int, ChewieController> _chewieControllers = {};
  final Map<String, List<Map<String, dynamic>>> _commentsByVideoId = {};
  Timer? _commentsRefreshTimer;
  bool _isLoadingMore = false;
  final int _pageSize = 10;
  ShortsHubService? _hub;
  // ignore: unused_field
  StreamSubscription? _likeSub;
  // ignore: unused_field
  StreamSubscription? _viewSub;
  // ignore: unused_field
  StreamSubscription? _commentSub;

  @override
  void initState() {
    super.initState();
    _initializeDio();
    _loadShorts();
    _initHub();
  }

  void _initHub() {
    _hub = ShortsHubService();
    _hub!.connect();

    _likeSub = _hub!.likes.listen((data) {
      if (!mounted) return;
      final id = (data['VideoId'] ?? data['videoId'] ?? '').toString();
      final likes = (data['Likes'] ?? data['likes'] ?? 0) as int;
      final idx = _shorts.indexWhere((s) => s.id == id);
      if (idx >= 0) {
        setState(() {
          final s = _shorts[idx];
          _shorts[idx] = TrendingContentModel(
            id: s.id,
            title: s.title,
            genre: s.genre,
            thumbnailUrl: s.thumbnailUrl,
            videoUrl: s.videoUrl,
            views: s.views,
            likes: likes,
            createdAt: s.createdAt,
            uploaderName: s.uploaderName,
            isShort: s.isShort,
          );
        });
      }
    });

    _commentSub = _hub!.comments.listen((data) {
      if (!mounted) return;
      final id = (data['VideoId'] ?? data['videoId'] ?? '').toString();
      final comment = (data['Comment'] ?? data['comment'] ?? {}) as Map<String, dynamic>;
      final list = _commentsByVideoId[id] ?? [];
      setState(() {
        _commentsByVideoId[id] = [comment, ...list];
      });
    });

    _viewSub = _hub!.views.listen((data) {
      if (!mounted) return;
      final id = (data['VideoId'] ?? data['videoId'] ?? '').toString();
      final idx = _shorts.indexWhere((s) => s.id == id);
      if (idx >= 0) {
        // We could fetch exact view count or just increment
        // Since backend sends increment event, we might need to fetch fresh data or increment locally
        // But backend sends { VideoId }, no count.
        // So we just increment locally.
        setState(() {
          final s = _shorts[idx];
          _shorts[idx] = TrendingContentModel(
            id: s.id,
            title: s.title,
            genre: s.genre,
            thumbnailUrl: s.thumbnailUrl,
            videoUrl: s.videoUrl,
            views: s.views + 1,
            likes: s.likes,
            createdAt: s.createdAt,
            uploaderName: s.uploaderName,
            isShort: s.isShort,
          );
        });
      }
    });
  }

  void _initializeDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: Env.baseUrl,
        connectTimeout: Duration(seconds: Env.connectTimeout),
        receiveTimeout: Duration(seconds: Env.receiveTimeout),
      ),
    );
    _authService = AuthService();
    _shortsApiService = ShortsApiService(dio, _authService);
  }

  Future<void> _loadShorts() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final shorts = await _shortsApiService.getShorts(limit: 20);

      if (mounted) {
        setState(() {
          _shorts = shorts;
          _isLoading = false;
        });

        // Preload first video
        if (_shorts.isNotEmpty) {
          _initializeVideo(0);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load shorts: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _initializeVideo(int index) async {
    if (_videoControllers.containsKey(index)) return;

    try {
      final videoUrl = _shorts[index].videoUrl;
      // Debug print removed

      final controller = VideoPlayerController.networkUrl(Uri.parse(videoUrl));
      await controller.initialize();

      if (mounted) {
        final chewieController = ChewieController(
          videoPlayerController: controller,
          autoPlay: index == _currentIndex,
          looping: true,
          aspectRatio: 9 / 16,
          showControls: false,
          allowFullScreen: false,
          allowMuting: true,
          showOptions: false,
        );

        setState(() {
          _videoControllers[index] = controller;
          _chewieControllers[index] = chewieController;
        });

        // Increment view count when video starts playing
        if (index == _currentIndex) {
          _shortsApiService.incrementViewCount(_shorts[index].id);
        }
      }
    } catch (e) {
      // Debug print removed
    }
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });

    // Pause previous video
    if (_videoControllers.containsKey(index - 1)) {
      _videoControllers[index - 1]?.pause();
    }
    if (_videoControllers.containsKey(index + 1)) {
      _videoControllers[index + 1]?.pause();
    }

    // Play current video
    if (_videoControllers.containsKey(index)) {
      _videoControllers[index]?.play();
      _shortsApiService.incrementViewCount(_shorts[index].id);
    } else {
      _initializeVideo(index);
    }

    // Preload next video
    if (index + 1 < _shorts.length &&
        !_videoControllers.containsKey(index + 1)) {
      _initializeVideo(index + 1);
    }

    // Start comments polling for current short
    _commentsRefreshTimer?.cancel();
    final currentId = _shorts[index].id;
    _commentsRefreshTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _refreshComments(currentId);
      _refreshCurrentShortStats(index);
    });

    // Infinite scroll: load more when near end
    if (!_isLoadingMore && index >= _shorts.length - 3) {
      _loadMore();
    }
  }

  Future<void> _refreshCurrentShortStats(int index) async {
    try {
      final list = await _shortsApiService.getShorts(limit: _shorts.length);
      final id = _shorts[index].id;
      final updated = list.firstWhere((e) => e.id == id, orElse: () => _shorts[index]);
      setState(() {
        final current = _shorts[index];
        _shorts[index] = TrendingContentModel(
          id: current.id,
          title: current.title,
          genre: current.genre,
          thumbnailUrl: current.thumbnailUrl,
          videoUrl: current.videoUrl,
          views: updated.views,
          likes: current.likes > updated.likes ? current.likes : updated.likes,
          createdAt: current.createdAt,
          uploaderName: current.uploaderName,
          isShort: current.isShort,
        );
      });
    } catch (_) {}
  }

  Future<void> _loadMore() async {
    try {
      setState(() => _isLoadingMore = true);
      final next = await _shortsApiService.getShorts(limit: _shorts.length + _pageSize);
      // Append only new items by id
      final existingIds = _shorts.map((s) => s.id).toSet();
      final additions = next.where((s) => !existingIds.contains(s.id)).toList();
      if (additions.isNotEmpty) {
        setState(() {
          _shorts.addAll(additions);
        });
      }
    } catch (_) {}
    finally {
      setState(() => _isLoadingMore = false);
    }
  }

  @override
  void dispose() {
    _commentsRefreshTimer?.cancel();
    for (var controller in _chewieControllers.values) {
      controller.dispose();
    }
    for (var controller in _videoControllers.values) {
      controller.dispose();
    }
    _hub?.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildShortsHeader(context),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.primaryColor,
                      ),
                    )
                  : _errorMessage != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: AppTheme.errorColor,
                            size: 48,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _errorMessage!,
                            style: const TextStyle(color: Colors.white),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadShorts,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor,
                            ),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  : _shorts.isEmpty
                  ? const Center(
                      child: Text(
                        'No shorts available',
                        style: TextStyle(color: Colors.white),
                      ),
                    )
                  : PageView.builder(
                      scrollDirection: Axis.vertical,
                      itemCount: _shorts.length,
                      onPageChanged: _onPageChanged,
                      itemBuilder: (context, index) {
                        return _buildShortsItem(index);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShortsHeader(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceColor,
        border: Border(bottom: BorderSide(color: AppTheme.borderColor, width: 1)),
      ),
      child: Row(
        children: [
          const Text(
            'Shorts',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppTheme.borderColor,
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
            child: IconButton(
              icon: const Icon(Icons.search, color: Colors.white, size: 20),
              onPressed: () {
                // TODO: Implement search functionality
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShortsItem(int index) {
    final short = _shorts[index];
    final hasVideo = _chewieControllers.containsKey(index);

    return Stack(
      children: [
        // Video player or loading indicator
        if (hasVideo)
          Positioned.fill(child: Chewie(controller: _chewieControllers[index]!))
        else
          Container(
            width: double.infinity,
            height: double.infinity,
            color: AppTheme.surfaceColor,
            child: const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            ),
          ),

        // Video info overlay
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.black.withValues(alpha: 0.8),
                  Colors.black.withValues(alpha: 0.4),
                  Colors.transparent,
                ],
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  short.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 16,
                      backgroundColor: AppTheme.primaryColor,
                      child: Icon(Icons.person, color: Colors.white, size: 16),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        short.uploaderName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (short.genre.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          short.genre,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildLikeButton(short, index),
                    const SizedBox(width: 16),
                    _buildActionButton(
                      Icons.visibility,
                      _formatCount(short.views),
                    ),
                    const SizedBox(width: 16),
                    _buildCommentButton(short),
                    const SizedBox(width: 16),
                    _buildActionButton(Icons.share, 'Share', onTap: () async {
                      try {
                        final url = short.videoUrl;
                        await Share.share(url, subject: short.title);
                      } catch (e) {
                        debugPrint('Error sharing: $e');
                      }
                    }),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Tap to play/pause
        Positioned.fill(
          child: GestureDetector(
            onTap: () {
              if (hasVideo) {
                final controller = _videoControllers[index]!;
                if (controller.value.isPlaying) {
                  controller.pause();
                } else {
                  controller.play();
                }
                setState(() {});
              }
            },
            child: Container(color: Colors.transparent),
          ),
        ),

        // Play/Pause icon overlay - only show when paused
        if (hasVideo)
          ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: _videoControllers[index]!,
            builder: (context, value, child) {
              if (!value.isPlaying && value.position != value.duration) {
                return const Center(
                  child: Icon(
                    Icons.play_circle_fill,
                    color: AppTheme.primaryColor,
                    size: 80,
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
      ],
    );
  }

  Widget _buildActionButton(IconData icon, String label, {VoidCallback? onTap}) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppTheme.borderColor,
            borderRadius: BorderRadius.all(Radius.circular(20)),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: const BorderRadius.all(Radius.circular(20)),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
      ],
    );
  }

  Widget _buildLikeButton(TrendingContentModel short, int index) {
    return _buildActionButton(
      Icons.thumb_up,
      _formatCount(short.likes),
      onTap: () async {
        try {
          final newCount = await _shortsApiService.toggleLike(short.id);
          setState(() {
            _shorts[index] = TrendingContentModel(
              id: short.id,
              title: short.title,
              genre: short.genre,
              thumbnailUrl: short.thumbnailUrl,
              videoUrl: short.videoUrl,
              views: short.views,
              likes: newCount,
              createdAt: short.createdAt,
              uploaderName: short.uploaderName,
              isShort: short.isShort,
            );
          });
        } catch (_) {}
      },
    );
  }

  Widget _buildCommentButton(TrendingContentModel short) {
    final count = (_commentsByVideoId[short.id]?.length ?? 0);
    return _buildActionButton(
      Icons.comment,
      count > 0 ? _formatCount(count) : 'Comment',
      onTap: () => _openCommentsSheet(short),
    );
  }

  Future<void> _openCommentsSheet(TrendingContentModel short) async {
    await _refreshComments(short.id);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.backgroundColor,
      isScrollControlled: true,
      builder: (context) {
        final controller = TextEditingController();
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: Column(
              children: [
                Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.centerLeft,
                  child: const Text('Comments', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                ),
                const Divider(color: AppTheme.borderColor, height: 1),
                Expanded(
                  child: StreamBuilder<List<Map<String, dynamic>>>(
                    stream: Stream.periodic(const Duration(seconds: 3)).asyncMap((_) => _shortsApiService.getComments(short.id)),
                    initialData: _commentsByVideoId[short.id] ?? const [],
                    builder: (context, snapshot) {
                      final list = snapshot.data ?? const [];
                      if (list.isEmpty) {
                        return const Center(
                          child: Text('No comments yet', style: TextStyle(color: AppTheme.textTertiary)),
                        );
                      }
                      return ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount: list.length,
                        itemBuilder: (context, i) {
                          final c = list[i];
                          final user = (c['userName'] ?? c['username'] ?? c['user'] ?? 'Unknown').toString();
                          final text = (c['text'] ?? c['comment'] ?? '').toString();
                          return ListTile(
                            leading: const CircleAvatar(radius: 16, backgroundColor: AppTheme.primaryColor, child: Icon(Icons.person, color: Colors.white, size: 16)),
                            title: Text(user, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                            subtitle: Text(text, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                          );
                        },
                      );
                    },
                  ),
                ),
                const Divider(color: AppTheme.borderColor, height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            hintText: 'Add a comment...',
                            hintStyle: TextStyle(color: AppTheme.textTertiary),
                            border: OutlineInputBorder(borderSide: BorderSide(color: AppTheme.borderColor)),
                            enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: AppTheme.borderColor)),
                            focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppTheme.primaryColor)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () async {
                          final text = controller.text.trim();
                          if (text.isEmpty) return;
                          try {
                            await _shortsApiService.addComment(short.id, text);
                            controller.clear();
                            await _refreshComments(short.id);
                            setState(() {});
                          } catch (_) {}
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
                        child: const Text('Send'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _refreshComments(String videoId) async {
    try {
      final comments = await _shortsApiService.getComments(videoId);
      setState(() {
        _commentsByVideoId[videoId] = comments;
      });
    } catch (_) {}
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }
}

