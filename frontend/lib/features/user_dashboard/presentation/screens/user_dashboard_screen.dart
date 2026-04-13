import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart' as provider_package;
import 'package:dio/dio.dart';
import '../../../../services/auth_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../core/auth/env.dart';
import '../../data/services/user_content_api_service.dart';
import '../../data/models/trending_content_model.dart';
import '../../data/models/continue_watching_model.dart';
import 'downloads.dart';
import 'profile_screen.dart';
import 'rooms_dashboard_screen.dart';
// ignore: unused_import
import 'room_screen.dart';
import 'shorts_dashboard_screen.dart';
import 'simple_video_player_screen.dart';
import '../widgets/search_screen_widget.dart';

class UserDashboardScreen extends StatefulWidget {
  final int initialIndex;

  const UserDashboardScreen({super.key, this.initialIndex = 0});

  @override
  State<UserDashboardScreen> createState() => _UserDashboardScreenState();
}

class _UserDashboardScreenState extends State<UserDashboardScreen> {
  late int _selectedIndex;
  late final PageController _pageController;

  // API integration state
  bool _isLoadingHome = false;
  String? _homeError;
  List<ContinueWatchingModel> _continueWatching = [];
  List<TrendingContentModel> _trendingContent = [];
  List<TrendingContentModel> _allVideos = [];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    _loadHomeContent();
  }

  Future<void> _loadHomeContent() async {
    setState(() {
      _isLoadingHome = true;
      _homeError = null;
    });

    try {
      final authService = provider_package.Provider.of<AuthService>(
        context,
        listen: false,
      );
      final dio = Dio(
        BaseOptions(
          baseUrl: Env.baseUrl,
          connectTimeout: Duration(seconds: Env.connectTimeout),
          receiveTimeout: Duration(seconds: Env.receiveTimeout),
        ),
      );

      final apiService = UserContentApiService(dio, authService);
      final homeContent = await apiService.getHomeContent();
      final allVideos = await apiService.getAllVideos();
      bool looksShortGenre(String g) => g.toLowerCase().contains('short');
      final filteredTrending = homeContent.trendingContent
          .where((c) => c.isShort == false && !looksShortGenre(c.genre))
          .toList();
      final filteredAll = allVideos
          .where((c) => c.isShort == false && !looksShortGenre(c.genre))
          .toList();

      setState(() {
        _continueWatching = homeContent.continueWatching;
        _trendingContent = filteredTrending;
        _allVideos = filteredAll;
        _isLoadingHome = false;
      });
    } catch (e) {
      setState(() {
        _homeError = e.toString();
        _isLoadingHome = false;
      });
      // Debug print removed
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            if (_selectedIndex == 0) _buildPersistentTopBar(),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() => _selectedIndex = index);
                },
                children: [
                  _buildHomeScreen(),
                  _buildShortsScreen(),
                  _buildRoomsScreen(),
                  _buildDownloadsScreen(),
                  const ProfileScreen(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SSBottomNav(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
            _pageController.animateToPage(
              index,
              duration: AppTheme.animNormal,
              curve: Curves.easeInOut,
            );
          });
        },
        items: const [
          SSBottomNavItem(
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
            label: 'Home',
          ),
          SSBottomNavItem(
            icon: Icons.play_circle_outline_rounded,
            activeIcon: Icons.play_circle_rounded,
            label: 'Shorts',
          ),
          SSBottomNavItem(
            icon: Icons.groups_outlined,
            activeIcon: Icons.groups_rounded,
            label: 'Rooms',
          ),
          SSBottomNavItem(
            icon: Icons.download_outlined,
            activeIcon: Icons.download_rounded,
            label: 'Downloads',
          ),
          SSBottomNavItem(
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildPersistentTopBar() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: AppTheme.neu.clayButton(borderRadius: 10),
            child: Container(
              decoration: BoxDecoration(
                gradient: AppTheme.gradients.clayOverlay,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 20),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'SwiftShare',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const Spacer(),
          // Search
          _TopBarIconButton(
            icon: Icons.search_rounded,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => Scaffold(
                    backgroundColor: AppTheme.backgroundColor,
                    body: SafeArea(child: SearchScreenWidget(isDarkMode: true)),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          // Notifications
          _TopBarIconButton(
            icon: Icons.notifications_outlined,
            onTap: () => _showNotifications(),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeScreen() {
    return provider_package.Consumer<AuthService>(
      builder: (context, auth, _) {
        // Loading state
        if (_isLoadingHome && _continueWatching.isEmpty && _trendingContent.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(color: AppTheme.primaryColor),
                const SizedBox(height: 16),
                Text(
                  'Loading content...',
                  style: TextStyle(
                    color: AppTheme.textTertiary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          );
        }

        // Error state
        if (_homeError != null && _continueWatching.isEmpty && _trendingContent.isEmpty) {
          return SSEmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Error loading content',
            subtitle: _homeError,
            actionLabel: 'Retry',
            onAction: _loadHomeContent,
          );
        }

        return RefreshIndicator(
          onRefresh: _loadHomeContent,
          color: AppTheme.primaryColor,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildWelcomeCard(auth),
                const SizedBox(height: 20),
                if (_continueWatching.isNotEmpty) ...[
                  _buildRecentActivity(),
                  const SizedBox(height: 20),
                ],
                _buildFeaturedContent(),
                const SizedBox(height: 20),
                if (_allVideos.isNotEmpty) _buildAllVideosSection(),
                const SizedBox(height: 80),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildShortsScreen() {
    return ShortsScreen(
      onBackPressed: () {
        setState(() => _selectedIndex = 0);
        _pageController.animateToPage(
          0,
          duration: AppTheme.animNormal,
          curve: Curves.easeInOut,
        );
      },
    );
  }

  Widget _buildRoomsScreen() {
    // Return the RoomsScreen widget directly
    return const RoomsScreen();
  }

  Widget _buildDownloadsScreen() {
    // Return the DownloadsScreen widget directly
    return const DownloadsScreen();
  }

  Widget _buildWelcomeCard(AuthService auth) {
    bool isNewUser = auth.isNewUser;
    String displayName = auth.userName;

    if (displayName.isEmpty) {
      if (auth.userEmail.isNotEmpty) {
        displayName = auth.userEmail.split('@')[0];
      } else {
        displayName = 'User';
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.neu.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              SSAvatar(
                name: displayName,
                imageUrl: auth.profileImageUrl.isNotEmpty
                    ? (auth.profileImageUrl.startsWith('http')
                        ? auth.profileImageUrl
                        : '${Env.baseUrl}${auth.profileImageUrl.startsWith('/') ? '' : '/'}${auth.profileImageUrl}')
                    : null,
                size: 44,
                borderColor: AppTheme.primaryColor.withValues(alpha: 0.3),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isNewUser ? 'Welcome,' : 'Welcome back,',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      displayName,
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            isNewUser
                ? "Let's get started with your streaming journey"
                : 'Continue your streaming journey',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Continue Watching',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () {},
              child: Text(
                'See all',
                style: TextStyle(color: AppTheme.primaryColor, fontSize: 13),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 150,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(left: 2),
            itemCount: _continueWatching.length,
            itemBuilder: (context, index) {
              final content = _continueWatching[index];
              return InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SimpleVideoPlayerScreen(
                        videoId: content.id,
                        title: content.title,
                        videoUrl: content.videoUrl,
                      ),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(AppTheme.radius.md),
                child: Container(
                  width: 240,
                  margin: const EdgeInsets.only(right: 12),
                  padding: EdgeInsets.all(AppTheme.spacing.md),
                  decoration: AppTheme.neu.smallCard(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 70,
                        width: double.infinity,
                        decoration: AppTheme.neu.deep(borderRadius: 8),
                        child: content.thumbnailUrl.isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  content.thumbnailUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      color: AppTheme.deepColor,
                                      child: Icon(
                                        Icons.videocam,
                                        color: AppTheme.textTertiary,
                                        size: 30,
                                      ),
                                    );
                                  },
                                  frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                                    if (wasSynchronouslyLoaded) return child;
                                    return AnimatedOpacity(
                                      opacity: frame == null ? 0 : 1,
                                      duration: AppTheme.animNormal,
                                      child: child,
                                    );
                                  },
                                ),
                              )
                            : Container(
                                color: AppTheme.deepColor,
                                child: Icon(
                                  Icons.videocam,
                                  color: AppTheme.textTertiary,
                                  size: 30,
                                ),
                              ),
                      ),
                      const SizedBox(height: 8),
                      Flexible(
                        child: Text(
                          content.title,
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        content.subtitle,
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 11,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            flex: (content.progress * 100).toInt(),
                            child: Container(
                              height: 3,
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          Expanded(
                            flex: (100 - (content.progress * 100)).toInt(),
                            child: Container(
                              height: 3,
                              decoration: BoxDecoration(
                                color: AppTheme.deepColor,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturedContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Trending Now',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (_trendingContent.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radius.xl),
                ),
                child: Text(
                  '${_trendingContent.length} videos',
                  style: TextStyle(
                    color: AppTheme.primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 220,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _trendingContent.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final content = _trendingContent[index];
              return InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SimpleVideoPlayerScreen(
                        videoId: content.id,
                        title: content.title,
                        videoUrl: content.videoUrl,
                      ),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 160,
                  decoration: AppTheme.neu.cardDecoration(borderRadius: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.all(6),
                              decoration: AppTheme.neu.deep(borderRadius: 12),
                              child: content.thumbnailUrl.isNotEmpty
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.network(
                                        content.thumbnailUrl,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        errorBuilder: (context, error, stackTrace) {
                                          return Container(
                                            color: AppTheme.deepColor,
                                            child: Center(
                                              child: Icon(
                                                Icons.videocam,
                                                color: AppTheme.textTertiary,
                                                size: 40,
                                              ),
                                            ),
                                          );
                                        },
                                        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                                          if (wasSynchronouslyLoaded) return child;
                                          return AnimatedOpacity(
                                            opacity: frame == null ? 0 : 1,
                                            duration: AppTheme.animNormal,
                                            child: child,
                                          );
                                        },
                                      ),
                                    )
                                  : Container(
                                      decoration: BoxDecoration(
                                        color: AppTheme.deepColor,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Center(
                                        child: Text(
                                          content.title.isNotEmpty ? content.title[0].toUpperCase() : 'V',
                                          style: TextStyle(
                                            color: AppTheme.textTertiary,
                                            fontSize: 36,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                            Positioned(
                              top: 10,
                              left: 10,
                              child: NeuBadge(text: '#${index + 1}', color: AppTheme.primaryColor),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.all(AppTheme.spacing.sm + 2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              content.title,
                              style: TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              content.genre,
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.visibility_outlined,
                                  size: 12,
                                  color: AppTheme.textTertiary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _formatViews(content.views),
                                  style: TextStyle(
                                    color: AppTheme.textTertiary,
                                    fontSize: 10,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.favorite_outline,
                                  size: 12,
                                  color: AppTheme.textTertiary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${content.likes}',
                                  style: TextStyle(
                                    color: AppTheme.textTertiary,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  String _formatViews(int views) {
    if (views >= 1000000) {
      return '${(views / 1000000).toStringAsFixed(1)}M';
    } else if (views >= 1000) {
      return '${(views / 1000).toStringAsFixed(1)}K';
    }
    return '$views';
  }

  Widget _buildAllVideosSection() {
    final items = _allVideos
        .where((c) => c.isShort == false && !c.genre.toLowerCase().contains('short'))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'All Videos',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radius.xl),
              ),
              child: Text(
                '${items.length} videos',
                style: TextStyle(
                  color: AppTheme.primaryColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 400,
          child: GridView.builder(
            physics: const BouncingScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.85,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final content = items[index];
              return InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SimpleVideoPlayerScreen(
                        videoId: content.id,
                        title: content.title,
                        videoUrl: content.videoUrl,
                      ),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  decoration: AppTheme.neu.cardDecoration(borderRadius: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.all(6),
                              decoration: AppTheme.neu.deep(borderRadius: 12),
                              child: content.thumbnailUrl.isNotEmpty
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.network(
                                        content.thumbnailUrl,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        errorBuilder: (context, error, stackTrace) {
                                          return Container(
                                            decoration: BoxDecoration(
                                              color: AppTheme.deepColor,
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Center(
                                              child: Text(
                                                content.title.isNotEmpty ? content.title[0].toUpperCase() : 'V',
                                                style: TextStyle(
                                                  color: AppTheme.textTertiary,
                                                  fontSize: 36,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                                          if (wasSynchronouslyLoaded) return child;
                                          return AnimatedOpacity(
                                            opacity: frame == null ? 0 : 1,
                                            duration: AppTheme.animNormal,
                                            child: child,
                                          );
                                        },
                                      ),
                                    )
                                  : Container(
                                      decoration: BoxDecoration(
                                        color: AppTheme.deepColor,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Center(
                                        child: Text(
                                          content.title.isNotEmpty ? content.title[0].toUpperCase() : 'V',
                                          style: TextStyle(
                                            color: AppTheme.textTertiary,
                                            fontSize: 36,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.all(AppTheme.spacing.sm + 2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              content.title,
                              style: TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              content.genre,
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.visibility_outlined,
                                  size: 12,
                                  color: AppTheme.textTertiary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _formatViews(content.views),
                                  style: TextStyle(
                                    color: AppTheme.textTertiary,
                                    fontSize: 10,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.favorite_outline,
                                  size: 12,
                                  color: AppTheme.textTertiary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${content.likes}',
                                  style: TextStyle(
                                    color: AppTheme.textTertiary,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showNotifications() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radius.lg)),
        title: Text(
          'Notifications',
          style: TextStyle(color: AppTheme.textPrimary),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                Icons.info,
                color: AppTheme.textSecondary,
              ),
              title: Text(
                'No new notifications',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Close',
              style: TextStyle(color: AppTheme.primaryColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBarIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _TopBarIconButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 38,
          height: 38,
          decoration: AppTheme.neu.smallCard(borderRadius: 12),
          child: Icon(
            icon,
            size: 20,
            color: AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}
