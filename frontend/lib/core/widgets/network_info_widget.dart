import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '/core/auth/env.dart';

/// A debug widget to display and refresh the current IP address
/// Add this to your settings or debug screen
class NetworkInfoWidget extends StatefulWidget {
  const NetworkInfoWidget({super.key});

  @override
  State<NetworkInfoWidget> createState() => _NetworkInfoWidgetState();
}

class _NetworkInfoWidgetState extends State<NetworkInfoWidget> {
  String _currentIp = 'Loading...';
  String _baseUrl = 'Loading...';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadNetworkInfo();
  }

  Future<void> _loadNetworkInfo() async {
    setState(() => _isLoading = true);

    try {
      final ip = await Env.getLocalIpAddress();
      final baseUrl = Env.baseUrl;

      setState(() {
        _currentIp = ip;
        _baseUrl = baseUrl;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _currentIp = 'Error: $e';
        _baseUrl = 'Error';
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshNetwork() async {
    // Clear cache and re-detect
    Env.clearCache();
    await _loadNetworkInfo();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Network refreshed: $_currentIp'),
          backgroundColor: AppTheme.successColor,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.wifi, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                Text(
                  'Network Information',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (_isLoading)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: _refreshNetwork,
                    tooltip: 'Refresh Network',
                  ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            _buildInfoRow(
              'Mode:',
              Env.isProduction ? 'Production' : 'Development',
            ),
            const SizedBox(height: 8),
            _buildInfoRow('Local IP:', _currentIp),
            const SizedBox(height: 8),
            _buildInfoRow('Base URL:', _baseUrl),
            const SizedBox(height: 8),
            _buildInfoRow('API URL:', '${Env.apiUrl}'),
            const SizedBox(height: 16),
            if (!Env.isProduction)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _refreshNetwork,
                  icon: const Icon(Icons.network_check),
                  label: const Text('Refresh Network'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppTheme.textTertiary,
            ),
          ),
        ),
        Expanded(
          child: SelectableText(
            value,
            style: const TextStyle(fontFamily: 'monospace'),
          ),
        ),
      ],
    );
  }
}
