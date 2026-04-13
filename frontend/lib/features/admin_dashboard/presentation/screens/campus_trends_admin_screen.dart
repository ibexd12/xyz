import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/auth/env.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/admin_navigation_drawer.dart';
import '../../../../services/admin_api_service.dart';
import '../../../../services/auth_service.dart';

class CampusTrendsAdminScreen extends StatefulWidget {
  const CampusTrendsAdminScreen({super.key});

  @override
  State<CampusTrendsAdminScreen> createState() => _CampusTrendsAdminScreenState();
}

class _CampusTrendsAdminScreenState extends State<CampusTrendsAdminScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final List<String> _campusOptions = const [
    'campus_001',
    'campus_002',
    'campus_003',
  ];

  bool _isDarkMode = true;
  bool _isLoading = true;
  String? _error;
  String _selectedCampus = 'campus_001';

  late AdminApiService _adminApi;
  Timer? _autoRefreshTimer;

  List<Map<String, dynamic>> _analytics = const [];
  Map<String, dynamic> _stats = const {};
  List<Map<String, dynamic>> _trendingVideos = const [];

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
    final dio = Dio(
      BaseOptions(
        baseUrl: Env.apiUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
      ),
    );

    final authService = context.read<AuthService>();
    _adminApi = AdminApiService(dio, authService);

    await _loadCampusData();
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _loadCampusData(showLoader: false);
    });
  }

  Future<void> _loadCampusData({bool showLoader = true}) async {
    if (!mounted) return;

    if (showLoader) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final results = await Future.wait<dynamic>([
        _adminApi.getCampusTrendAnalytics(campus: _selectedCampus),
        _adminApi.getCampusTrendStats(campus: _selectedCampus),
        _adminApi.getCampusTrendingVideos(campus: _selectedCampus, limit: 10),
      ]);

      final analytics = (results[0] as List<Map<String, dynamic>>)
        ..sort((a, b) => _readTimestamp(a).compareTo(_readTimestamp(b)));
      final stats = results[1] as Map<String, dynamic>;
      final trendingPayload = results[2] as Map<String, dynamic>;
      final trending = ((trendingPayload['trendingVideos'] as List?) ?? const [])
          .map((item) => _toMap(item))
          .toList(growable: false);

      if (!mounted) return;
      setState(() {
        _analytics = analytics;
        _stats = stats;
        _trendingVideos = trending;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  DateTime _readTimestamp(Map<String, dynamic> row) {
    final raw = row['Timestamp'] ?? row['timestamp'];
    if (raw is String) {
      return DateTime.tryParse(raw) ?? DateTime.fromMillisecondsSinceEpoch(0);
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  Map<String, dynamic> _toMap(dynamic item) {
    if (item is Map<String, dynamic>) return item;
    if (item is Map) {
      return item.map((key, value) => MapEntry(key.toString(), value));
    }
    return <String, dynamic>{};
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: _isDarkMode ? AppTheme.backgroundColor : Colors.white,
      drawer: AdminNavigationDrawer(currentRoute: AppRouter.campusTrends),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopHeader(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? _buildErrorState()
                  : RefreshIndicator(
                      onRefresh: _loadCampusData,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          _buildTitleSection(),
                          const SizedBox(height: 24),
                          _buildCampusSelector(),
                          const SizedBox(height: 16),
                          _buildStatsGrid(),
                          const SizedBox(height: 24),
                          _buildHourlyActivity(),
                          const SizedBox(height: 24),
                          _buildTrendingList(),
                          const SizedBox(height: 16),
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
            child: Text(
              'Campus Trends Monitor',
              style: TextStyle(
                color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            onPressed: () => _loadCampusData(showLoader: false),
            icon: Icon(
              Icons.refresh,
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            ),
            tooltip: 'Refresh',
          ),
          PopupMenuButton<String>(
            icon: Icon(
              Icons.more_vert,
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            ),
            onSelected: (value) {
              if (value == 'theme') {
                setState(() {
                  _isDarkMode = !_isDarkMode;
                });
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
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTitleSection() {
    final totalInteractions = _toInt(_stats['TotalInteractions']);
    final uniqueUsers = _toInt(_stats['UniqueUsers']);
    final contentCount = _toInt(_stats['TotalContent']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Campus Trend Analytics',
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Tracking momentum for $_selectedCampus across the latest 24-hour window.',
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildKpiChip('Interactions', totalInteractions.toString()),
            _buildKpiChip('Unique Users', uniqueUsers.toString()),
            _buildKpiChip('Tracked Content', contentCount.toString()),
          ],
        ),
      ],
    );
  }

  Widget _buildCampusSelector() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightCardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.location_city,
            color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: _selectedCampus,
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
              ),
              dropdownColor: _isDarkMode ? AppTheme.surfaceColor : Colors.white,
              style: TextStyle(
                color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
              ),
              items: _campusOptions
                  .map(
                    (campus) => DropdownMenuItem<String>(
                      value: campus,
                      child: Text(campus),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (value) {
                if (value == null || value == _selectedCampus) return;
                setState(() => _selectedCampus = value);
                _loadCampusData();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    final totalInteractions = _toInt(_stats['TotalInteractions']);
    final uniqueUsers = _toInt(_stats['UniqueUsers']);
    final contentCount = _toInt(_stats['TotalContent']);
    final activeHours = _analytics.where((row) => _toInt(row['TotalInteractions']) > 0).length;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Total Interactions',
                totalInteractions.toString(),
                '24h campus engagement',
                Icons.touch_app,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Unique Users',
                uniqueUsers.toString(),
                'Distinct peers in activity',
                Icons.people_alt_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Tracked Content',
                contentCount.toString(),
                'Videos with interactions',
                Icons.ondemand_video_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Active Hours',
                activeHours.toString(),
                'Hours with non-zero traffic',
                Icons.schedule,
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
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightCardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.primaryColor, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: _isDarkMode ? AppTheme.textTertiary : AppTheme.lightTextSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHourlyActivity() {
    final peak = _analytics.fold<int>(
      0,
      (max, row) => _toInt(row['TotalInteractions']) > max ? _toInt(row['TotalInteractions']) : max,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightCardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hourly Activity (Last 24h)',
            style: TextStyle(
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          if (_analytics.isEmpty)
            Text(
              'No activity has been recorded yet for this campus.',
              style: TextStyle(
                color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
              ),
            )
          else
            ..._analytics.reversed.take(8).map((row) {
              final interactions = _toInt(row['TotalInteractions']);
              final users = _toInt(row['UniqueUsers']);
              final timestamp = _readTimestamp(row);
              final ratio = peak == 0 ? 0.0 : interactions / peak;

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${timestamp.hour.toString().padLeft(2, '0')}:00 UTC',
                            style: TextStyle(
                              color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Text(
                          '$interactions interactions',
                          style: TextStyle(
                            color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '$users users',
                          style: TextStyle(
                            color: _isDarkMode ? AppTheme.textTertiary : AppTheme.lightTextSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: ratio,
                      minHeight: 7,
                      backgroundColor: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
                      color: AppTheme.primaryColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildTrendingList() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightCardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Top Trending Videos',
            style: TextStyle(
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          if (_trendingVideos.isEmpty)
            Text(
              'No trending videos yet for $_selectedCampus.',
              style: TextStyle(
                color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
              ),
            )
          else
            ..._trendingVideos.asMap().entries.map((entry) {
              final index = entry.key;
              final video = entry.value;
              final title = (video['title'] ?? video['Title'] ?? 'Untitled').toString();
              final views = _toInt(video['views'] ?? video['Views']);
              final score = _toDouble(video['trendingScore'] ?? video['TrendingScore']);

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _isDarkMode ? AppTheme.backgroundColor : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.16),
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: AppTheme.primaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$views views • score ${score.toStringAsFixed(1)}',
                            style: TextStyle(
                              color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.local_fire_department, color: Colors.orange, size: 18),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildKpiChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(
          color: AppTheme.primaryColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: AppTheme.errorColor, size: 48),
            const SizedBox(height: 10),
            Text(
              _error ?? 'Unable to load campus trend analytics.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _loadCampusData,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
