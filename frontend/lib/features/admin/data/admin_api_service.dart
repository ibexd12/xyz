import 'dart:convert';

import 'package:dio/dio.dart';
import '../../admin_dashboard/data/models/user_list_response.dart';
import '../../admin_dashboard/data/models/analytics_overview.dart';
import '../../admin_dashboard/data/models/content_list_response.dart';
import '../../admin_dashboard/data/models/report_list_response.dart';
import '../../admin_dashboard/data/models/system_logs_response.dart';
import '../../admin_dashboard/data/models/peer_logs_response.dart';
import '../../admin_dashboard/data/models/persistent_peer_logs_response.dart';
import '../../admin_dashboard/data/models/campus_list_response.dart';
import '../../admin_dashboard/data/models/user_stats.dart';
import '../../admin_dashboard/data/models/content_stats.dart';
import '../../admin_dashboard/data/models/report_stats.dart';
import '../../admin_dashboard/data/models/trending_content_response.dart';
import '../../admin_dashboard/data/models/user_growth_response.dart';
import '../../admin_dashboard/data/models/admin_user.dart';
import '../../admin_dashboard/data/models/content_item.dart';
import '../../admin_dashboard/data/models/report_item.dart';
import '../../admin_dashboard/data/models/campus_item.dart';
import '../../authentication/auth/data/datasources/auth_service.dart';

/// Admin API Service - Handles all admin-related API calls
/// Requires admin role and valid JWT token
class AdminApiService {
  final Dio _dio;
  final AuthService _authService;

  AdminApiService(this._dio, this._authService);

  /// Get authentication headers with Bearer token
  Future<Options> _getAuthHeaders() async {
    final token = await _authService.getAccessToken();
    if (token == null) {
      throw Exception('No access token found. Please login again.');
    }
    return Options(
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );
  }

  // ==================== USER MANAGEMENT ====================

  /// Get all users with pagination, search, and role filter
  ///
  /// Parameters:
  /// - [page]: Page number (default: 1)
  /// - [pageSize]: Number of users per page (default: 20)
  /// - [search]: Search by name or email
  /// - [role]: Filter by role (1=User, 2=Admin)
  Future<UserListResponse> getUsers({
    int page = 1,
    int pageSize = 20,
    String? search,
    int? role,
  }) async {
    try {
      // Debug print removed

      final options = await _getAuthHeaders();
      // Debug print removed

      final response = await _dio.get(
        '/admin/users',
        queryParameters: {
          'page': page,
          'pageSize': pageSize,
          if (search != null && search.isNotEmpty) 'search': search,
          if (role != null) 'role': role,
        },
        options: options,
      );

      // Debug print removed
      // Debug print removed
      // Debug print removed
      // Debug print removed

      // Extract the nested 'data' field from the ApiResponse wrapper
      final responseData = response.data['data'] as Map<String, dynamic>;
      return UserListResponse.fromJson(responseData);
    } catch (e) {
      // Debug print removed
      // Debug print removed
      // Debug print removed
      // Debug print removed

      if (e is DioException) {
        // Debug print removed
        // Debug print removed
        // Debug print removed
        // Debug print removed
        // Debug print removed
      }

      throw _handleError(e, 'Failed to fetch users');
    }
  }

  /// Get specific user by ID
  Future<AdminUser> getUserById(String userId) async {
    try {
      final response = await _dio.get(
        '/admin/users/$userId',
        options: await _getAuthHeaders(),
      );
      return AdminUser.fromJson(response.data);
    } catch (e) {
      throw _handleError(e, 'Failed to fetch user details');
    }
  }

  /// Ban/deactivate a user
  Future<void> banUser(String userId) async {
    try {
      await _dio.put(
        '/admin/users/$userId/ban',
        options: await _getAuthHeaders(),
      );
    } catch (e) {
      throw _handleError(e, 'Failed to ban user');
    }
  }

  /// Unban/activate a user
  Future<void> unbanUser(String userId) async {
    try {
      await _dio.put(
        '/admin/users/$userId/unban',
        options: await _getAuthHeaders(),
      );
    } catch (e) {
      throw _handleError(e, 'Failed to unban user');
    }
  }

