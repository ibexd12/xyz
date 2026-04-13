import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:dio/dio.dart';
import '../../data/services/shorts_api_service.dart';
import '../../data/models/trending_content_model.dart';
import '../../../../core/auth/env.dart';
import '../../../../../services/auth_service.dart';

class ShortsScreen extends StatefulWidget {
  final VoidCallback? onBackPressed;

  const ShortsScreen({super.key, this.onBackPressed});

  @override
  State<ShortsScreen> createState() => _ShortsScreenState();
}

class _ShortsScreenState extends State<ShortsScreen> {
  late Dio _dio;
  late AuthService _authService;
  late ShortsApiService _shortsApiService;
  List<TrendingContentModel> _shorts = [];
  bool _isLoading = true;
  String? _errorMessage;
  int _currentIndex = 0;
  final Map<int, VideoPlayerController> _videoControllers = {};
  final Map<int, ChewieController> _chewieControllers = {};
  final Map<int, bool> _likedVideos = {}; // Track liked videos
  final Map<int, int> _localLikeCounts = {}; // Track local like counts

  @override
  void initState() {
    super.initState();
    _initializeDio();
    _loadShorts();
  }

  void _initializeDio() {
    _dio = Dio(
      BaseOptions(
        baseUrl: Env.baseUrl,
        connectTimeout: Duration(seconds: Env.connectTimeout),
        receiveTimeout: Duration(seconds: Env.receiveTimeout),
      ),
    );
    _authService = AuthService();
    _shortsApiService = ShortsApiService(_dio, _authService);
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

          // Initialize like counts for all videos
          for (int i = 0; i < shorts.length; i++) {
            _localLikeCounts[i] = shorts[i].likes;
          }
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
  }

