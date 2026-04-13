import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'dart:async';
import '../../../rooms/data/datasources/hls_api_service.dart';

/// Admin screen for HLS transcoding management
class HLSManagementScreen extends StatefulWidget {
  const HLSManagementScreen({Key? key}) : super(key: key);

  @override
  State<HLSManagementScreen> createState() => _HLSManagementScreenState();
}

class _HLSManagementScreenState extends State<HLSManagementScreen>
    with SingleTickerProviderStateMixin {
  late HLSApiService _hlsService;
  late TabController _tabController;
  Timer? _refreshTimer;

  // Queue stats
  Map<String, dynamic>? _queueStats;
  bool _loadingQueue = false;

  // Disk space
  Map<String, dynamic>? _diskSpace;
  bool _loadingDisk = false;

  // Cleanup result
  Map<String, dynamic>? _cleanupResult;
  bool _isCleaningUp = false;

  @override
  void initState() {
    super.initState();
    _hlsService = HLSApiService(baseUrl: 'http://192.168.18.60:5209');
    _tabController = TabController(length: 3, vsync: this);

    _loadData();

    // Auto-refresh every 10 seconds
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) _loadData();
    });
  }

  Future<void> _loadData() async {
    await Future.wait([
      _loadQueueStats(),
      _loadDiskSpace(),
    ]);
  }

  Future<void> _loadQueueStats() async {
    if (_loadingQueue) return;

    setState(() => _loadingQueue = true);

    try {
      // TODO: Get admin token from auth service
      final token = 'admin-token-here';
      final stats = await _hlsService.getQueueStats(token);

      if (mounted) {
        setState(() {
          _queueStats = stats;
          _loadingQueue = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingQueue = false);
        _showError('Failed to load queue stats: $e');
      }
    }
  }

  Future<void> _loadDiskSpace() async {
    if (_loadingDisk) return;

    setState(() => _loadingDisk = true);

    try {
      final token = 'admin-token-here';
      final disk = await _hlsService.getDiskSpaceInfo(token);

      if (mounted) {
        setState(() {
          _diskSpace = disk;
          _loadingDisk = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingDisk = false);
        _showError('Failed to load disk space: $e');
      }
    }
  }

  Future<void> _runCleanup() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Run Cleanup'),
        content: const Text(
          'This will delete HLS files for videos that no longer exist in the database. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Run Cleanup'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isCleaningUp = true);

    try {
      final token = 'admin-token-here';
      final result = await _hlsService.cleanupOrphanedFiles(token);

      if (mounted) {
        setState(() {
          _cleanupResult = result;
          _isCleaningUp = false;
        });

        _showSuccess(
          'Cleanup complete: ${result['deletedDirectories']} directories deleted, '
          '${result['freedSpaceMB']} MB freed',
        );

        // Refresh disk space
        await _loadDiskSpace();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCleaningUp = false);
        _showError('Cleanup failed: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('HLS Management'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.queue), text: 'Queue'),
            Tab(icon: Icon(Icons.storage), text: 'Storage'),
            Tab(icon: Icon(Icons.settings), text: 'Maintenance'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildQueueTab(),
          _buildStorageTab(),
          _buildMaintenanceTab(),
        ],
      ),
    );
  }

  Widget _buildQueueTab() {
    if (_loadingQueue && _queueStats == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_queueStats == null) {
      return const Center(child: Text('Failed to load queue stats'));
    }

    final queueLength = _queueStats!['queueLength'] ?? 0;
    final pendingCount = _queueStats!['pendingJobsCount'] ?? 0;
    final inProgressCount = _queueStats!['inProgressJobsCount'] ?? 0;
    final pendingJobs = _queueStats!['pendingJobs'] as List? ?? [];
    final inProgressJobs = _queueStats!['inProgressJobs'] as List? ?? [];

    return RefreshIndicator(
      onRefresh: _loadQueueStats,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Summary cards
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Queue Length',
                  queueLength.toString(),
                  Icons.queue_music,
                  AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'In Progress',
                  inProgressCount.toString(),
                  Icons.play_circle,
                  AppTheme.successColor,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // In Progress Jobs
          if (inProgressJobs.isNotEmpty) ...[
            const Text(
              'Currently Processing',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...inProgressJobs.map((job) => _buildInProgressJobCard(job)).toList(),
            const SizedBox(height: 24),
          ],

          // Pending Jobs
          if (pendingJobs.isNotEmpty) ...[
            Text(
              'Pending Jobs ($pendingCount)',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...pendingJobs.map((job) => _buildPendingJobCard(job)).toList(),
          ],

          if (pendingJobs.isEmpty && inProgressJobs.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.check_circle, size: 64, color: AppTheme.successColor),
                    SizedBox(height: 16),
                    Text(
                      'No jobs in queue',
                      style: TextStyle(fontSize: 18),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStorageTab() {
    if (_loadingDisk && _diskSpace == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_diskSpace == null) {
      return const Center(child: Text('Failed to load disk space'));
    }

    final totalGB = _diskSpace!['totalGB'] ?? 0.0;
    final availableGB = _diskSpace!['availableGB'] ?? 0.0;
    final usedGB = _diskSpace!['usedGB'] ?? 0.0;
    final hlsGB = _diskSpace!['hlsDirectorySizeGB'] ?? 0.0;
    final percentUsed = _diskSpace!['percentUsed'] ?? 0.0;
    final isLowSpace = _diskSpace!['isLowSpace'] ?? false;

    return RefreshIndicator(
      onRefresh: _loadDiskSpace,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Disk usage card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.storage,
                        color: isLowSpace ? AppTheme.errorColor : AppTheme.primaryColor,
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Disk Usage',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      if (isLowSpace) ...[
                        const SizedBox(width: 12),
                        const Chip(
                          label: Text('LOW SPACE'),
                          backgroundColor: AppTheme.errorColor,
                          labelStyle: TextStyle(color: Colors.white),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Progress bar
                  LinearProgressIndicator(
                    value: percentUsed / 100,
                    minHeight: 12,
                    backgroundColor: AppTheme.lightBorderColor,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isLowSpace ? AppTheme.errorColor : AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${percentUsed.toStringAsFixed(1)}% used',
                    style: TextStyle(
                      color: AppTheme.lightTextSecondary,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Stats
                  _buildStorageStat('Total Space', '${totalGB.toStringAsFixed(2)} GB'),
                  _buildStorageStat('Used Space', '${usedGB.toStringAsFixed(2)} GB'),
                  _buildStorageStat('Available Space', '${availableGB.toStringAsFixed(2)} GB'),
                  _buildStorageStat('HLS Directory', '${hlsGB.toStringAsFixed(2)} GB'),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Cleanup result
          if (_cleanupResult != null) ...[
            Card(
              color: AppTheme.successLight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.check_circle, color: AppTheme.successColor),
                        SizedBox(width: 12),
                        Text(
                          'Last Cleanup Result',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('Deleted: ${_cleanupResult!['deletedDirectories']} directories'),
                    Text('Freed: ${_cleanupResult!['freedSpaceMB']} MB'),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMaintenanceTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.cleaning_services, color: AppTheme.primaryColor),
            title: const Text('Clean Up Orphaned Files'),
            subtitle: const Text('Remove HLS files for deleted videos'),
            trailing: _isCleaningUp
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.arrow_forward),
            onTap: _isCleaningUp ? null : _runCleanup,
          ),
        ),

        const SizedBox(height: 16),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'System Information',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                _buildInfoRow('Auto-refresh', 'Every 10 seconds'),
                _buildInfoRow('Backend URL', 'http://192.168.18.60:5209'),
                _buildInfoRow('HLS Output', '/wwwroot/hls/'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.lightTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInProgressJobCard(Map<String, dynamic> job) {
    final videoId = job['videoId'] ?? '';
    final progress = job['progress'] ?? 0;
    final startedAt = job['startedAt'] != null
        ? DateTime.parse(job['startedAt'])
        : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.play_circle, color: AppTheme.successColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Video: ${videoId.substring(0, 8)}...',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '$progress%',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.successColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: progress / 100,
              backgroundColor: AppTheme.lightBorderColor,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.successColor),
            ),
            if (startedAt != null) ...[
              const SizedBox(height: 8),
              Text(
                'Started: ${_formatTime(startedAt)}',
                style: TextStyle(fontSize: 12, color: AppTheme.lightTextSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPendingJobCard(Map<String, dynamic> job) {
    final videoId = job['videoId'] ?? '';
    final queuedAt = job['queuedAt'] != null
        ? DateTime.parse(job['queuedAt'])
        : null;
    final retryCount = job['retryCount'] ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const Icon(Icons.schedule, color: AppTheme.warningColor),
        title: Text('Video: ${videoId.substring(0, 8)}...'),
        subtitle: queuedAt != null
            ? Text('Queued: ${_formatTime(queuedAt)}')
            : null,
        trailing: retryCount > 0
            ? Chip(
                label: Text('Retry $retryCount'),
                backgroundColor: AppTheme.warningLight,
              )
            : null,
      ),
    );
  }

  Widget _buildStorageStat(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16)),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inMinutes < 1) {
      return 'Just now';
    } else if (diff.inHours < 1) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inDays < 1) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _tabController.dispose();
    _hlsService.dispose();
    super.dispose();
  }
}
