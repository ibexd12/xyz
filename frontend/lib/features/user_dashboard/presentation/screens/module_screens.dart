import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../rooms/data/datasources/api_service.dart';
import 'downloads.dart';

class CampusTrendsScreen extends StatefulWidget {
  final String campusCode;

  const CampusTrendsScreen({
    Key? key,
    required this.campusCode,
  }) : super(key: key);

  @override
  State<CampusTrendsScreen> createState() => _CampusTrendsScreenState();
}

class _CampusTrendsScreenState extends State<CampusTrendsScreen> {
  late Future<_CampusTrendResponse> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetchCampusTrends();
  }

  Future<_CampusTrendResponse> _fetchCampusTrends() async {
    final campus = Uri.encodeQueryComponent(widget.campusCode);
    final uri = Uri.parse(
      '${ApiService.baseUrl}/api/CampusTrend/trending-campus?campus=$campus&limit=10',
    );

    final response = await http.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Failed to fetch campus trends (${response.statusCode})');
    }

    final decoded = json.decode(response.body) as Map<String, dynamic>;
    final items = (decoded['trendingVideos'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();

    return _CampusTrendResponse(
      campus: (decoded['campus'] ?? widget.campusCode).toString(),
      count: (decoded['count'] as num?)?.toInt() ?? items.length,
      videos: items,
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _fetchCampusTrends();
    });
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus Trends')),
      body: FutureBuilder<_CampusTrendResponse>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Could not load campus trends.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _refresh,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final data = snapshot.data!;
          if (data.videos.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                children: const [
                  SizedBox(height: 160),
                  Center(child: Text('No trending videos found for this campus.')),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: data.videos.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = data.videos[index];
                final title = (item['title'] ?? item['contentTitle'] ?? item['videoTitle'] ?? 'Untitled').toString();
                final views = (item['viewCount'] ?? item['views'] ?? item['interactionCount'] ?? 0).toString();
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(child: Text('${index + 1}')),
                    title: Text(title),
                    subtitle: Text('Views/Interactions: $views'),
                    trailing: const Icon(Icons.local_fire_department, color: AppTheme.warningColor),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class OfflineVideosScreen extends StatelessWidget {
  const OfflineVideosScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: DownloadsScreen(showAppBar: true));
  }
}

class LoadBalancingStatsScreen extends StatefulWidget {
  final String roomId;

  const LoadBalancingStatsScreen({
    Key? key,
    required this.roomId,
  }) : super(key: key);

  @override
  State<LoadBalancingStatsScreen> createState() => _LoadBalancingStatsScreenState();
}

class _LoadBalancingStatsScreenState extends State<LoadBalancingStatsScreen> {
  late Future<_LoadBalancingResult> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetchStats();
  }

  Future<_LoadBalancingResult> _fetchStats() async {
    final roomId = Uri.encodeQueryComponent(widget.roomId);
    final statsUri = Uri.parse('${ApiService.baseUrl}/api/LoadBalancing/stats?roomId=$roomId');
    final peersUri = Uri.parse('${ApiService.baseUrl}/api/LoadBalancing/peers?roomId=$roomId');

    final statsResponse = await http.get(statsUri);
    if (statsResponse.statusCode != 200) {
      throw Exception('Failed to fetch load balancing stats (${statsResponse.statusCode})');
    }
    final peersResponse = await http.get(peersUri);

    final stats = (json.decode(statsResponse.body) as Map<String, dynamic>);
    final peersBody = peersResponse.statusCode == 200
        ? (json.decode(peersResponse.body) as Map<String, dynamic>)
        : <String, dynamic>{'peers': <dynamic>[]};
    final peers = (peersBody['peers'] as List<dynamic>? ?? const []).map((e) => e.toString()).toList();

    return _LoadBalancingResult(stats: stats, peers: peers);
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _fetchStats();
    });
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Load Balancing Stats')),
      body: FutureBuilder<_LoadBalancingResult>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Could not load load-balancing stats.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(onPressed: _refresh, child: const Text('Retry')),
                  ],
                ),
              ),
            );
          }

          final data = snapshot.data!;
          final totalPeers = (data.stats['totalPeers'] ?? data.stats['TotalPeers'] ?? 0).toString();
          final healthyPeers = (data.stats['healthyPeers'] ?? data.stats['HealthyPeers'] ?? 0).toString();
          final totalBandwidth = (data.stats['totalBandwidthMbps'] ?? data.stats['TotalBandwidthMbps'] ?? 0).toString();
          final reduction = (data.stats['serverLoadReduction'] ?? data.stats['ServerLoadReduction'] ?? 0).toString();

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Room: ${widget.roomId}', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Text('Total peers: $totalPeers'),
                        Text('Healthy peers: $healthyPeers'),
                        Text('Total bandwidth (Mbps): $totalBandwidth'),
                        Text('Server load reduction (%): $reduction'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text('Available peers (${data.peers.length})', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (data.peers.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No available peers reported for this room.'),
                    ),
                  )
                else
                  ...data.peers.map(
                    (peer) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.router),
                        title: Text(peer),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CampusTrendResponse {
  final String campus;
  final int count;
  final List<Map<String, dynamic>> videos;

  _CampusTrendResponse({
    required this.campus,
    required this.count,
    required this.videos,
  });
}

class _LoadBalancingResult {
  final Map<String, dynamic> stats;
  final List<String> peers;

  _LoadBalancingResult({required this.stats, required this.peers});
}
