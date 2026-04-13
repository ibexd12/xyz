import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'package:provider/provider.dart';

import '../../../../core/auth/env.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/widgets/admin_navigation_drawer.dart';
import '../../../admin/data/admin_api_service.dart';
import '../../../authentication/auth/data/datasources/auth_service.dart';
import '../../data/models/persistent_peer_logs_response.dart';

class PersistentPeerLogsScreen extends StatefulWidget {
  const PersistentPeerLogsScreen({super.key});

  @override
  State<PersistentPeerLogsScreen> createState() =>
      _PersistentPeerLogsScreenState();
}

class _PersistentPeerLogsScreenState extends State<PersistentPeerLogsScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late AdminApiService _adminApi;
  bool _isDarkMode = true;
  bool _isLoading = true;
  String? _error;

  DateTime _selectedLogDate = DateTime.now();
  DateTime _rangeStartDate = DateTime.now().subtract(const Duration(days: 6));
  DateTime _rangeEndDate = DateTime.now();

  PersistentActivePeersResponse _activePeers = PersistentActivePeersResponse(
    count: 0,
    peers: const [],
  );
  PersistentPeerLogsResponse _todayLogs = PersistentPeerLogsResponse(
    count: 0,
    logs: const [],
  );
  PersistentPeerLogsResponse _rangeLogs = PersistentPeerLogsResponse(
    count: 0,
    logs: const [],
  );
  PersistentPeerStatsResponse _rangeStats = PersistentPeerStatsResponse(
    startDate: '',
    endDate: '',
    totalPeers: 0,
    totalConnections: 0,
    totalBytesTransferred: 0,
    totalChunksShared: 0,
    averageSessionDuration: 0,
  );

  @override
  void initState() {
    super.initState();
    _initializeApi();
  }

  Future<void> _initializeApi() async {
    try {
      final apiUrl = await Env.getApiUrl();
      final dio = Dio(
        BaseOptions(
          baseUrl: apiUrl,
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );
      final authService = context.read<AuthService>();
      _adminApi = AdminApiService(dio, authService);
      await _loadData();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _loadData() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait<dynamic>([
        _adminApi.getPersistentActivePeers(),
        _adminApi.getPersistentPeerLogs(date: _selectedLogDate),
        _adminApi.getPersistentPeerLogsRange(
          startDate: _rangeStartDate,
          endDate: _rangeEndDate,
        ),
        _adminApi.getPersistentPeerStats(
          startDate: _rangeStartDate,
          endDate: _rangeEndDate,
        ),
      ]);

      if (!mounted) return;

      setState(() {
        _activePeers = results[0] as PersistentActivePeersResponse;
        _todayLogs = results[1] as PersistentPeerLogsResponse;
        _rangeLogs = results[2] as PersistentPeerLogsResponse;
        _rangeStats = results[3] as PersistentPeerStatsResponse;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _pickLogDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedLogDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
    );

    if (picked == null || !mounted) return;

    setState(() {
      _selectedLogDate = picked;
    });
    await _loadData();
  }

  Future<void> _pickRangeStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _rangeStartDate,
      firstDate: DateTime(2024),
      lastDate: _rangeEndDate,
    );

    if (picked == null || !mounted) return;

    setState(() {
      _rangeStartDate = picked;
    });
    await _loadData();
  }

  Future<void> _pickRangeEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _rangeEndDate,
      firstDate: _rangeStartDate,
      lastDate: DateTime.now(),
    );

    if (picked == null || !mounted) return;

    setState(() {
      _rangeEndDate = picked;
    });
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: _isDarkMode ? AppTheme.backgroundColor : Colors.white,
      drawer: AdminNavigationDrawer(currentRoute: AppRouter.persistentPeerLogs),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopHeader(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTitle(),
                      const SizedBox(height: 24),
                      if (_error != null) _buildErrorBanner(),
                      _buildStatsOverview(),
                      const SizedBox(height: 24),
                      _buildRangeSection(),
                      const SizedBox(height: 24),
                      _buildActivePeersSection(),
                      const SizedBox(height: 24),
                      _buildTodayLogsSection(),
                    ],
                  ),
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
              'Persistent Peer Logs',
              style: TextStyle(
                color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            onPressed: _loadData,
            icon: Icon(
              Icons.refresh,
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            ),
            tooltip: 'Refresh',
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _isDarkMode = !_isDarkMode;
              });
            },
            icon: Icon(
              _isDarkMode ? Icons.light_mode : Icons.dark_mode,
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            ),
            tooltip: 'Toggle theme',
          ),
        ],
      ),
    );
  }

  Widget _buildTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Persistent Peer Log Viewer',
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Inspect active peers, selected-day logs, and date-range storage stats.',
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.errorColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.errorColor.withValues(alpha: 0.3)),
      ),
      child: Text(_error!, style: const TextStyle(color: AppTheme.errorColor)),
    );
  }

  Widget _buildStatsOverview() {
    final cards = [
      _MetricCardData(
        title: 'Active Peers',
        value: _activePeers.count.toString(),
        subtitle: 'Currently tracked in memory',
        icon: Icons.people_outline,
      ),
      _MetricCardData(
        title: 'Range Connections',
        value: _rangeStats.totalConnections.toString(),
        subtitle: '${_rangeLogs.count} stored log entries',
        icon: Icons.link,
      ),
      _MetricCardData(
        title: 'Range Bytes',
        value: _rangeStats.totalBytesTransferredFormatted,
        subtitle: 'Transferred in selected range',
        icon: Icons.data_usage,
      ),
      _MetricCardData(
        title: 'Chunks Shared',
        value: _rangeStats.totalChunksShared.toString(),
        subtitle: 'Range aggregate',
        icon: Icons.hub,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = constraints.maxWidth > 900;
        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: cards
              .map(
                (card) => SizedBox(
                  width: twoColumns
                      ? (constraints.maxWidth - 16) / 2
                      : constraints.maxWidth,
                  child: _buildMetricCard(card),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _buildMetricCard(_MetricCardData card) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.backgroundColor : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.warningColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(card.icon, color: AppTheme.warningColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  card.title,
                  style: TextStyle(
                    color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextPrimary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  card.value,
                  style: TextStyle(
                    color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  card.subtitle,
                  style: TextStyle(
                    color: _isDarkMode ? AppTheme.textTertiary : AppTheme.lightTextSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRangeSection() {
    return _buildSectionCard(
      title: 'Date-Range Stats',
      action: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _buildDateChip(
            label: 'Start',
            value: _formatDate(_rangeStartDate),
            onTap: _pickRangeStartDate,
          ),
          _buildDateChip(
            label: 'End',
            value: _formatDate(_rangeEndDate),
            onTap: _pickRangeEndDate,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildSmallStatTile(
                  'Unique Peers',
                  _rangeStats.totalPeers.toString(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildSmallStatTile(
                  'Avg Session',
                  '${_rangeStats.averageSessionDuration.toStringAsFixed(1)} min',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildSmallStatTile(
                  'Range Logs',
                  _rangeLogs.count.toString(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildSmallStatTile(
                  'Selected Range',
                  '${_rangeStats.startDate} to ${_rangeStats.endDate}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActivePeersSection() {
    return _buildSectionCard(
      title: 'Active Peers',
      subtitle: '${_activePeers.count} currently active peer sessions',
      child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _activePeers.peers.isEmpty
          ? _buildEmptyState('No active peers are currently tracked.')
          : Column(
              children: _activePeers.peers
                  .map((peer) => _buildPeerTile(peer, showStatus: true))
                  .toList(),
            ),
    );
  }

  Widget _buildTodayLogsSection() {
    return _buildSectionCard(
      title: 'Selected Day Logs',
      subtitle:
          '${_todayLogs.count} stored entries for ${_todayLogs.date ?? _formatDate(_selectedLogDate)}',
      action: _buildDateChip(
        label: 'Date',
        value: _formatDate(_selectedLogDate),
        onTap: _pickLogDate,
      ),
      child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _todayLogs.logs.isEmpty
          ? _buildEmptyState('No logs exist for the selected date yet.')
          : Column(
              children: _todayLogs.logs
                  .map((peer) => _buildPeerTile(peer, showStatus: false))
                  .toList(),
            ),
    );
  }

  Widget _buildPeerTile(
    PersistentPeerLogEntry peer, {
    required bool showStatus,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.backgroundColor : AppTheme.lightSurfaceVariant,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isDarkMode ? AppTheme.surfaceVariant : AppTheme.lightBorderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  peer.userName.isEmpty ? peer.peerId : peer.userName,
                  style: TextStyle(
                    color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              if (showStatus)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _statusColor(peer.status).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    peer.status,
                    style: TextStyle(
                      color: _statusColor(peer.status),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _buildMetaText('Peer', peer.peerId),
              _buildMetaText('User', peer.userId),
              _buildMetaText(
                'IP',
                peer.ipAddress.isEmpty ? 'Unknown' : peer.ipAddress,
              ),
              _buildMetaText(
                'Video',
                peer.videoId.isEmpty ? 'N/A' : peer.videoId,
              ),
              _buildMetaText('Room', peer.roomId.isEmpty ? 'N/A' : peer.roomId),
              _buildMetaText('Connected', _formatDateTime(peer.connectedAt)),
              if (peer.disconnectedAt != null)
                _buildMetaText(
                  'Disconnected',
                  _formatDateTime(peer.disconnectedAt!),
                ),
              _buildMetaText('Bytes', peer.bytesTransferredFormatted),
              _buildMetaText(
                'Chunks',
                '${peer.chunksShared} shared / ${peer.chunksReceived} received',
              ),
              _buildMetaText('Transfers', peer.transfers.length.toString()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetaText(String label, String value) {
    return RichText(
      text: TextSpan(
        style: TextStyle(
          color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextPrimary,
          fontSize: 12,
        ),
        children: [
          TextSpan(
            text: '$label: ',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          TextSpan(text: value),
        ],
      ),
    );
  }

  Widget _buildSmallStatTile(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.backgroundColor : AppTheme.lightSurfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    String? subtitle,
    Widget? action,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.backgroundColor : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isDarkMode ? AppTheme.surfaceVariant : AppTheme.lightBorderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: _isDarkMode
                              ? AppTheme.textSecondary
                              : AppTheme.lightTextSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (action != null) const SizedBox(width: 12),
              if (action != null) action,
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildDateChip({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: _isDarkMode ? AppTheme.backgroundColor : AppTheme.lightBorderLight,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightBorderColor,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.calendar_month,
              size: 16,
              color: AppTheme.warningColor,
            ),
            const SizedBox(width: 6),
            Text(
              '$label: $value',
              style: TextStyle(
                color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.backgroundColor : AppTheme.lightSurfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  String _formatDateTime(DateTime dateTime) {
    final month = dateTime.month.toString().padLeft(2, '0');
    final day = dateTime.day.toString().padLeft(2, '0');
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '${dateTime.year}-$month-$day $hour:$minute';
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return AppTheme.successLight;
      case 'disconnected':
        return AppTheme.warningColor;
      default:
        return AppTheme.primaryColor;
    }
  }
}

class _MetricCardData {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;

  const _MetricCardData({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
  });
}
