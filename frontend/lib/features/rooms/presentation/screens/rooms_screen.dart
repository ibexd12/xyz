import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../models/room_model.dart';
import '../services/room_api_service.dart';
import '../services/api_service.dart';
import 'create_room_screen.dart';
import 'room_detail_screen.dart';
import 'join_room_screen.dart';

class RoomsScreenImpl extends StatefulWidget {
  const RoomsScreenImpl({Key? key}) : super(key: key);

  @override
  State<RoomsScreenImpl> createState() => _RoomsScreenImplState();
}

class _RoomsScreenImplState extends State<RoomsScreenImpl> {
  final RoomApiService _roomApiService = RoomApiService();
  List<ActiveRoom> _activeRooms = [];
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadActiveRooms();
  }

  Future<void> _loadActiveRooms() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Only load PUBLIC rooms - private rooms require invite code
      final rooms = await _roomApiService.getPublicRooms();
      if (!mounted) return;
      setState(() {
        _activeRooms = rooms;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load rooms';
        _isLoading = false;
      });
    }
  }

  Future<void> _joinRoom(ActiveRoom room) async {
    final result = await _roomApiService.joinRoom(roomId: room.id);
    if (result != null && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => RoomDetailScreen(room: result),
        ),
      ).then((_) => _loadActiveRooms());
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to join room')),
        );
      }
    }
  }

  Future<void> _navigateToCreateRoom() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateRoomScreen(),
      ),
    );
    
    if (result != null) {
      _loadActiveRooms();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Watch Together'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: AppTheme.backgroundColor,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          // Join Private Room button
          IconButton(
            icon: const Icon(Icons.vpn_key),
            tooltip: 'Join Private Room',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const JoinRoomScreen(),
                ),
              ).then((_) => _loadActiveRooms());
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadActiveRooms,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(_error!, style: const TextStyle(color: AppTheme.textSecondary)),
                        const SizedBox(height: 16),
                        ClayButton(
                          text: 'Retry',
                          onPressed: _loadActiveRooms,
                          fullWidth: false,
                          height: 44,
                        ),
                      ],
                    ),
                  )
                : _activeRooms.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.groups_outlined,
                              size: 100,
                              color: AppTheme.textSecondary,
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'No public rooms available',
                              style: TextStyle(
                                fontSize: 18,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Create a public room to watch with everyone!',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppTheme.textTertiary,
                              ),
                            ),
                            const SizedBox(height: 24),
                            // Join Private Room button
                            ClayButton.outline(
                              text: 'Join Private Room',
                              icon: const Icon(Icons.vpn_key, size: 18),
                              fullWidth: false,
                              height: 44,
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const JoinRoomScreen(),
                                  ),
                                ).then((_) => _loadActiveRooms());
                              },
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _activeRooms.length,
                        itemBuilder: (context, index) {
                          final room = _activeRooms[index];
                          return _buildRoomCard(room);
                        },
                      ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 60),
        child: ClayButton(
          text: 'Create Room',
          icon: const Icon(Icons.add, size: 20, color: Colors.white),
          onPressed: _navigateToCreateRoom,
          fullWidth: false,
          height: 48,
          borderRadius: 24,
        ),
      ),
    );
  }

  Widget _buildRoomCard(ActiveRoom room) {
    final isFull = room.currentMembers >= room.maxMembers;

    return GestureDetector(
      onTap: isFull ? null : () => _joinRoom(room),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),
        decoration: AppTheme.neu.cardDecoration(borderRadius: 16),
        child: Row(
            children: [
              // Thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  '${ApiService.baseUrl}${room.thumbnailUrl}',
                  width: 120,
                  height: 90,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 120,
                      height: 90,
                      decoration: AppTheme.neu.deep(borderRadius: 8),
                      child: const Icon(Icons.videocam, size: 40, color: AppTheme.textTertiary),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              // Room info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      room.videoTitle,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.person_outline,
                          size: 16,
                          color: AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          room.hostUserName,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Icon(
                          Icons.people_outline,
                          size: 16,
                          color: isFull ? AppTheme.errorColor : AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${room.currentMembers}/${room.maxMembers}',
                          style: TextStyle(
                            fontSize: 12,
                            color: isFull ? AppTheme.errorColor : AppTheme.textSecondary,
                            fontWeight:
                                isFull ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Show PUBLIC badge for public rooms (no invite code needed)
                    const NeuBadge(
                      text: 'PUBLIC',
                      color: AppTheme.accentColor,
                    ),
                  ],
                ),
              ),
              // Join indicator
              if (!isFull)
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: AppTheme.textTertiary,
                )
              else
                const NeuBadge(
                  text: 'FULL',
                  color: AppTheme.errorColor,
                ),
            ],
          ),
        ),
    );
  }
}
