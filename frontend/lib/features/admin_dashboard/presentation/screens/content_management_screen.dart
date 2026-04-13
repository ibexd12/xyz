import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:dio/dio.dart';
// ignore: unused_import
import 'package:intl/intl.dart';
import '../../../../core/widgets/admin_navigation_drawer.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../services/admin_api_service.dart';
import '../../../../services/auth_service.dart';
import '../../../../core/auth/env.dart';
import '../../data/models/content_item.dart';
import '../../data/models/content_stats.dart';
import 'upload_video_screen_with_progress.dart';

class ContentManagementScreen extends StatefulWidget {
  const ContentManagementScreen({super.key});

  @override
  State<ContentManagementScreen> createState() =>
      _ContentManagementScreenState();
}

class _ContentManagementScreenState extends State<ContentManagementScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isDarkMode = true;
  String _selectedStatus = 'All';
  String _selectedCategory = 'All';

  // API Service
  late AdminApiService _adminApi;

  // Real data from database
  List<ContentItem> _contentItems = [];
  int _currentPage = 1;
  // ignore: unused_field
  bool _isLoading = false;
  // ignore: unused_field
  bool _isLoadingStats = false;
  // ignore: unused_field
  ContentStats? _contentStats;

  @override
  void initState() {
    super.initState();
    _initializeApi();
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

      // Load initial data
      await Future.wait([_loadContent(), _loadContentStats()]);
    } catch (e) {
      // Debug print removed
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

  Future<void> _loadContent() async {
    if (!mounted) return;

    setState(() => _isLoading = true);

    try {
      // Debug print removed

      final response = await _adminApi.getContent(
        page: _currentPage,
        pageSize: 20,
        status: _getStatusFilter(),
      );

      // Debug print removed
      // Debug print removed

      if (mounted) {
        setState(() {
          _contentItems = response.content;
          // _totalPages = response.totalPages; // Unused field
          // _totalContent = response.total; // Unused field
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
            content: Text('Error loading content: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _loadContentStats() async {
    if (!mounted) return;

    setState(() => _isLoadingStats = true);

    try {
      final stats = await _adminApi.getContentStats();

      if (mounted) {
        setState(() {
          _contentStats = stats;
          _isLoadingStats = false;
        });
      }
    } catch (e) {
      // Debug print removed
      if (mounted) {
        setState(() => _isLoadingStats = false);
      }
    }
  }

  String? _getStatusFilter() {
    if (_selectedStatus == 'All') return null;
    // Map display status to backend status
    switch (_selectedStatus) {
      case 'Pending':
        return 'Pending';
      case 'Approved':
        return 'Approved';
      case 'Rejected':
        return 'Rejected';
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: _isDarkMode ? AppTheme.backgroundColor : Colors.white,
      drawer: AdminNavigationDrawer(currentRoute: AppRouter.contentManagement),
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
                    _buildDashboardTitle(),
                    const SizedBox(height: 24),
                    _buildFiltersSection(),
                    const SizedBox(height: 24),
                    _buildContentSection(),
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
                  hintText: 'Search content...',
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

  Widget _buildDashboardTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Content Management',
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Manage video content, uploads, and streaming library',
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildFiltersSection() {
    return Container(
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
        children: [
          Text(
            'Filters & Actions',
            style: TextStyle(
              color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildDropdown(
                  'Category',
                  _selectedCategory,
                  ['All', 'Movies', 'Series', 'Documentaries'],
                  (value) => setState(() => _selectedCategory = value ?? 'All'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildDropdown(
                  'Status',
                  _selectedStatus,
                  ['All', 'Active', 'Inactive', 'Pending'],
                  (value) => setState(() => _selectedStatus = value ?? 'All'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => UploadVideoScreenWithProgress(),
                  ),
                );
                await _loadContent();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(
                  0xFF6B73FF,
                ), // Default theme primary color
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Content', style: TextStyle(fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown(
    String label,
    String value,
    List<String> items,
    Function(String?) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: _isDarkMode ? AppTheme.cardColor : AppTheme.lightCardColor,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: _isDarkMode ? AppTheme.borderLight : AppTheme.lightBorderColor,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              style: TextStyle(
                color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                fontSize: 12,
              ),
              dropdownColor: _isDarkMode
                  ? AppTheme.cardColor
                  : Colors.white,
              items: items.map((String item) {
                return DropdownMenuItem<String>(value: item, child: Text(item));
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContentSection() {
    final filteredItems = _contentItems.where((item) {
      final matchesCategory =
          _selectedCategory == 'All' || item.fileType == _selectedCategory;
      final statusString = item.status == 0 ? 'Pending' : item.status == 1 ? 'Approved' : 'Rejected';
      final matchesStatus =
          _selectedStatus == 'All' || statusString == _selectedStatus;
      return matchesCategory && matchesStatus;
    }).toList();

    return Container(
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
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Content Library',
                style: TextStyle(
                  color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${filteredItems.length} items',
                style: TextStyle(
                  color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filteredItems.length,
            itemBuilder: (context, index) =>
                _buildContentListItem(filteredItems[index], index),
          ),
        ],
      ),
    );
  }

  Widget _buildContentListItem(ContentItem item, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _isDarkMode ? AppTheme.surfaceVariant : AppTheme.lightBackgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _isDarkMode ? AppTheme.borderLight : AppTheme.lightBorderColor,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 45,
            decoration: BoxDecoration(
              color: _isDarkMode ? AppTheme.borderLight : AppTheme.lightBorderColor,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              _getContentIcon(item.fileType ?? 'video'),
              color: _isDarkMode ? AppTheme.textTertiary : AppTheme.lightTextSecondary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.fileType ?? "Video"} • ${(item.fileSize / 1024 / 1024).toStringAsFixed(1)} MB • ${item.views} views',
                  style: TextStyle(
                    color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: item.status == 1
                  ? AppTheme.successColor.withValues(
                      alpha: 0.1,
                    ) // Green for approved
                  : item.status == 0
                      ? AppTheme.warningColor.withValues(alpha: 0.1) // Orange for pending
                      : AppTheme.errorColor.withValues(alpha: 0.1), // Red for rejected
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              item.status == 1 ? 'Approved' : item.status == 0 ? 'Pending' : 'Rejected',
              style: TextStyle(
                color: item.status == 1
                    ? AppTheme.successColor // Green for approved
                    : item.status == 0
                        ? AppTheme.warningColor // Orange for pending
                        : AppTheme.errorColor, // Red for rejected
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            onSelected: (value) => _handleContentAction(value, item),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
              const PopupMenuItem(
                value: 'toggle_status',
                child: Text('Toggle Status'),
              ),
            ],
            child: Icon(
              Icons.more_vert,
              color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
              size: 16,
            ),
          ),
        ],
      ),
    );
  }

  IconData _getContentIcon(String category) {
    switch (category.toLowerCase()) {
      case 'movie':
        return Icons.movie;
      case 'series':
        return Icons.tv;
      case 'documentary':
        return Icons.description;
      default:
        return Icons.video_library;
    }
  }

  void _handleContentAction(String action, ContentItem item) {
    switch (action) {
      case 'edit':
        _editContent(item);
        break;
      case 'delete':
        _deleteContent(item);
        break;
      case 'toggle_status':
        _toggleStatus(item);
        break;
    }
  }

  void _editContent(ContentItem item) {
    // Show edit dialog
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Edit functionality for "${item.title}"'),
        backgroundColor: AppTheme.primaryColor, // Primary theme color
      ),
    );
  }

  void _deleteContent(ContentItem item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
        title: Text(
          'Delete Content',
          style: TextStyle(color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary),
        ),
        content: Text(
          'Are you sure you want to delete "${item.title}"?',
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor, // Red from theme
            ),
            onPressed: () {
              setState(() {
                _contentItems.removeWhere((content) => content.id == item.id);
              });
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Content deleted successfully'),
                  backgroundColor: AppTheme.errorColor, // Red from theme
                ),
              );
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _toggleStatus(ContentItem item) {
    setState(() {
      final index = _contentItems.indexWhere(
        (content) => content.id == item.id,
      );
      if (index != -1) {
        final newStatus = item.status == 1 ? 0 : 1; // Toggle between approved (1) and pending (0)
        _contentItems[index] = ContentItem(
          id: item.id,
          title: item.title,
          description: item.description,
          uploaderId: item.uploaderId,
          uploaderName: item.uploaderName,
          status: newStatus,
          views: item.views,
          likes: item.likes,
          createdAt: item.createdAt,
          approvedAt: newStatus == 1 ? DateTime.now() : null,
          thumbnailUrl: item.thumbnailUrl,
          fileUrl: item.fileUrl,
          fileSize: item.fileSize,
          fileType: item.fileType,
        );
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          item.status == 1
              ? 'Content status changed to pending'
              : 'Content approved successfully',
        ),
        backgroundColor: AppTheme.successColor, // Green from theme
      ),
    );
  }

  void _showAddContentDialog() { // ignore: unused_element
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
        title: Text(
          'Add New Content',
          style: TextStyle(color: _isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary),
        ),
        content: Text(
          'Add content functionality would be implemented here.',
          style: TextStyle(
            color: _isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Add content functionality coming soon'),
                  backgroundColor: AppTheme.primaryColor, // Primary theme color
                ),
              );
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
