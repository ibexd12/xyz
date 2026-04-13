import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'package:provider/provider.dart' as provider_package;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../services/api_service.dart';
import '../../../../services/auth_service.dart';
import '../../../../core/auth/env.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final ImagePicker _picker = ImagePicker();
  String? _profileImageUrl;
  bool _notificationsEnabled = true;
  String _selectedLanguage = 'English';
  String _qualityPreference = 'High';
  bool _autoPlayEnabled = true;
  bool _downloadOverWiFiOnly = true;
  bool _isLoading = false;
  String _deviceName = '';
  String _androidVersion = '';

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _loadDeviceInfo();
  }

  Future<void> _loadDeviceInfo() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        setState(() {
          _deviceName = '${androidInfo.manufacturer} ${androidInfo.model}';
          _androidVersion = 'Android ${androidInfo.version.release}';
        });
      }
    } catch (e) {
      // Debug print removed
    }
  }

  Future<void> _loadSettings() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      _profileImageUrl = prefs.getString('profileImageUrl') ?? '';
      _notificationsEnabled = prefs.getBool('notificationsEnabled') ?? true;
      _selectedLanguage = prefs.getString('selectedLanguage') ?? 'English';
      _qualityPreference = prefs.getString('qualityPreference') ?? 'High';
      _autoPlayEnabled = prefs.getBool('autoPlayEnabled') ?? true;
      _downloadOverWiFiOnly = prefs.getBool('downloadOverWiFiOnly') ?? true;
    });
  }

  Future<void> _saveSettings() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notificationsEnabled', _notificationsEnabled);
    await prefs.setString('selectedLanguage', _selectedLanguage);
    await prefs.setString('qualityPreference', _qualityPreference);
    await prefs.setBool('autoPlayEnabled', _autoPlayEnabled);
    await prefs.setBool('downloadOverWiFiOnly', _downloadOverWiFiOnly);
  }

  Future<void> _pickImage(AuthService auth) async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          _isLoading = true;
        });

        // Upload the image and get a URL
        final apiService = ApiService();
        final uploadedUrl = await apiService.uploadProfilePicture(File(image.path));
        
        setState(() {
          _isLoading = false;
        });
        
        // The upload-avatar endpoint already updates the user's AvatarUrl in the DB
        auth.updateProfilePicture(uploadedUrl);
        imageCache.clear();
        imageCache.clearLiveImages();
        setState(() {
          _profileImageUrl = uploadedUrl;
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profile picture updated successfully'),
              backgroundColor: AppTheme.primaryColor,
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick image: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = provider_package.Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;

    return Scaffold(
      backgroundColor: isDarkMode ? AppTheme.backgroundColor : AppTheme.lightBackgroundColor,
      body: SafeArea(
        child: provider_package.Consumer<AuthService>(
          builder: (context, auth, _) {
            return Column(
              children: [
                // Header
                Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
                    border: Border(
                      bottom: BorderSide(
                        color: isDarkMode ? AppTheme.borderColor : AppTheme.lightBorderColor,
                        width: 1,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.arrow_back,
                          color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Settings',
                        style: TextStyle(
                          color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Settings List
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Profile Picture Section
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDarkMode ? AppTheme.borderColor : AppTheme.lightBorderColor,
                            width: 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Profile Picture',
                              style: TextStyle(
                                color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                // Profile Picture
                                GestureDetector(
                                  onTap: _isLoading ? null : () => _pickImage(auth),
                                  child: Container(
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isDarkMode ? AppTheme.borderColor : AppTheme.lightBorderLight,
                                      border: Border.all(
                                        color: AppTheme.primaryColor,
                                        width: 2,
                                      ),
                                    ),
                                    child: _isLoading
                                        ? const Center(
                                            child: CircularProgressIndicator(
                                              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                                            ),
                                          )
                                        : _profileImageUrl != null && _profileImageUrl!.isNotEmpty
                                            ? ClipOval(
                                                child: FadeInImage(
                                                  placeholder: const AssetImage('assets/images/placeholder.png'),
                                                  image: NetworkImage(_resolveUrl(_profileImageUrl!)),
                                                  fit: BoxFit.cover,
                                                  imageErrorBuilder: (context, error, stackTrace) {
                                                    return const Icon(
                                                      Icons.person,
                                                      color: AppTheme.primaryColor,
                                                      size: 40,
                                                    );
                                                  },
                                                ),
                                              )
                                            : const Icon(
                                                Icons.person,
                                                color: AppTheme.primaryColor,
                                                size: 40,
                                              ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Change Profile Picture',
                                        style: TextStyle(
                                          color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Tap to select a new profile picture',
                                        style: TextStyle(
                                          color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      ElevatedButton(
                                        onPressed: _isLoading ? null : () => _pickImage(auth),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppTheme.primaryColor,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                        ),
                                        child: _isLoading
                                            ? const SizedBox(
                                                width: 16,
                                                height: 16,
                                                child: CircularProgressIndicator(
                                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                                  strokeWidth: 2,
                                                ),
                                              )
                                            : const Text(
                                                'Change',
                                                style: TextStyle(fontSize: 12),
                                              ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Device Information
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDarkMode ? AppTheme.borderColor : AppTheme.lightBorderColor,
                            width: 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Device Information',
                              style: TextStyle(
                                color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(
                                  Icons.devices,
                                  color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _deviceName.isEmpty ? 'Loading device info...' : _deviceName,
                                        style: TextStyle(
                                          color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(
                                        _androidVersion.isEmpty ? '' : _androidVersion,
                                        style: TextStyle(
                                          color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // General Settings
                      Text(
                        'General',
                        style: TextStyle(
                          color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      
                      // Notifications
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDarkMode ? AppTheme.borderColor : AppTheme.lightBorderColor,
                            width: 1,
                          ),
                        ),
                        child: SwitchListTile(
                          title: Text(
                            'Notifications',
                            style: TextStyle(
                              color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Text(
                            'Enable app notifications',
                            style: TextStyle(
                              color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                              fontSize: 12,
                            ),
                          ),
                          value: _notificationsEnabled,
                          onChanged: (bool value) {
                            setState(() {
                              _notificationsEnabled = value;
                            });
                            _saveSettings();
                          },
                          // activeThumbColor removed - not valid for RadioListTile
                        ),
                      ),
                      
                      // Language
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDarkMode ? AppTheme.borderColor : AppTheme.lightBorderColor,
                            width: 1,
                          ),
                        ),
                        child: ListTile(
                          title: Text(
                            'Language',
                            style: TextStyle(
                              color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Text(
                            _selectedLanguage,
                            style: TextStyle(
                              color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                              fontSize: 12,
                            ),
                          ),
                          trailing: Icon(
                            Icons.arrow_forward_ios,
                            color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                            size: 16,
                          ),
                          onTap: () => _showLanguageSelector(context, isDarkMode),
                        ),
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Playback Settings
                      Text(
                        'Playback',
                        style: TextStyle(
                          color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      
                      // Video Quality
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDarkMode ? AppTheme.borderColor : AppTheme.lightBorderColor,
                            width: 1,
                          ),
                        ),
                        child: ListTile(
                          title: Text(
                            'Video Quality',
                            style: TextStyle(
                              color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Text(
                            _qualityPreference,
                            style: TextStyle(
                              color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                              fontSize: 12,
                            ),
                          ),
                          trailing: Icon(
                            Icons.arrow_forward_ios,
                            color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                            size: 16,
                          ),
                          onTap: () => _showQualitySelector(context, isDarkMode),
                        ),
                      ),
                      
                      // Auto Play
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDarkMode ? AppTheme.borderColor : AppTheme.lightBorderColor,
                            width: 1,
                          ),
                        ),
                        child: SwitchListTile(
                          title: Text(
                            'Auto Play',
                            style: TextStyle(
                              color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Text(
                            'Automatically play next video',
                            style: TextStyle(
                              color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                              fontSize: 12,
                            ),
                          ),
                          value: _autoPlayEnabled,
                          onChanged: (bool value) {
                            setState(() {
                              _autoPlayEnabled = value;
                            });
                            _saveSettings();
                          },
                          // activeThumbColor removed - not valid for RadioListTile
                        ),
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Download Settings
                      Text(
                        'Downloads',
                        style: TextStyle(
                          color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      
                      // Download over WiFi only
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDarkMode ? AppTheme.borderColor : AppTheme.lightBorderColor,
                            width: 1,
                          ),
                        ),
                        child: SwitchListTile(
                          title: Text(
                            'WiFi Only',
                            style: TextStyle(
                              color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Text(
                            'Download content over WiFi only',
                            style: TextStyle(
                              color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                              fontSize: 12,
                            ),
                          ),
                          value: _downloadOverWiFiOnly,
                          onChanged: (bool value) {
                            setState(() {
                              _downloadOverWiFiOnly = value;
                            });
                            _saveSettings();
                          },
                          // activeThumbColor removed - not valid for RadioListTile
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _showLanguageSelector(BuildContext context, bool isDarkMode) {
    final List<String> languages = ['English', 'Spanish', 'French', 'German', 'Chinese'];
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
          title: Text(
            'Select Language',
            style: TextStyle(
              color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: languages.length,
              itemBuilder: (context, index) {
                return RadioListTile<String>(
                  title: Text(
                    languages[index],
                    style: TextStyle(
                      color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                    ),
                  ),
                  value: languages[index],
                  groupValue: _selectedLanguage,
                  onChanged: (String? value) {
                    if (value != null) {
                      setState(() {
                        _selectedLanguage = value;
                      });
                      _saveSettings();
                      Navigator.of(context).pop();
                    }
                  },
                  // activeThumbColor removed - not valid for RadioListTile
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showQualitySelector(BuildContext context, bool isDarkMode) {
    final List<String> qualities = ['Auto', 'Low', 'Medium', 'High', 'Highest'];
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: isDarkMode ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor,
          title: Text(
            'Video Quality',
            style: TextStyle(
              color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: qualities.length,
              itemBuilder: (context, index) {
                return RadioListTile<String>(
                  title: Text(
                    qualities[index],
                    style: TextStyle(
                      color: isDarkMode ? AppTheme.textPrimary : AppTheme.lightTextPrimary,
                    ),
                  ),
                  value: qualities[index],
                  groupValue: _qualityPreference,
                  onChanged: (String? value) {
                    if (value != null) {
                      setState(() {
                        _qualityPreference = value;
                      });
                      _saveSettings();
                      Navigator.of(context).pop();
                    }
                  },
                  // activeThumbColor removed - not valid for RadioListTile
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: isDarkMode ? AppTheme.textSecondary : AppTheme.lightTextSecondary,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

String _resolveUrl(String url) {
  if (url.isEmpty) return '';
  if (url.startsWith('http')) return url;
  final base = Env.baseUrl;
  if (url.startsWith('/')) return '$base$url';
  return '$base/$url';
}