  /// Delete a user permanently
  Future<void> deleteUser(String userId) async {
    try {
      await _dio.delete(
        '/admin/users/$userId',
        options: await _getAuthHeaders(),
      );
    } catch (e) {
      throw _handleError(e, 'Failed to delete user');
    }
  }

  /// Create a new user (admin only)
  Future<AdminUser> createUser({
    required String email,
    required String fullName,
    required String password,
    required int role, // 1 = User, 2 = Admin
  }) async {
    try {
      final response = await _dio.post(
        '/admin/users',
        data: {
          'email': email,
          'fullName': fullName,
          'password': password,
          'role': role,
        },
        options: await _getAuthHeaders(),
      );
      return AdminUser.fromJson(response.data['user']);
    } catch (e) {
      throw _handleError(e, 'Failed to create user');
    }
  }

  /// Get user statistics
  Future<UserStats> getUserStats() async {
    try {
      final response = await _dio.get(
        '/admin/users/stats',
        options: await _getAuthHeaders(),
      );
      // Extract the nested 'data' field from the ApiResponse wrapper
      final responseData = response.data['data'] as Map<String, dynamic>;
      return UserStats.fromJson(responseData);
    } catch (e) {
      throw _handleError(e, 'Failed to fetch user stats');
    }
  }

  // ==================== ANALYTICS ====================

  /// Get analytics overview for dashboard
  Future<AnalyticsOverview> getAnalyticsOverview() async {
    try {
      final response = await _dio.get(
        '/admin/analytics/overview',
        options: await _getAuthHeaders(),
      );

      // Debug print removed

      // Extract the nested 'data' field from the ApiResponse wrapper
      if (response.data['data'] == null) {
        throw Exception('Analytics data is null. Response: ${response.data}');
      }

      final responseData = response.data['data'] as Map<String, dynamic>;
      return AnalyticsOverview.fromJson(responseData);
    } catch (e) {
      // Debug print removed
      throw _handleError(e, 'Failed to fetch analytics overview');
    }
  }

  /// Get trending content
  ///
  /// Parameters:
  /// - [limit]: Number of trending items to return (default: 10)
  Future<TrendingContentResponse> getTrendingContent({int limit = 10}) async {
    try {
      final response = await _dio.get(
        '/admin/analytics/trending',
        queryParameters: {'limit': limit},
        options: await _getAuthHeaders(),
      );
      final responseData = response.data['data'] as Map<String, dynamic>;
      return TrendingContentResponse.fromJson(responseData);
    } catch (e) {
      throw _handleError(e, 'Failed to fetch trending content');
    }
  }

  /// Get user growth statistics
  ///
  /// Parameters:
  /// - [days]: Number of days to fetch (default: 30)
  Future<UserGrowthResponse> getUserGrowth({int days = 30}) async {
    try {
      final response = await _dio.get(
        '/admin/analytics/user-growth',
        queryParameters: {'days': days},
        options: await _getAuthHeaders(),
      );
      final responseData = response.data['data'] as Map<String, dynamic>;
      return UserGrowthResponse.fromJson(responseData);
    } catch (e) {
      throw _handleError(e, 'Failed to fetch user growth data');
    }
  }

  /// Get campus trend analytics (hourly breakdown for latest 24h)
  Future<List<Map<String, dynamic>>> getCampusTrendAnalytics({
    required String campus,
  }) async {
    try {
      final response = await _dio.get(
        '/CampusTrend/analytics',
        queryParameters: {'campus': campus},
        options: await _getAuthHeaders(),
      );

      final raw = response.data;
      if (raw is List) {
        return raw
            .map((item) => _normalizeJson(item))
            .toList(growable: false);
      }

      if (raw is Map<String, dynamic> && raw['data'] is List) {
        return (raw['data'] as List)
            .map((item) => _normalizeJson(item))
            .toList(growable: false);
      }

      return const <Map<String, dynamic>>[];
    } catch (e) {
      throw _handleError(e, 'Failed to fetch campus trend analytics');
    }
  }

