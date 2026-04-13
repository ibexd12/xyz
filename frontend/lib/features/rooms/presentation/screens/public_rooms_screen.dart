import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/room_model.dart';
import '../services/room_api_service.dart';
import '../services/api_service.dart';
import 'room_detail_screen.dart';

class PublicRoomsScreen extends StatefulWidget {
  const PublicRoomsScreen({Key? key}) : super(key: key);

  @override
  State<PublicRoomsScreen> createState() => _PublicRoomsScreenState();
}

class _PublicRoomsScreenState extends State<PublicRoomsScreen> {
  final RoomApiService _roomApiService = RoomApiService();
  List<ActiveRoom> _publicRooms = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPublicRooms();
  }

  Future<void> _loadPublicRooms() async {
    setState(() => _isLoading = true);
    try {
      final rooms = await _roomApiService.getPublicRooms();
      setState(() {
        _publicRooms = rooms;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading public rooms: $e')),
        );
      }
    }
  }

  Future<void> _joinPublicRoom(ActiveRoom activeRoom) async {
    try {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // Join room directly (no invite code needed for public rooms)
      final room = await _roomApiService.joinRoom(roomId: activeRoom.id);

      // Close loading dialog
      if (mounted) Navigator.pop(context);

      if (room != null && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RoomDetailScreen(room: room),
          ),
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to join room')),
          );
        }
      }
    } catch (e) {
      // Close loading dialog
      if (mounted) Navigator.pop(context);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error joining room: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Public Rooms'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPublicRooms,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _publicRooms.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.public_off,
                        size: 64,
                        color: AppTheme.textSecondary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No public rooms available',
                        style: TextStyle(
                          fontSize: 18,
                          color: AppTheme.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Create a public room to get started!',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppTheme.textTertiary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: _loadPublicRooms,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Refresh'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadPublicRooms,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _publicRooms.length,
                    itemBuilder: (context, index) {
                      final room = _publicRooms[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        elevation: 3,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: InkWell(
                          onTap: () => _joinPublicRoom(room),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                // Thumbnail
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    '${ApiService.baseUrl}${room.thumbnailUrl}',
                                    width: 100,
                                    height: 75,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      width: 100,
                                      height: 75,
                                      color: AppTheme.lightBorderColor,
                                      child: const Icon(Icons.videocam),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                
                                // Room Info
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // Room Name
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              room.name,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppTheme.successColor,
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.public,
                                                  size: 12,
                                                  color: Colors.white,
                                                ),
                                                SizedBox(width: 4),
                                                Text(
                                                  'PUBLIC',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      
                                      // Video Title
                                      Text(
                                        room.videoTitle,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: AppTheme.lightTextSecondary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 8),
                                      
                                      // Host and Members
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.person,
                                            size: 14,
                                            color: AppTheme.lightTextSecondary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            room.hostUserName,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.lightTextSecondary,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Icon(
                                            Icons.people,
                                            size: 14,
                                            color: AppTheme.lightTextSecondary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${room.currentMembers}/${room.maxMembers}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.lightTextSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                
                                // Join Button
                                const Icon(
                                  Icons.arrow_forward_ios,
                                  size: 16,
                                  color: AppTheme.textTertiary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