  @override
  void dispose() {
    for (var controller in _chewieControllers.values) {
      controller.dispose();
    }
    for (var controller in _videoControllers.values) {
      controller.dispose();
    }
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
      decoration: AppTheme.neu.cardDecoration(borderRadius: 0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
            onPressed: () {
              if (widget.onBackPressed != null) {
                widget.onBackPressed!.call();
                return;
              }

              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            },
          ),
          const SizedBox(width: 8),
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
            decoration: AppTheme.neu.pressed(borderRadius: 12),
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

        // Tap to play/pause (behind everything)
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

        // Video info overlay (bottom)
        Positioned(
          bottom: 0,
          left: 0,
          right: 80,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: AppTheme.neu.cardDecoration(borderRadius: 16).copyWith(
              color: AppTheme.cardColor.withValues(alpha: 0.85),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  short.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (short.genre.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: AppTheme.neu.smallCard(borderRadius: 12).copyWith(
                        color: AppTheme.primaryColor.withValues(alpha: 0.3),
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
                  ),
              ],
            ),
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

        // Right side action buttons (like YouTube Shorts) - MUST be last to receive taps!
        Positioned(
          right: 12,
          bottom: 80,
          child: Column(
            children: [
              _buildLikeButton(index, short),
              const SizedBox(height: 24),
              _buildCommentButton(short),
              const SizedBox(height: 24),
              _buildShareButton(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLikeButton(int index, TrendingContentModel short) {
    final isLiked = _likedVideos[index] ?? false;
    final likeCount = _localLikeCounts[index] ?? short.likes;

    return GestureDetector(
      onTap: () async {
        setState(() {
          if (isLiked) {
            _likedVideos[index] = false;
            _localLikeCounts[index] = likeCount - 1;
          } else {
            _likedVideos[index] = true;
            _localLikeCounts[index] = likeCount + 1;
          }
        });

        // Call API to update like count on backend
        try {
          final newCount = await _shortsApiService.toggleLike(short.id);
          // Debug print removed
          setState(() {
            _localLikeCounts[index] = newCount;
          });
        } catch (e) {
          // Debug print removed
          // Revert on error
          setState(() {
            _likedVideos[index] = !(_likedVideos[index] ?? false);
            _localLikeCounts[index] = likeCount;
          });
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: AppTheme.neu.pressed(borderRadius: 22),
            child: Icon(
              isLiked ? Icons.thumb_up : Icons.thumb_up_outlined,
              color: isLiked ? AppTheme.primaryColor : Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _formatCount(likeCount),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              shadows: [
                Shadow(
                  offset: Offset(0, 1),
                  blurRadius: 2,
                  color: Colors.black,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentButton(TrendingContentModel short) {
    return GestureDetector(
      onTap: () {
        _showCommentSheet(short);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: AppTheme.neu.pressed(borderRadius: 22),
            child: const Icon(
              Icons.comment_outlined,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Comment',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              shadows: [
                Shadow(
                  offset: Offset(0, 1),
                  blurRadius: 2,
                  color: Colors.black,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShareButton() {
    return GestureDetector(
      onTap: () {
        // TODO: Implement share functionality
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Share functionality coming soon'),
            duration: Duration(seconds: 2),
          ),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: AppTheme.neu.pressed(borderRadius: 22),
            child: const Icon(Icons.share, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 4),
          const Text(
            'Share',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              shadows: [
                Shadow(
                  offset: Offset(0, 1),
                  blurRadius: 2,
                  color: Colors.black,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showCommentSheet(TrendingContentModel short) {
    final TextEditingController commentController = TextEditingController();
    final ValueNotifier<List<Map<String, dynamic>>> comments = ValueNotifier(
      [],
    );
    final ValueNotifier<bool> isLoading = ValueNotifier(true);

    // Load comments
    Future<void> loadComments() async {
      isLoading.value = true;
      try {
        final fetchedComments = await _shortsApiService.getComments(short.id);
        // Debug print removed
        comments.value = fetchedComments;
      } catch (e) {
        // Debug print removed
      } finally {
        isLoading.value = false;
      }
    }

    loadComments();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: AppTheme.neu.cardDecoration(borderRadius: 20),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppTheme.borderColor, width: 1),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ValueListenableBuilder<List<Map<String, dynamic>>>(
                    valueListenable: comments,
                    builder: (context, commentList, _) {
                      return Text(
                        'Comments (${commentList.length})',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            // Comments list
            Expanded(
              child: ValueListenableBuilder<bool>(
                valueListenable: isLoading,
                builder: (context, loading, _) {
                  if (loading) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.primaryColor,
                      ),
                    );
                  }

                  return ValueListenableBuilder<List<Map<String, dynamic>>>(
                    valueListenable: comments,
                    builder: (context, commentList, _) {
                      if (commentList.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.comment_outlined,
                                size: 64,
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No comments yet',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.5),
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Be the first to comment!',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.3),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: commentList.length,
                        itemBuilder: (context, index) {
                          final comment = commentList[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const CircleAvatar(
                                  radius: 16,
                                  backgroundColor: AppTheme.primaryColor,
                                  child: Icon(
                                    Icons.person,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        comment['userName'] ?? 'Anonymous',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        comment['text'] ?? '',
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: 0.9,
                                          ),
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
            // Comment input
            Container(
              padding: EdgeInsets.only(left: 16, right: 16, top: 8, bottom: 8),
              decoration: AppTheme.neu.smallCard(borderRadius: 0),
              child: SafeArea(
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 16,
                      backgroundColor: AppTheme.primaryColor,
                      child: Icon(Icons.person, color: Colors.white, size: 16),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: commentController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Add a comment...',
                          hintStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.send, color: AppTheme.primaryColor),
                      onPressed: () async {
                        if (commentController.text.trim().isNotEmpty) {
                          final commentText = commentController.text.trim();
                          commentController.clear();

                          try {
                            // Debug print removed
                            await _shortsApiService.addComment(
                              short.id,
                              commentText,
                            );
                            // Debug print removed
                            // Reload comments
                            await loadComments();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Comment posted!'),
                                  duration: Duration(seconds: 1),
                                  backgroundColor: AppTheme.primaryColor,
                                ),
                              );
                            }
                          } catch (e) {
                            // Debug print removed
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to post comment: $e'),
                                  duration: const Duration(seconds: 2),
                                  backgroundColor: AppTheme.errorColor,
                                ),
                              );
                            }
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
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
