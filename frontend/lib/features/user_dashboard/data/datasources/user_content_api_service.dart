import 'package:dio/dio.dart';
import 'dart:convert';
import '../models/home_content_model.dart';
import '../models/trending_content_model.dart';
import '../models/continue_watching_model.dart';
import '../../../../../services/auth_service.dart';

/// User Content API Service - Handles user-side content API calls
/// Manages trending content, continue watching, and watch progress
class UserContentApiService {
  final Dio _dio;
  final AuthService _authService;

  UserContentApiService(this._dio, this._authService);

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

  // ==================== HOME CONTENT ====================

  /// Get home content including continue watching and trending
  ///
  /// Returns both continue watching list and trending content
  /// Requires authentication
  Future<HomeContentModel> getHomeContent() async {
    try {
      // Debug print removed

      final options = await _getAuthHeaders();
      final response = await _dio.get(
        '/api/UserContent/home',
        options: options,
      );

      // Debug print removed

      // Extract data from ApiResponse wrapper
      final data = response.data['data'] ?? response.data;

      // Data loaded successfully

      return HomeContentModel.fromJson(data);
    } catch (e) {
      if (e is DioException) {
        print('❌ Home content fetch failed: ${e.message}');
        print('❌ Status: ${e.response?.statusCode}');
        print('❌ Data: ${e.response?.data}');
      } else {
        print('❌ Home content fetch failed: $e');
        print('❌ Error Type: ${e.runtimeType}');
      }
      throw _handleError(e, 'Failed to fetch home content');
    }
  }

  // ==================== TRENDING CONTENT ====================

  /// Get trending content sorted by popularity
  ///
  /// Parameters:
  /// - [limit]: Number of videos to return (default: 10)
  ///
  /// Public endpoint, no authentication required
  Future<List<TrendingContentModel>> getTrendingContent({
    int limit = 10,
  }) async {
    try {
      // Debug print removed

      final response = await _dio.get(
        '/api/UserContent/trending',
        queryParameters: {'limit': limit},
      );

      // Debug print removed

      // Extract data from ApiResponse wrapper
      final data = response.data['data'] ?? response.data;

      if (data is List) {
        return data
            .map(
              (e) => TrendingContentModel.fromJson(e as Map<String, dynamic>),
            )
            .toList();
      }

      return [];
    } catch (e) {
      // Debug print removed
      if (e is DioException) {
        // Debug print removed
        // Debug print removed
      }
      throw _handleError(e, 'Failed to fetch trending content');
    }
  }

  Future<List<TrendingContentModel>> getAllVideos() async {
    try {
      final response = await _dio.get('/api/File');
      dynamic body = response.data;
      if (body is String && body.isNotEmpty) {
        try {
          body = json.decode(body);
        } catch (_) {}
      }
      dynamic data;
      if (body is Map && body.containsKey('data')) {
        data = body['data'];
      } else {
        data = body;
      }
      if (data is List) {
        final mapped = data.map((e) {
          return TrendingContentModel.fromJson(e as Map<String, dynamic>);
        }).where((t) => t.isShort == false && !t.genre.toLowerCase().contains('short')).toList();
        return mapped;
      }
      return [];
    } catch (e) {
      throw _handleError(e, 'Failed to fetch all videos');
    }
  }

  // ==================== CONTINUE WATCHING ====================

  /// Get user's continue watching list
  ///
  /// Returns videos that user has started but not completed (< 95% watched)
  /// Parameters:
  /// - [limit]: Number of videos to return (default: 10)
  ///
  /// Requires authentication
  Future<List<ContinueWatchingModel>> getContinueWatching({
    int limit = 10,
  }) async {
    try {
      // Debug print removed

      final options = await _getAuthHeaders();
      final response = await _dio.get(
        '/api/UserContent/continue-watching',
        queryParameters: {'limit': limit},
        options: options,
      );

      // Debug print removed

      // Extract data from ApiResponse wrapper
      final data = response.data['data'] ?? response.data;

      if (data is List) {
        return data
            .map(
              (e) => ContinueWatchingModel.fromJson(e as Map<String, dynamic>),
            )
            .toList();
      }

      return [];
    } catch (e) {
      // Debug print removed
      if (e is DioException) {
        // Debug print removed
        // Debug print removed
      }
      throw _handleError(e, 'Failed to fetch continue watching');
    }
  }

  // ==================== WATCH PROGRESS ====================

