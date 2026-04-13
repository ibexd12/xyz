import 'package:dio/dio.dart';
import '../models/trending_content_model.dart';
import '../../../../../services/auth_service.dart';

class ShortsApiService {
  final Dio _dio;
  final AuthService _authService;

  ShortsApiService(this._dio, this._authService);

  /// Get authentication headers with token
  Future<Options> _getAuthHeaders() async {
    // Debug print removed
    final token = await _authService.getAccessToken();

    if (token == null || token.isEmpty) {
      // Debug print removed
      throw Exception('No access token found. Please login again.');
    }

    // Debug print removed
    return Options(
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
  }

  /// Get shorts content
  Future<List<TrendingContentModel>> getShorts({int limit = 20}) async {
    try {
      // Debug print removed

      final response = await _dio.get(
        '/api/UserContent/shorts',
        queryParameters: {'limit': limit},
      );

      // Debug print removed

      // Extract data from ApiResponse wrapper
      final data = response.data['data'] ?? response.data;

      if (data is List) {
        return data.map((json) => TrendingContentModel.fromJson(json)).toList();
      }

      return [];
    } catch (e) {
      // Debug print removed
      if (e is DioException) {
        // Debug print removed
        // Debug print removed
      }
      rethrow;
    }
  }

  /// Increment view count for a short
  Future<void> incrementViewCount(String videoId) async {
    try {
      await _dio.post('/api/UserContent/increment-view/$videoId');
    } catch (e) {
      // Debug print removed
    }
  }

  /// Toggle like on a short (like/unlike)
  Future<int> toggleLike(String videoId) async {
    try {
      // Debug print removed

      final options = await _getAuthHeaders();
      final response = await _dio.post(
        '/api/UserContent/toggle-like/$videoId',
        options: options,
      );

      // Debug print removed
      // Debug print removed

      // Extract new like count from ApiResponse wrapper
      final data = response.data['data'] ?? 0;
      final likeCount = (data is int) ? data : 0;
      // Debug print removed
      return likeCount;
    } catch (e) {
      // Debug print removed
      if (e is DioException) {
        // Debug print removed
        // Debug print removed

        if (e.response?.statusCode == 401) {
          // Debug print removed
        }
      }
      rethrow;
    }
  }

  /// Add a comment to a short
  Future<void> addComment(String videoId, String text) async {
    try {
      // Debug print removed
      // Debug print removed

      final options = await _getAuthHeaders();
      await _dio.post(
        '/api/UserContent/comment',
        data: {'videoId': videoId, 'text': text},
        options: options,
      );

      // Debug print removed
      // Debug print removed
    } catch (e) {
      // Debug print removed
      if (e is DioException) {
        // Debug print removed
        // Debug print removed

        if (e.response?.statusCode == 401) {
          // Debug print removed
        }
      }
      rethrow;
    }
  }

  /// Get comments for a short
  Future<List<Map<String, dynamic>>> getComments(String videoId) async {
    try {
      // Debug print removed

      final options = await _getAuthHeaders();
      final response = await _dio.get(
        '/api/UserContent/comments/$videoId',
        options: options,
      );

      // Debug print removed
      // Debug print removed

      // Extract data from ApiResponse wrapper
      final data = response.data['data'] ?? response.data;

      if (data is List) {
        final comments = List<Map<String, dynamic>>.from(
          data.map((item) => Map<String, dynamic>.from(item as Map)),
        );
        // Debug print removed
        return comments;
      }

      // Debug print removed
      return [];
    } catch (e) {
      // Debug print removed
      if (e is DioException) {
        // Debug print removed
        // Debug print removed
      }
      return [];
    }
  }
}
