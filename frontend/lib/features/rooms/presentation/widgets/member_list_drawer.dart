import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../services/room_hub_service.dart';
import '../services/room_api_service.dart';

class MemberListDrawer extends StatefulWidget {
  final String roomId;
  final bool isHost;

  const MemberListDrawer({
    Key? key,
    required this.roomId,
    required this.isHost,
  }) : super(key: key);

  @override
  State<MemberListDrawer> createState() => _MemberListDrawerState();
}

class _MemberListDrawerState extends State<MemberListDrawer> {
  final RoomHubService _hubService = RoomHubService();
  final RoomApiService _apiService = RoomApiService();
  
  List<Map<String, dynamic>> _members = [];
  bool _isLoading = true;
  StreamSubscription? _userJoinedSubscription;
  StreamSubscription? _userLeftSubscription;
  StreamSubscription? _memberRemovedSubscription;

  @override
  void initState() {
    super.initState();
    _loadMembers();
    _listenToMemberChanges();
  }

  Future<void> _loadMembers() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final members = await _hubService.getRoomMembers(widget.roomId);
    if (!mounted) return;
    setState(() {
      _members = members;
      _isLoading = false;
    });
  }

  void _listenToMemberChanges() {
    _userJoinedSubscription = _hubService.userJoined.listen((_) {
      _loadMembers();
    });

    _userLeftSubscription = _hubService.userLeft.listen((_) {
      _loadMembers();
    });

    _memberRemovedSubscription = _hubService.memberRemoved.listen((data) {
      _loadMembers();
      if (mounted) {
        final userName = (data['UserName'] ?? data['userName'] ?? 'A member').toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$userName was removed'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    });
  }

  Future<void> _removeMember(Map<String, dynamic> member) async {
    final userName = (member['UserName'] ?? member['userName'] ?? 'Unknown').toString();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Member'),
        content: Text('Remove $userName from the room?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final userId = (member['UserId'] ?? member['userId'] ?? '').toString();
      if (userId.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Cannot remove member: Invalid user ID')),
          );
        }
        return;
      }
      
      // Remove via SignalR
      await _hubService.removeMember(
        widget.roomId,
        userId,
        'Removed by host',
      );
      
      // Remove via API
      await _apiService.removeMember(widget.roomId, userId);
      
      _loadMembers();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 16),
      height: MediaQuery.of(context).size.height * 0.6,
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Room Members',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${_members.length} members',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.lightTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 24),

          // Members List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _members.length,
                    itemBuilder: (context, index) {
                      final member = _members[index];
                      
                      // Safely extract member data with null checks
                      final isHost = member['IsHost'] == true || member['isHost'] == true;
                      final userName = (member['UserName'] ?? member['userName'] ?? 'Unknown').toString();
                      final userInitial = userName.isNotEmpty ? userName[0].toUpperCase() : '?';
                      
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              isHost ? AppTheme.warningColor : AppTheme.infoLight,
                          child: Text(
                            userInitial,
                            style: TextStyle(
                              color: isHost ? Colors.white : AppTheme.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Row(
                          children: [
                            Text(
                              userName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (isHost) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.warningColor,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'HOST',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          member.containsKey('JoinedAt') 
                              ? 'Joined ${_formatJoinTime(member['JoinedAt'])}'
                              : 'Active now',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.lightTextSecondary,
                          ),
                        ),
                        trailing: widget.isHost && !isHost
                            ? IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                color: AppTheme.errorColor,
                                onPressed: () => _removeMember(member),
                              )
                            : null,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  String _formatJoinTime(dynamic joinedAt) {
    try {
      final DateTime joinTime;
      if (joinedAt is String) {
        joinTime = DateTime.parse(joinedAt);
      } else if (joinedAt is DateTime) {
        joinTime = joinedAt;
      } else {
        return 'recently';
      }

      final duration = DateTime.now().difference(joinTime);
      
      if (duration.inMinutes < 1) {
        return 'just now';
      } else if (duration.inMinutes < 60) {
        return '${duration.inMinutes}m ago';
      } else if (duration.inHours < 24) {
        return '${duration.inHours}h ago';
      } else {
        return '${duration.inDays}d ago';
      }
    } catch (e) {
      return 'recently';
    }
  }

  @override
  void dispose() {
    _userJoinedSubscription?.cancel();
    _userLeftSubscription?.cancel();
    _memberRemovedSubscription?.cancel();
    super.dispose();
  }
}
