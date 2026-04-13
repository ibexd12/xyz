import 'user_dashboard_screen.dart';
import 'offline_video_player_screen.dart';
import '../../data/services/offline_media_service.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

// Simple Dashboard Top Bar Widget
class DashboardTopBar extends StatelessWidget {
  final String title;
  final bool showBackButton;
  const DashboardTopBar({
    super.key,
    required this.title,
    this.showBackButton = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        border: Border(
          bottom: BorderSide(
            color: AppTheme.borderColor,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          if (showBackButton)
            IconButton(
              icon: Icon(Icons.arrow_back, color: AppTheme.textPrimary, size: 20),
              onPressed: () {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const UserDashboardScreen(),
                    ),
                    (route) => false,
                  );
                }
              },
            ),
          if (showBackButton) const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class DownloadsScreen extends StatelessWidget {
  final bool showAppBar;
  const DownloadsScreen({super.key, this.showAppBar = false});

  @override
  Widget build(BuildContext context) {
    // Offline items are loaded dynamically below

    // Dummy data for demonstration
    final double usedStorage = 0.0;
    final double totalStorage = 50.0;

    
    return Container(
      color: AppTheme.backgroundColor,
      child: Column(
        children: [
          if (showAppBar)
            const DashboardTopBar(title: 'Downloads')
          else
            // Simple header for when used in PageView
            Container(
              height: 60,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                border: Border(
                  bottom: BorderSide(
                    color: AppTheme.borderColor,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    'Downloads',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: FutureBuilder<List<ConnectivityResult>>(
              future: Connectivity().checkConnectivity(),
              builder: (context, snapshot) {
                bool isOnline = true;
                if (snapshot.hasData) {
                  isOnline = snapshot.data != null && 
                      snapshot.data!.isNotEmpty && 
                      snapshot.data![0] != ConnectivityResult.none;
                }
                return FutureBuilder<List<dynamic>>( 
                  future: _loadOfflineItems(),
                  builder: (context, offlineSnapshot) {
                    final items = offlineSnapshot.data ?? const [];
                    final used = items.fold<int>(0, (acc, e) => acc + (e['fileSizeBytes'] as int));
                    final usedGb = used / (1024 * 1024 * 1024);
                    return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    // Storage Used Bar (without Manage Storage button)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: AppTheme.neu.cardDecoration(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Storage Used',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Stack(
                            children: [
                              Container(
                                height: 8,
                                decoration: AppTheme.neu.pressed(borderRadius: 6),
                              ),
                              Container(
                                height: 8,
                                width: 200 * (usedStorage / totalStorage),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${usedGb.toStringAsFixed(1)} GB of ${totalStorage.toStringAsFixed(1)} GB used',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${items.length} items downloaded',
                            style: TextStyle(
                              color: AppTheme.textTertiary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                    // Online/Offline Bar
                    OnlineStatusBar(isOnline: isOnline),

                    const SizedBox(height: 24),
                    // Downloaded Content List
                    Text(
                      'Your Downloads',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (items.isEmpty)
                      Text('No downloads yet', style: TextStyle(color: AppTheme.textTertiary))
                    else
                      ...items.map((item) => _buildDownloadItem(item as Map<String, dynamic>, context)).toList(),
                  ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDownloadItem(Map<String, dynamic> item, BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AppTheme.neu.smallCard(borderRadius: 14),
      child: ListTile(
        leading: Container(
          width: 56,
          height: 56,
          decoration: AppTheme.neu.deep(borderRadius: 8),
          clipBehavior: Clip.antiAlias,
          child: CachedNetworkImage(
            imageUrl: (item['thumbnailUrl'] ?? '').toString(),
            width: 56,
            height: 56,
            fit: BoxFit.cover,
            placeholder: (context, url) => const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppTheme.primaryColor,
                ),
                strokeWidth: 2,
              ),
            ),
            errorWidget: (context, url, error) => const Icon(
              Icons.play_circle_fill,
              color: AppTheme.primaryColor,
              size: 30,
            ),
          ),
        ),
        title: Text(
          (item['title'] ?? '').toString(),
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          _formatSize(item['fileSizeBytes'] as int),
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: AppTheme.neu.pressed(borderRadius: 8),
              child: IconButton(
                icon: Icon(
                  Icons.play_arrow,
                  color: AppTheme.textPrimary,
                  size: 18,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => OfflineVideoPlayerScreen(
                        videoId: (item['id'] ?? '').toString(),
                        title: (item['title'] ?? '').toString(),
                        localPath: (item['localPath'] ?? '').toString(),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 36,
              height: 36,
              decoration: AppTheme.neu.pressed(borderRadius: 8),
              child: PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert,
                  color: AppTheme.textPrimary,
                  size: 18,
                ),
                color: AppTheme.surfaceColor,
                onSelected: (String result) {
                  switch (result) {
                    case 'play':
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => OfflineVideoPlayerScreen(
                            videoId: (item['id'] ?? '').toString(),
                            title: (item['title'] ?? '').toString(),
                            localPath: (item['localPath'] ?? '').toString(),
                          ),
                        ),
                      );
                      break;
                    case 'info':
                      _showFileInfo(context, item);
                      break;
                    case 'share':
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Sharing ${(item['title'] ?? '').toString()}'),
                          backgroundColor: AppTheme.primaryColor,
                        ),
                      );
                      break;
                    case 'delete':
                      _showDeleteConfirmation(context, item);
                      break;
                  }
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'play',
                    child: Row(
                      children: [
                        Icon(Icons.play_arrow, 
                            color: AppTheme.textPrimary, 
                            size: 18),
                        const SizedBox(width: 8),
                        Text('Play', 
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                            )),
                      ],
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'info',
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, 
                            color: AppTheme.textPrimary, 
                            size: 18),
                        const SizedBox(width: 8),
                        Text('File Info', 
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                            )),
                      ],
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'share',
                    child: Row(
                      children: [
                        Icon(Icons.share, 
                            color: AppTheme.textPrimary, 
                            size: 18),
                        const SizedBox(width: 8),
                        Text('Share', 
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                            )),
                      ],
                    ),
                  ),
                  PopupMenuDivider(),
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, 
                            color: AppTheme.errorColor, 
                            size: 18),
                        const SizedBox(width: 8),
                        Text('Delete', 
                            style: TextStyle(
                              color: AppTheme.errorColor,
                            )),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFileInfo(BuildContext context, Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          title: Text(
            'File Information',
            style: TextStyle(
              color: AppTheme.textPrimary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Title: ${(item['title'] ?? '').toString()}',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Size: ${_formatSize(item['fileSizeBytes'] as int)}',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Downloaded: ${DateTime.tryParse((item['createdAt'] ?? '').toString()) ?? DateTime.now()}',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Close',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showDeleteConfirmation(BuildContext context, Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          title: Text(
            'Delete File',
            style: TextStyle(
              color: AppTheme.textPrimary,
            ),
          ),
          content: Text(
            'Are you sure you want to delete "${(item['title'] ?? '').toString()}"? This action cannot be undone.',
            style: TextStyle(
              color: AppTheme.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                OfflineMediaService().delete((item['id'] ?? '').toString());
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Deleted ${(item['title'] ?? '').toString()}'),
                    backgroundColor: AppTheme.errorColor,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }
}

Future<List<dynamic>> _loadOfflineItems() async {
  final service = await Future.value(OfflineItemsProxy.instance);
  return service.list();
}

class OfflineItemsProxy {
  OfflineItemsProxy._();
  static final OfflineItemsProxy instance = OfflineItemsProxy._();
  final _svc = OfflineMediaService();
  Future<List<dynamic>> list() async {
    final items = await _svc.list();
    return items.map((e) => e.toJson()).toList();
  }
}

String _formatSize(int bytes) {
  if (bytes <= 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB'];
  int i = 0;
  double size = bytes.toDouble();
  while (size >= 1024 && i < units.length - 1) {
    size /= 1024;
    i++;
  }
  return '${size.toStringAsFixed(1)} ${units[i]}';
}

// OnlineStatusBar widget for online/offline status
class OnlineStatusBar extends StatelessWidget {
  final bool isOnline;
  const OnlineStatusBar({super.key, required this.isOnline});

  @override
  Widget build(BuildContext context) {
    final IconData icon = isOnline ? Icons.wifi : Icons.wifi_off;
    final Color iconColor = isOnline ? AppTheme.successColor : AppTheme.errorColor;
    final String statusText = isOnline
        ? 'You are online'
        : 'You are offline. Only downloaded content is available.';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      margin: const EdgeInsets.only(top: 8),
      decoration: AppTheme.neu.smallCard(borderRadius: 12),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              statusText,
              style: TextStyle(
                color: AppTheme.textPrimary, 
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