  /// Get aggregate campus trend statistics
  Future<Map<String, dynamic>> getCampusTrendStats({
    required String campus,
  }) async {
    try {
      final response = await _dio.get(
        '/CampusTrend/stats',
        queryParameters: {'campus': campus},
        options: await _getAuthHeaders(),
      );

      return _normalizeJson(response.data);
    } catch (e) {
      throw _handleError(e, 'Failed to fetch campus trend stats');
    }
  }

  /// Get campus trending videos used by admin trend monitoring
  Future<Map<String, dynamic>> getCampusTrendingVideos({
    required String campus,
    int limit = 10,
  }) async {
    try {
      final response = await _dio.get(
        '/CampusTrend/trending-campus',
        queryParameters: {'campus': campus, 'limit': limit},
        options: await _getAuthHeaders(),
      );

      return _normalizeJson(response.data);
    } catch (e) {
      throw _handleError(e, 'Failed to fetch campus trending videos');
    }
  }

  /// Get content statistics
  Future<ContentStats> getContentStats() async {
    try {
      final response = await _dio.get(
        '/admin/analytics/content-stats',
        options: await _getAuthHeaders(),
      );
      final data = response.data['data'] as Map<String, dynamic>;
      final totalVideos =
          (data['TotalVideos'] ?? data['totalVideos'] ?? data['total'])
              as int? ??
          0;
      final totalViews =
          (data['TotalViews'] ?? data['totalViews']) as int? ?? 0;
      final totalLikes =
          (data['TotalLikes'] ?? data['totalLikes']) as int? ?? 0;
      final avgViews = data['averageViewsPerContent'] is num
          ? (data['averageViewsPerContent'] as num).toDouble()
          : (totalVideos > 0 ? totalViews / totalVideos : 0.0);
      final avgLikes = data['averageLikesPerContent'] is num
          ? (data['averageLikesPerContent'] as num).toDouble()
          : (totalVideos > 0 ? totalLikes / totalVideos : 0.0);
      return ContentStats(
        totalContent: totalVideos,
        pendingContent: 0,
        approvedContent: 0,
        rejectedContent: 0,
        totalViews: totalViews,
        totalLikes: totalLikes,
        averageViewsPerContent: avgViews,
        averageLikesPerContent: avgLikes,
      );
    } catch (e) {
      throw _handleError(e, 'Failed to fetch content stats');
    }
  }

  // ==================== CONTENT MANAGEMENT ====================

  /// Get all content with pagination and filters
  ///
  /// Parameters:
  /// - [status]: Filter by status (pending, approved, rejected)
  /// - [page]: Page number (default: 1)
  /// - [pageSize]: Number of items per page (default: 20)
  /// - [search]: Search by title
  Future<ContentListResponse> getContent({
    String? status,
    int page = 1,
    int pageSize = 20,
    String? search,
  }) async {
    try {
      final response = await _dio.get(
        '/admin/content',
        queryParameters: {
          if (status != null) 'status': status,
          'page': page,
          'pageSize': pageSize,
          if (search != null && search.isNotEmpty) 'search': search,
        },
        options: await _getAuthHeaders(),
      );
      final wrapper = response.data;
      final data = wrapper is Map<String, dynamic> && wrapper['data'] != null
          ? wrapper['data'] as Map<String, dynamic>
          : wrapper as Map<String, dynamic>;

      final items =
          (data['Items'] ?? data['items'] ?? data['content'])
              as List<dynamic>? ??
          const [];
      final total =
          (data['TotalCount'] ?? data['total'] ?? items.length) as int;
      final currentPage = (data['Page'] ?? data['page'] ?? page) as int;
      final size = (data['PageSize'] ?? data['pageSize'] ?? pageSize) as int;
      final pages =
          (data['TotalPages'] ??
                  data['totalPages'] ??
                  ((total + size - 1) ~/ size))
              as int;

      return ContentListResponse(
        content: items
            .map((item) => ContentItem.fromJson(item as Map<String, dynamic>))
            .toList(),
        total: total,
        page: currentPage,
        pageSize: size,
        totalPages: pages,
      );
    } catch (e) {
      throw _handleError(e, 'Failed to fetch content');
    }
  }

