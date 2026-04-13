import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'package:http/http.dart' as http;
// ignore: unused_import
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
// ignore: unused_import
import '../models/room_model.dart';
import '../services/room_api_service.dart';
import '../services/api_service.dart';
import 'room_detail_screen.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({Key? key}) : super(key: key);

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  final RoomApiService _roomApiService = RoomApiService();
  final TextEditingController _roomNameController = TextEditingController();
  String? _selectedVideoId;
  // ignore: unused_field
  String? _selectedVideoTitle;
  double _maxMembers = 10;
  bool _isLoading = false;
  bool _isLoadingVideos = true;
  List<Map<String, dynamic>> _availableVideos = [];
  String _roomType = 'private'; // 'public' or 'private'

  @override
  void initState() {
    super.initState();
    _loadVideos();
  }

  Future<void> _loadVideos() async {
    setState(() => _isLoadingVideos = true);
    
    try {
      const secureStorage = FlutterSecureStorage();
      final token = await secureStorage.read(key: 'access_token');
      
      final response = await http.get(
        Uri.parse('${ApiService.baseUrl}/api/UserContent/trending?limit=20'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      // Debug print removed
      // Debug print removed

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        // Handle both direct array and wrapped response
        final List<dynamic> videoList;
        if (data is List) {
          videoList = data;
        } else if (data['data'] != null) {
          videoList = data['data'] as List<dynamic>;
        } else if (data['result'] != null) {
          videoList = data['result'] as List<dynamic>;
        } else {
          videoList = [];
        }
        
        setState(() {
          _availableVideos = videoList
              .map((v) => {
                    'id': v['id'],
                    'title': v['title'] ?? 'Untitled',
                    'thumbnailUrl': v['thumbnailUrl'] ?? '',
                  })
              .toList();
          _isLoadingVideos = false;
        });
        
        // Debug print removed
      } else {
        // Debug print removed
        setState(() => _isLoadingVideos = false);
      }
    } catch (e) {
      // Debug print removed
      setState(() => _isLoadingVideos = false);
    }
  }

  Future<void> _createRoom() async {
    if (_roomNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a room name')),
      );
      return;
    }

    if (_selectedVideoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a video')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final room = await _roomApiService.createRoom(
        _roomNameController.text,
        _selectedVideoId!,
        _maxMembers.toInt(),
        roomType: _roomType,
      );

      if (room != null && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => RoomDetailScreen(room: room),
          ),
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to create room')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Watch Room'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Room Name
            TextField(
              controller: _roomNameController,
              decoration: InputDecoration(
                labelText: 'Room Name',
                hintText: 'e.g., Movie Night with Friends',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(Icons.meeting_room),
              ),
            ),
            const SizedBox(height: 24),

            // Room Type Toggle
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Room Type',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _roomType = 'private'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: _roomType == 'private'
                                    ? AppTheme.primaryColor
                                    : AppTheme.lightBorderColor,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.lock,
                                    color: _roomType == 'private'
                                        ? Colors.white
                                        : AppTheme.lightTextSecondary,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Private',
                                    style: TextStyle(
                                      color: _roomType == 'private'
                                          ? Colors.white
                                          : AppTheme.lightTextSecondary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Invite code required',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: _roomType == 'private'
                                          ? AppTheme.textSecondary
                                          : AppTheme.textTertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _roomType = 'public'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: _roomType == 'public'
                                    ? AppTheme.successColor
                                    : AppTheme.lightBorderColor,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.public,
                                    color: _roomType == 'public'
                                        ? Colors.white
                                        : AppTheme.lightTextSecondary,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Public',
                                    style: TextStyle(
                                      color: _roomType == 'public'
                                          ? Colors.white
                                          : AppTheme.lightTextSecondary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Anyone can join',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: _roomType == 'public'
                                          ? AppTheme.textSecondary
                                          : AppTheme.textTertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Max Members Slider
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Max Members',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${_maxMembers.toInt()} people',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _maxMembers,
                      min: 2,
                      max: 20,
                      divisions: 18,
                      label: _maxMembers.toInt().toString(),
                      onChanged: (value) {
                        setState(() => _maxMembers = value);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Video Selection
            const Text(
              'Select Video',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            _isLoadingVideos
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(),
                    ),
                  )
                : _availableVideos.isEmpty
                    ? Center(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.videocam_off,
                              size: 48,
                              color: AppTheme.textTertiary,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'No videos available',
                              style: TextStyle(color: AppTheme.textTertiary),
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton(
                              onPressed: _loadVideos,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : SizedBox(
                        height: 200,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _availableVideos.length,
                          itemBuilder: (context, index) {
                            final video = _availableVideos[index];
                            final isSelected = video['id'] == _selectedVideoId;
                            
                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedVideoId = video['id'];
                                  _selectedVideoTitle = video['title'];
                                });
                              },
                              child: Container(
                                width: 140,
                                margin: const EdgeInsets.only(right: 12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppTheme.primaryColor
                                        : Colors.transparent,
                                    width: 3,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.network(
                                        '${ApiService.baseUrl}${video['thumbnailUrl']}',
                                        height: 120,
                                        width: 140,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => Container(
                                          height: 120,
                                          color: AppTheme.lightBorderColor,
                                          child: const Icon(Icons.videocam),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(8),
                                      child: Text(
                                        video['title'],
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    if (isSelected)
                                      const Padding(
                                        padding: EdgeInsets.symmetric(horizontal: 8),
                                        child: Icon(
                                          Icons.check_circle,
                                          color: AppTheme.primaryColor,
                                          size: 20,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
            const SizedBox(height: 32),

            // Create Button
            ElevatedButton(
              onPressed: _isLoading ? null : _createRoom,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                      'Create Room',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _roomNameController.dispose();
    super.dispose();
  }
}