  /// Get watch history for a specific video
  ///
  /// Parameters:
  /// - [videoId]: The ID of the video
  ///
  /// Returns the watch history including watched duration and progress
  /// Requires authentication
  Future<Map<String, dynamic>?> getWatchHistory(String videoId) async {
    try {
      print('📊 Fetching watch history for video: $videoId');

      final options = await _getAuthHeaders();
      final response = await _dio.get(
        '/api/UserContent/watch-history/$videoId',
        options: options,
      );

      print('✅ Watch history response: ${response.statusCode}');

      // Extract data from ApiResponse wrapper
      final data = response.data['data'];
      
      if (data != null) {
        print('📊 Watch history found: ${data['watchedDuration']}s / ${data['totalDuration']}s');
        return data as Map<String, dynamic>;
      }

      print('⚠️ No watch history found for this video');
      return null;
    } catch (e) {
      print('❌ Failed to fetch watch history: $e');
      if (e is DioException) {
        print('❌ Status: ${e.response?.statusCode}');
        print('❌ Response: ${e.response?.data}');
      }
      // Don't throw error - return null if not found
      return null;
    }
  }

  /// Update watch progress for a video
  ///
  /// Parameters:
  /// - [videoId]: The ID of the video
  /// - [watchedDuration]: How many seconds the user has watched
  /// - [totalDuration]: Total duration of the video in seconds
  ///
  /// Automatically marks as completed if progress >= 95%
  /// Requires authentication
  Future<bool> updateWatchProgress({
    required String videoId,
    required int watchedDuration,
    required int totalDuration,
  }) async {
    try {
      // Debug print removed

      final options = await _getAuthHeaders();
      final response = await _dio.post(
        '/api/UserContent/watch-progress',
        data: {
          'videoId': videoId,
          'watchedDuration': watchedDuration,
          'totalDuration': totalDuration,
        },
        options: options,
      );

      // Debug print removed
      return response.statusCode == 200;
    } catch (e) {
      // Debug print removed
      if (e is DioException) {
        // Debug print removed
        // Debug print removed
      }
      // Don't throw error for watch progress - fail silently
      return false;
    }
  }

  // ==================== VIEW COUNT ====================

  /// Increment view count for a video
  ///
  /// Parameters:
  /// - [videoId]: The ID of the video
  ///
  /// Public endpoint, no authentication required
  Future<bool> incrementViewCount(String videoId) async {
    try {
      // Debug print removed

      final response = await _dio.post(
        '/api/videos/$videoId/increment-view',
      );
      return response.statusCode == 200;
    } catch (e) {
      // Debug print removed
      if (e is DioException) {
        // Debug print removed
        // Debug print removed
      }
      // Don't throw error for view count - fail silently
      return false;
    }
  }

  // ==================== SEARCH ====================

  /// Search for videos by title
  ///
  /// Parameters:
  /// - [query]: Search query string
  /// - [skip]: Number of results to skip (for pagination)
  /// - [take]: Number of results to return (default: 20)
  ///
  /// Public endpoint, no authentication required
  Future<List<Map<String, dynamic>>> searchVideos({
    required String query,
    int skip = 0,
    int take = 20,
  }) async {
    try {
      print('🔍 Searching videos: query="$query", skip=$skip, take=$take');

      final response = await _dio.get(
        '/api/file/search',
        queryParameters: {
          'query': query,
          'skip': skip,
          'take': take,
        },
      );

      print('✅ Search response: ${response.statusCode}');

      // Extract data from response
      final data = response.data['data'] ?? response.data;
      
      if (data is Map && data['items'] != null) {
        // Paginated response
        final items = data['items'] as List;
        print('📋 Found ${items.length} results');
        return items.map((e) => e as Map<String, dynamic>).toList();
      } else if (data is List) {
        // Direct list response
        print('📋 Found ${data.length} results');
        return data.map((e) => e as Map<String, dynamic>).toList();
      }

      print('⚠️ No results found');
      return [];
    } catch (e) {
      print('❌ Search failed: $e');
      if (e is DioException) {
        print('❌ Status: ${e.response?.statusCode}');
        print('❌ Response: ${e.response?.data}');
      }
      throw _handleError(e, 'Failed to search videos');
    }
  }

  // ==================== ERROR HANDLING ====================

  /// Handle API errors and convert to user-friendly messages
  Exception _handleError(dynamic error, String defaultMessage) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return Exception(
            'Connection timeout. Please check your internet connection.',
          );
        case DioExceptionType.badResponse:
          final statusCode = error.response?.statusCode;
          if (statusCode == 401) {
            return Exception('Unauthorized. Please login again.');
          } else if (statusCode == 403) {
            return Exception('Access forbidden.');
          } else if (statusCode == 404) {
            return Exception('Content not found.');
          } else if (statusCode == 500) {
            return Exception('Server error. Please try again later.');
          }
          final serverMsg = error.response?.data is Map ? error.response?.data['message'] : null;
          return Exception(serverMsg ?? defaultMessage);
        case DioExceptionType.cancel:
          return Exception('Request cancelled.');
        default:
          return Exception(
            'Network error. Please check your internet connection.',
          );
      }
    } else if (error is Exception) {
      // Pass through existing exceptions (like "No access token found")
      return error; 
    }
    return Exception('$defaultMessage: $error');
  }
}