  /// Get specific content by ID
  Future<ContentItem> getContentById(String contentId) async {
    try {
      final response = await _dio.get(
        '/admin/content/$contentId',
        options: await _getAuthHeaders(),
      );
      return ContentItem.fromJson(response.data);
    } catch (e) {
      throw _handleError(e, 'Failed to fetch content details');
    }
  }

  /// Approve content
  Future<void> approveContent(String contentId) async {
    try {
      await _dio.post(
        '/admin/content/$contentId/approve',
        options: await _getAuthHeaders(),
      );
    } catch (e) {
      throw _handleError(e, 'Failed to approve content');
    }
  }

  /// Reject content with reason
  Future<void> rejectContent(String contentId, String reason) async {
    try {
      await _dio.post(
        '/admin/content/$contentId/reject',
        data: {'reason': reason},
        options: await _getAuthHeaders(),
      );
    } catch (e) {
      throw _handleError(e, 'Failed to reject content');
    }
  }

  /// Delete content
  Future<void> deleteContent(String contentId) async {
    try {
      await _dio.delete(
        '/admin/content/$contentId',
        options: await _getAuthHeaders(),
      );
    } catch (e) {
      throw _handleError(e, 'Failed to delete content');
    }
  }

  // ==================== REPORTS MANAGEMENT ====================

  /// Get all reports with filters
  ///
  /// Parameters:
  /// - [status]: Filter by status (pending, resolved, dismissed)
  /// - [type]: Filter by type (content, user, system)
  /// - [page]: Page number (default: 1)
  /// - [pageSize]: Number of items per page (default: 20)
  Future<ReportListResponse> getReports({
    String? status,
    String? type,
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final response = await _dio.get(
        '/admin/reports',
        queryParameters: {
          if (status != null) 'status': status,
          if (type != null) 'type': type,
          'page': page,
          'pageSize': pageSize,
        },
        options: await _getAuthHeaders(),
      );
      return ReportListResponse.fromJson(response.data);
    } catch (e) {
      throw _handleError(e, 'Failed to fetch reports');
    }
  }

  /// Get specific report by ID
  Future<ReportItem> getReportById(String reportId) async {
    try {
      final response = await _dio.get(
        '/admin/reports/$reportId',
        options: await _getAuthHeaders(),
      );
      return ReportItem.fromJson(response.data);
    } catch (e) {
      throw _handleError(e, 'Failed to fetch report details');
    }
  }

  /// Resolve a report
  Future<void> resolveReport(
    String reportId, {
    String? action,
    String? notes,
  }) async {
    try {
      await _dio.post(
        '/admin/reports/$reportId/resolve',
        data: {
          if (action != null) 'action': action,
          if (notes != null) 'notes': notes,
        },
        options: await _getAuthHeaders(),
      );
    } catch (e) {
      throw _handleError(e, 'Failed to resolve report');
    }
  }

  /// Dismiss a report
  Future<void> dismissReport(String reportId) async {
    try {
      await _dio.post(
        '/admin/reports/$reportId/dismiss',
        options: await _getAuthHeaders(),
      );
    } catch (e) {
      throw _handleError(e, 'Failed to dismiss report');
    }
  }

  /// Get report statistics
  Future<ReportStats> getReportStats() async {
    try {
      final response = await _dio.get(
        '/admin/reports/stats',
        options: await _getAuthHeaders(),
      );
      return ReportStats.fromJson(response.data);
    } catch (e) {
      throw _handleError(e, 'Failed to fetch report stats');
    }
  }

  // ==================== LOGS & AUDITING ====================

