import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../rooms/data/models/hls_video_info.dart';
import '../../../rooms/data/datasources/hls_api_service.dart';

/// Widget to display HLS status for a video in admin list
class VideoHLSStatusCard extends StatefulWidget {
  final String videoId;
  final String videoTitle;
  final VoidCallback? onRetranscode;

  const VideoHLSStatusCard({
    Key? key,
    required this.videoId,
    required this.videoTitle,
    this.onRetranscode,
  }) : super(key: key);

  @override
  State<VideoHLSStatusCard> createState() => _VideoHLSStatusCardState();
}

class _VideoHLSStatusCardState extends State<VideoHLSStatusCard> {
  late HLSApiService _hlsService;
  HLSVideoInfo? _videoInfo;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _hlsService = HLSApiService(baseUrl: 'http://192.168.18.60:5209');
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final info = await _hlsService.getTranscodingStatus(widget.videoId);
      if (mounted) {
        setState(() {
          _videoInfo = info;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.videoTitle,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh, size: 20),
                  onPressed: _loadStatus,
                  tooltip: 'Refresh status',
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Status
            if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_error != null)
              Text(
                'Error: $_error',
                style: const TextStyle(color: AppTheme.errorColor),
              )
            else if (_videoInfo != null)
              _buildStatusContent(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusContent() {
    final info = _videoInfo!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Status badge
        Row(
          children: [
            _buildStatusBadge(info),
            const SizedBox(width: 12),
            if (info.isHLSEnabled)
              Chip(
                label: Text('${info.availableQualities.length} qualities'),
                backgroundColor: AppTheme.successLight,
                avatar: const Icon(Icons.high_quality, size: 16),
              ),
          ],
        ),

        const SizedBox(height: 12),

        // Progress bar (if transcoding)
        if (info.isTranscodingInProgress) ...[
          LinearProgressIndicator(
            value: info.transcodingProgress / 100,
            backgroundColor: AppTheme.lightBorderColor,
            valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
          ),
          const SizedBox(height: 8),
          Text(
            '${info.transcodingProgress}% complete',
            style: TextStyle(fontSize: 12, color: AppTheme.lightTextSecondary),
          ),
          const SizedBox(height: 12),
        ],

        // Quality list
        if (info.isHLSEnabled && info.availableQualities.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: info.availableQualities.map((quality) {
              return Chip(
                label: Text(
                  '${quality.resolution} • ${quality.displayBitrate}',
                  style: const TextStyle(fontSize: 12),
                ),
                backgroundColor: AppTheme.infoLight,
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
        ],

        // Storage info
        if (info.totalSizeBytes != null) ...[
          Row(
            children: [
              const Icon(Icons.storage, size: 16, color: AppTheme.textTertiary),
              const SizedBox(width: 8),
              Text(
                'Total size: ${_formatBytes(info.totalSizeBytes!)}',
                style: TextStyle(fontSize: 12, color: AppTheme.lightTextSecondary),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],

        // Actions
        Row(
          children: [
            if (info.isHLSEnabled)
              TextButton.icon(
                onPressed: () => _showQualityDetails(info),
                icon: const Icon(Icons.info_outline, size: 16),
                label: const Text('Details'),
              ),
            if (info.isTranscodingFailed || info.isHLSEnabled)
              TextButton.icon(
                onPressed: widget.onRetranscode,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Re-transcode'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusBadge(HLSVideoInfo info) {
    Color color;
    IconData icon;
    String text;

    if (info.isTranscodingComplete) {
      color = AppTheme.successColor;
      icon = Icons.check_circle;
      text = 'Completed';
    } else if (info.isTranscodingInProgress) {
      color = AppTheme.primaryColor;
      icon = Icons.hourglass_empty;
      text = 'In Progress';
    } else if (info.isTranscodingFailed) {
      color = AppTheme.errorColor;
      icon = Icons.error;
      text = 'Failed';
    } else {
      color = AppTheme.textTertiary;
      icon = Icons.pending;
      text = 'Not Started';
    }

    return Chip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(text),
      backgroundColor: color.withOpacity(0.1),
      labelStyle: TextStyle(color: color, fontWeight: FontWeight.bold),
    );
  }

  void _showQualityDetails(HLSVideoInfo info) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('HLS Quality Details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Video: ${info.title}'),
              const SizedBox(height: 16),
              const Text(
                'Available Qualities:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...info.availableQualities.map((quality) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        quality.resolution,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text('Bitrate: ${quality.displayBitrate}'),
                      Text('Size: ${quality.displaySize}'),
                      const Divider(),
                    ],
                  ),
                );
              }).toList(),
              if (info.totalSizeBytes != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Total HLS Size: ${_formatBytes(info.totalSizeBytes!)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(2)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  @override
  void dispose() {
    _hlsService.dispose();
    super.dispose();
  }
}
