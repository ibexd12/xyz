import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:dio/dio.dart';
import 'dart:async';
import '../../../../core/widgets/admin_navigation_drawer.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../services/admin_api_service.dart';
import '../../../../services/auth_service.dart';
import '../../../../core/auth/env.dart';
import '../../data/models/analytics_overview.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isDarkMode = true;

  // API Service
  late AdminApiService _adminApi;

  // Real analytics data
  AnalyticsOverview? _overview;
  bool _isLoading = true;
  Timer? _autoRefreshTimer;

  @override
  void initState() {
    super.initState();
    _initializeApi();
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _initializeApi() async {
    try {
      // Debug print removed

      final apiUrl = Env.apiUrl;
      // Debug print removed

      final dio = Dio(
        BaseOptions(
          baseUrl: apiUrl,
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );

      final authService = context.read<AuthService>();
      _adminApi = AdminApiService(dio, authService);

      await _loadAnalytics();
      _startAutoRefresh();
    } catch (e) {
      // Debug print removed
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to initialize: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _loadAnalytics() async {
    if (!mounted) return;

    setState(() => _isLoading = true);

    try {
      // Debug print removed

      final overview = await _adminApi.getAnalyticsOverview();

      // Debug print removed

      if (mounted) {
        setState(() {
          _overview = overview;
          _isLoading = false;
        });
      }
    } catch (e) {
      // Debug print removed
      // Debug print removed

      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading analytics: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _startAutoRefresh() {
    // Auto-refresh every 30 seconds
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _loadAnalytics();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: _isDarkMode ? AppTheme.backgroundColor : Colors.white,
      drawer: AdminNavigationDrawer(currentRoute: AppRouter.analytics),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildAnalyticsTitle(),
                    const SizedBox(height: 24),
                    _buildStatsGrid(),
                    const SizedBox(height: 24),
                    _buildChartsSection(),
                    const SizedBox(height: 24),
                    _buildInsightsSection(),
                    const SizedBox(height: 24),
                    _buildReportingSection(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceVariant,
        border: Border(
          bottom: BorderSide(
            color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              Icons.menu,
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
              size: 20,
            ),
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 36,
              decoration: BoxDecoration(
                color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightCardColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _isDarkMode
                      ? AppTheme.borderLight
                      : AppTheme.lightBorderColor,
                ),
              ),
              child: TextField(
                style: TextStyle(
                  color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                  fontSize: 12,
                ),
                decoration: InputDecoration(
                  hintText: 'Search analytics...',
                  hintStyle: TextStyle(
                    color: _isDarkMode ? AppTheme.textTertiary : AppTheme.lightTextSecondary,
                    fontSize: 12,
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: _isDarkMode ? AppTheme.textTertiary : AppTheme.lightTextSecondary,
                    size: 16,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          PopupMenuButton(
            icon: Icon(
              Icons.more_vert,
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
              size: 20,
            ),
            onSelected: (value) {
              switch (value) {
                case 'theme':
                  setState(() {
                    _isDarkMode = !_isDarkMode;
                  });
                  break;
                case 'notifications':
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'theme',
                child: Row(
                  children: [
                    Icon(
                      _isDarkMode ? Icons.light_mode : Icons.dark_mode,
                      size: 18,
                      color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                    ),
                    const SizedBox(width: 8),
                    Text(_isDarkMode ? 'Light Mode' : 'Dark Mode'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'notifications',
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_outlined,
                      size: 18,
                      color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                    ),
                    const SizedBox(width: 8),
                    const Text('Notifications'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Analytics',
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'User engagement metrics and content insights',
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildStatsGrid() {
    if (_isLoading) {
      return Container(
        padding: const EdgeInsets.all(32),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_overview == null) {
      return Container(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Text(
            'No analytics data available',
            style: TextStyle(
              color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
              fontSize: 14,
            ),
          ),
        ),
      );
    }

    // Format large numbers
    String formatNumber(int number) {
      if (number >= 1000000) {
        return '${(number / 1000000).toStringAsFixed(1)}M';
      } else if (number >= 1000) {
        return '${(number / 1000).toStringAsFixed(1)}K';
      }
      return number.toString();
    }

    return Column(
      children: [
        // First row: Total Users and Active Users
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Total Users',
                formatNumber(_overview!.totalUsers),
                'Registered users',
                Icons.people,
                null,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Active Users',
                formatNumber(_overview!.activeUsers),
                'Currently active',
                Icons.person,
                null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Second row: Total Views and Total Content
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Total Views',
                formatNumber(_overview!.totalViews),
                'Content views',
                Icons.visibility,
                null,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Total Content',
                formatNumber(_overview!.totalVideos),
                '${_overview!.totalVideos} videos',
                Icons.video_library,
                null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Third row: Total Likes and Active Rooms
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Total Likes',
                formatNumber(_overview!.totalLikes),
                'Content engagement',
                Icons.favorite,
                null,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Active Rooms',
                formatNumber(_overview!.activeRooms),
                'P2P connections',
                Icons.share,
                null,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    double? trend, // Made optional
  ) {
    return Container(
      height: 120,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
          width: 1,
        ),
        boxShadow: [
          if (!_isDarkMode)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                icon,
                color: AppTheme.textTertiary,
                size: 16,
              ),
            ],
          ),
          Text(
            value,
            style: TextStyle(
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              height: 1.1,
            ),
          ),
          Row(
            children: [
              if (trend != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: trend >= 0
                        ? AppTheme.successColor.withValues(alpha: 0.1)
                        : AppTheme.errorColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        trend >= 0 ? Icons.trending_up : Icons.trending_down,
                        color: trend >= 0
                            ? AppTheme.successColor
                            : AppTheme.errorColor,
                        size: 10,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${trend >= 0 ? '+' : ''}${trend.toStringAsFixed(1)}%',
                        style: TextStyle(
                          color: trend >= 0
                              ? AppTheme.successColor
                              : AppTheme.errorColor,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  subtitle,
                  style: TextStyle(
                    color: _isDarkMode ? AppTheme.textSecondary : AppTheme.textTertiary,
                    fontSize: 10,
                    fontWeight: FontWeight.w400,
                    height: 1.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Daily Streaming Traffic',
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          height: 200,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Stream count and bandwidth usage',
                      style: TextStyle(
                        color: _isDarkMode
                            ? AppTheme.textSecondary
                            : AppTheme.lightTextSecondary,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildChartLegend('Streams', AppTheme.primaryColor),
                  const SizedBox(width: 8),
                  _buildChartLegend('Bandwidth', AppTheme.successColor),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppTheme.primaryColor.withValues(alpha: 0.1),
                        AppTheme.successColor.withValues(alpha: 0.1),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.trending_up,
                        size: 32,
                        color: _isDarkMode
                            ? AppTheme.textTertiary
                            : AppTheme.textTertiary,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Chart Visualization',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _isDarkMode
                              ? AppTheme.textTertiary
                              : AppTheme.textTertiary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        'Real-time data display',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _isDarkMode
                              ? AppTheme.lightTextSecondary
                              : AppTheme.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChartLegend(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildInsightsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Audience Insights',
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _buildInsightCard('Top Content Categories', [
                  {
                    'name': 'Movies',
                    'percentage': '42%',
                    'color': AppTheme.primaryColor,
                  },
                  {
                    'name': 'TV Shows',
                    'percentage': '31%',
                    'color': AppTheme.successColor,
                  },
                  {
                    'name': 'Documentaries',
                    'percentage': '18%',
                    'color': AppTheme.warningColor,
                  },
                  {
                    'name': 'Others',
                    'percentage': '9%',
                    'color': AppTheme.textSecondary,
                  },
                ]),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildInsightCard('Device Distribution', [
                  {
                    'name': 'Mobile',
                    'percentage': '45%',
                    'color': AppTheme.primaryColor,
                  },
                  {
                    'name': 'Desktop',
                    'percentage': '32%',
                    'color': AppTheme.successColor,
                  },
                  {
                    'name': 'Smart TV',
                    'percentage': '18%',
                    'color': AppTheme.warningColor,
                  },
                  {
                    'name': 'Tablet',
                    'percentage': '5%',
                    'color': AppTheme.textSecondary,
                  },
                ]),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInsightCard(String title, List<Map<String, dynamic>> data) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: TextStyle(
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          ...data.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: item['color'],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item['name'],
                      style: TextStyle(
                        color: _isDarkMode
                            ? AppTheme.lightBorderColor
                            : AppTheme.lightTextPrimary,
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    item['percentage'],
                    style: TextStyle(
                      color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Reports & Export',
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(
                    Icons.download,
                    color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Export Analytics Data',
                    style: TextStyle(
                      color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Export',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildReportOption(
                      'PDF Report',
                      Icons.picture_as_pdf,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildReportOption('CSV Data', Icons.table_chart),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildReportOption('Excel File', Icons.description),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReportOption(String title, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightSurfaceVariant,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _isDarkMode ? AppTheme.borderLight : AppTheme.lightBorderColor,
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
            size: 24,
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              color: _isDarkMode ? AppTheme.lightBorderColor : AppTheme.lightTextPrimary,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