  /// Get system logs
  ///
  /// Parameters:
  /// - [level]: Filter by log level (info, warning, error, critical)
  /// - [category]: Filter by category (auth, content, system)
  /// - [date]: Filter by date
  /// - [page]: Page number (default: 1)
  /// - [pageSize]: Number of items per page (default: 50)
  Future<SystemLogsResponse> getSystemLogs({
    String? level,
    String? category,
    DateTime? date,
    int page = 1,
    int pageSize = 50,
  }) async {
    try {
      final response = await _dio.get(
        '/admin/logs/system',
        queryParameters: {
          if (level != null) 'level': level,
          if (category != null) 'category': category,
          if (date != null) 'date': date.toIso8601String(),
          'page': page,
          'pageSize': pageSize,
        },
        options: await _getAuthHeaders(),
      );
      return SystemLogsResponse.fromJson(response.data);
    } catch (e) {
      throw _handleError(e, 'Failed to fetch system logs');
    }
  }

  /// Get peer network logs
  ///
  /// Parameters:
  /// - [status]: Filter by status (active, inactive, disconnected)
  /// - [page]: Page number (default: 1)
  /// - [pageSize]: Number of items per page (default: 50)
  Future<PeerLogsResponse> getPeerLogs({
    String? status,
    int page = 1,
    int pageSize = 50,
  }) async {
    try {
      final response = await _dio.get(
        '/admin/logs/peers',
        queryParameters: {
          if (status != null) 'status': status,
          'page': page,
          'pageSize': pageSize,
        },
        options: await _getAuthHeaders(),
      );
      return PeerLogsResponse.fromJson(response.data);
    } catch (e) {
      throw _handleError(e, 'Failed to fetch peer logs');
    }
  }

  Future<PersistentActivePeersResponse> getPersistentActivePeers() async {
    try {
      final response = await _dio.get(
        '/peerlog/persistent/active',
        options: await _getAuthHeaders(),
      );
      return PersistentActivePeersResponse.fromJson(
        _normalizeJson(response.data),
      );
    } catch (e) {
      throw _handleError(e, 'Failed to fetch persistent active peers');
    }
  }

  Future<PersistentPeerLogsResponse> getPersistentPeerLogs({
    DateTime? date,
  }) async {
    try {
      final response = await _dio.get(
        '/peerlog/persistent/logs',
        queryParameters: {if (date != null) 'date': date.toIso8601String()},
        options: await _getAuthHeaders(),
      );
      return PersistentPeerLogsResponse.fromJson(_normalizeJson(response.data));
    } catch (e) {
      throw _handleError(e, 'Failed to fetch persistent peer logs');
    }
  }

  Future<PersistentPeerLogsResponse> getPersistentPeerLogsRange({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final response = await _dio.get(
        '/peerlog/persistent/logs/range',
        queryParameters: {
          'startDate': startDate.toIso8601String(),
          'endDate': endDate.toIso8601String(),
        },
        options: await _getAuthHeaders(),
      );
      return PersistentPeerLogsResponse.fromJson(_normalizeJson(response.data));
    } catch (e) {
      throw _handleError(e, 'Failed to fetch persistent peer logs range');
    }
  }

  Future<PersistentPeerStatsResponse> getPersistentPeerStats({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final response = await _dio.get(
        '/peerlog/persistent/stats',
        queryParameters: {
          if (startDate != null) 'startDate': startDate.toIso8601String(),
          if (endDate != null) 'endDate': endDate.toIso8601String(),
        },
        options: await _getAuthHeaders(),
      );
      return PersistentPeerStatsResponse.fromJson(
        _normalizeJson(response.data),
      );
    } catch (e) {
      throw _handleError(e, 'Failed to fetch persistent peer stats');
    }
  }

  /// Get user activity logs
  Future<SystemLogsResponse> getUserActivityLogs({
    String? userId,
    DateTime? date,
    int page = 1,
    int pageSize = 50,
  }) async {
    try {
      final response = await _dio.get(
        '/admin/logs/user-activity',
        queryParameters: {
          if (userId != null) 'userId': userId,
          if (date != null) 'date': date.toIso8601String(),
          'page': page,
          'pageSize': pageSize,
        },
        options: await _getAuthHeaders(),
      );
      return SystemLogsResponse.fromJson(response.data);
    } catch (e) {
      throw _handleError(e, 'Failed to fetch user activity logs');
    }
  }

