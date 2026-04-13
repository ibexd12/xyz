import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/admin_navigation_drawer.dart';
import '../../../../core/navigation/app_router.dart';
import 'package:dio/dio.dart';
import 'dart:async';
import '../../../../core/auth/token_storage.dart';
import '../../../../core/auth/env.dart';
import '../../../rooms/data/datasources/room_api_service.dart';

class WatchPartiesScreen extends StatefulWidget {
  const WatchPartiesScreen({super.key});

  @override
  State<WatchPartiesScreen> createState() => _WatchPartiesScreenState();
}

class _WatchPartiesScreenState extends State<WatchPartiesScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isDarkMode = true;
  List<WatchParty> _activeParties = [];
  bool _isLoading = true;
  final Map<String, List<RoomMember>> _membersByRoom = {};
  Timer? _refreshTimer;
  final TokenStorage _tokenStorage = TokenStorage();

  @override
  void initState() {
    super.initState();
    _loadActiveParties(showSpinner: true);
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _loadActiveParties(showSpinner: false),
    );
  }

  Future<void> _loadActiveParties({bool showSpinner = false}) async {
    if (showSpinner) {
      setState(() => _isLoading = true);
    }
    try {
      final rooms = await RoomApiService().getActiveRooms();
      final parties = rooms
          .map((r) => WatchParty(
                id: r.id,
                title: r.name,
                host: r.hostUserName,
                content: r.videoTitle,
                participants: r.currentMembers,
                maxParticipants: r.maxMembers,
                startTime: '',
                status: 'Active',
                privacy: r.isPublic ? 'Public' : 'Private',
              ))
          .toList();

      if (mounted) {
        setState(() {
          _activeParties = parties;
          if (showSpinner) {
            _isLoading = false;
          }
        });
      }
      await _loadMembersForRooms();
    } catch (e) {
      if (mounted) {
        if (showSpinner) {
          setState(() => _isLoading = false);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load rooms: $e'), backgroundColor: AppTheme.errorColor),
        );
      }
    }
  }

  Future<void> _loadMembersForRooms() async {
    try {
      final baseUrl = Env.baseUrl;
      final dio = Dio(BaseOptions(baseUrl: baseUrl));
      for (final party in _activeParties) {
        try {
          final res = await dio.get('/api/Room/${party.id}/members');
          final arr = (res.data as List?) ?? [];
          final members = arr.map((m) {
            final mm = m as Map<String, dynamic>;
            return RoomMember(
              userId: (mm['UserId'] ?? mm['userId'] ?? '').toString(),
              userName: (mm['UserName'] ?? mm['userName'] ?? 'Member').toString(),
            );
          }).toList();
          _membersByRoom[party.id] = members;
        } catch (_) {
          _membersByRoom[party.id] = const [];
        }
      }
      if (mounted) setState(() {});
    } catch (_) {}
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: _isDarkMode ? AppTheme.backgroundColor : Colors.white,
      drawer: AdminNavigationDrawer(currentRoute: AppRouter.watchParties),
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
                    _buildWatchPartiesTitle(),
                    const SizedBox(height: 24),
                    _buildStatsGrid(),
                    const SizedBox(height: 24),
                    _buildActiveParties(),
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
                  color: _isDarkMode ? AppTheme.borderLight : AppTheme.lightBorderColor,
                ),
              ),
              child: TextField(
                style: TextStyle(
                  color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                  fontSize: 12,
                ),
                decoration: InputDecoration(
                  hintText: 'Search watch parties...',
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

  Widget _buildWatchPartiesTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Watch Rooms',
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Manage active rooms and participation',
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildCreatePartyButton() { // ignore: unused_element
    return const SizedBox.shrink();
  }

  Widget _buildStatsGrid() {
    return Column(
      children: [
        // First row with 2 cards
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Active Parties',
                '12',
                'Currently running',
                Icons.group,
                3.0,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Total Participants',
                '156',
                'Users in parties',
                Icons.people,
                24.0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Second row with 2 cards
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Scheduled Parties',
                '8',
                'Upcoming events',
                Icons.schedule,
                2.0,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Avg. Party Size',
                '6.5',
                'Participants per party',
                Icons.analytics,
                0.3,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, String subtitle, IconData icon, double trend) {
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
                      color: trend >= 0 ? AppTheme.successColor : AppTheme.errorColor,
                      size: 10,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '${trend >= 0 ? '+' : ''}${trend.toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: trend >= 0 ? AppTheme.successColor : AppTheme.errorColor,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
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

  Widget _buildActiveParties() {
    return Container(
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Active Watch Rooms',
                style: TextStyle(
                  color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                _isLoading ? 'Loading...' : '${_activeParties.length} rooms',
                style: TextStyle(
                  color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            )
          else
            Column(
              children: _activeParties.map((party) => _buildPartyCard(party)).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildPartyCard(WatchParty party) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightSurfaceVariant,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _isDarkMode ? AppTheme.borderLight : AppTheme.lightBorderColor,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      party.title,
                      style: TextStyle(
                        color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Host: ${party.host} • ${party.content}',
                      style: TextStyle(
                        color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete Room',
                icon: Icon(Icons.delete_outline, color: _isDarkMode ? AppTheme.errorLight : AppTheme.errorColor, size: 18),
                onPressed: () async {
                  final baseUrl = Env.baseUrl;
                  final dio = Dio(BaseOptions(baseUrl: baseUrl));
                  try {
                    final token = await _tokenStorage.getAccessToken();
                    await dio.post(
                      '/api/Admin/rooms/${party.id}/close',
                      options: Options(
                        headers: token != null ? {'Authorization': 'Bearer $token'} : null,
                        validateStatus: (s) => s! < 500,
                      ),
                    );
                    setState(() {
                      _activeParties.removeWhere((p) => p.id == party.id);
                      _membersByRoom.remove(party.id);
                    });
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Room closed')));
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to close room: $e'), backgroundColor: AppTheme.errorColor));
                  }
                },
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _getStatusColor(party.status).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  party.status,
                  style: TextStyle(
                    color: _getStatusColor(party.status),
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: (party.privacy.toLowerCase() == 'private'
                          ? AppTheme.warningColor
                          : AppTheme.primaryColor)
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  party.privacy,
                  style: TextStyle(
                    color: party.privacy.toLowerCase() == 'private'
                        ? AppTheme.warningColor
                        : AppTheme.primaryColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.people,
                size: 14,
                color: AppTheme.textTertiary,
              ),
              const SizedBox(width: 4),
              Text(
                '${party.participants}/${party.maxParticipants} participants',
                style: TextStyle(
                  color: _isDarkMode ? AppTheme.lightBorderColor : AppTheme.lightTextPrimary,
                  fontSize: 10,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.schedule,
                size: 14,
                color: AppTheme.textTertiary,
              ),
              const SizedBox(width: 4),
              Text(
                party.startTime,
                style: TextStyle(
                  color: _isDarkMode ? AppTheme.lightBorderColor : AppTheme.lightTextPrimary,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if ((_membersByRoom[party.id]?.isNotEmpty ?? false)) ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _membersByRoom[party.id]!
                  .take(6)
                  .map<Widget>((m) {
                    final rm = m as RoomMember?;
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _isDarkMode ? AppTheme.borderLight : AppTheme.lightBorderColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        rm?.userName ?? 'Unknown',
                        style: TextStyle(
                          color: _isDarkMode ? AppTheme.lightBorderColor : AppTheme.lightTextPrimary,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    );
                  })
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Active':
        return AppTheme.successColor;
      case 'Scheduled':
        return AppTheme.primaryColor;
      case 'Ended':
        return _isDarkMode ? AppTheme.textSecondary! : AppTheme.lightTextSecondary!;
      default:
        return _isDarkMode ? AppTheme.textSecondary! : AppTheme.lightTextSecondary!;
    }
  }
}

class WatchParty {
  final String id;
  final String title;
  final String host;
  final String content;
  final int participants;
  final int maxParticipants;
  final String startTime;
  final String status;
  final String privacy;

  WatchParty({
    required this.id,
    required this.title,
    required this.host,
    required this.content,
    required this.participants,
    required this.maxParticipants,
    required this.startTime,
    required this.status,
    required this.privacy,
  });
}

class RoomMember {
  final String userId;
  final String userName;
  RoomMember({required this.userId, required this.userName});
}