  /// Export logs
  Future<String> exportLogs({String format = 'csv'}) async {
    try {
      final response = await _dio.get(
        '/admin/logs/export',
        queryParameters: {'format': format},
        options: await _getAuthHeaders(),
      );
      return response.data;
    } catch (e) {
      throw _handleError(e, 'Failed to export logs');
    }
  }

  // ==================== CAMPUS MANAGEMENT ====================

  /// Get all campuses
  Future<CampusListResponse> getCampuses() async {
    try {
      final response = await _dio.get(
        '/admin/campus',
        options: await _getAuthHeaders(),
      );
      return CampusListResponse.fromJson(response.data);
    } catch (e) {
      throw _handleError(e, 'Failed to fetch campuses');
    }
  }

  /// Get specific campus by ID
  Future<CampusItem> getCampusById(String campusId) async {
    try {
      final response = await _dio.get(
        '/admin/campus/$campusId',
        options: await _getAuthHeaders(),
      );
      return CampusItem.fromJson(response.data);
    } catch (e) {
      throw _handleError(e, 'Failed to fetch campus details');
    }
  }

  /// Add new campus
  Future<CampusItem> addCampus({
    required String name,
    required String location,
    String? description,
  }) async {
    try {
      final response = await _dio.post(
        '/admin/campus',
        data: {
          'name': name,
          'location': location,
          if (description != null) 'description': description,
        },
        options: await _getAuthHeaders(),
      );
      return CampusItem.fromJson(response.data);
    } catch (e) {
      throw _handleError(e, 'Failed to add campus');
    }
  }

  /// Update campus
  Future<CampusItem> updateCampus({
    required String campusId,
    required String name,
    required String location,
    String? description,
  }) async {
    try {
      final response = await _dio.put(
        '/admin/campus/$campusId',
        data: {
          'name': name,
          'location': location,
          if (description != null) 'description': description,
        },
        options: await _getAuthHeaders(),
      );
      return CampusItem.fromJson(response.data);
    } catch (e) {
      throw _handleError(e, 'Failed to update campus');
    }
  }

  /// Delete campus
  Future<void> deleteCampus(String campusId) async {
    try {
      await _dio.delete(
        '/admin/campus/$campusId',
        options: await _getAuthHeaders(),
      );
    } catch (e) {
      throw _handleError(e, 'Failed to delete campus');
    }
  }

  // ==================== ERROR HANDLING ====================

  Map<String, dynamic> _normalizeJson(dynamic data) {
    if (data is Map<String, dynamic>) {
      return data;
    }

    if (data is Map) {
      return data.map((key, value) => MapEntry(key.toString(), value));
    }

    if (data is String) {
      final decoded = jsonDecode(data);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return decoded.map((key, value) => MapEntry(key.toString(), value));
      }
    }

    return <String, dynamic>{};
  }

  /// Handle API errors and return user-friendly messages
  Exception _handleError(dynamic error, String defaultMessage) {
    if (error is DioException) {
      // Log detailed error info for debugging
      // Debug print removed
      // Debug print removed
      // Debug print removed
      // Debug print removed
      // Debug print removed

      if (error.response?.statusCode == 401) {
        return Exception('Unauthorized. Please login again.');
      } else if (error.response?.statusCode == 403) {
        return Exception('Access denied. Admin privileges required.');
      } else if (error.response?.statusCode == 404) {
        return Exception(
          'Resource not found. URL: ${error.requestOptions.uri}',
        );
      } else if (error.response?.data != null) {
        final message =
            error.response?.data['message'] ??
            error.response?.data['error'] ??
            defaultMessage;
        return Exception(message);
      } else if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return Exception('Connection timeout. Check if backend is running.');
      } else if (error.type == DioExceptionType.connectionError) {
        return Exception(
          'Cannot connect to server. Check API URL and network.',
        );
      }
    }
    return Exception('$defaultMessage: ${error.toString()}');
  }
}
