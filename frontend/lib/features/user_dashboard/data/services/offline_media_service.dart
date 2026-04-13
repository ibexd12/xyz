import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';


class OfflineMediaItem {
  final String id;
  final String title;
  final String thumbnailUrl;
  final String sourceUrl;
  final String localPath;
  final int fileSizeBytes;
  final DateTime createdAt;
  final DateTime expiresAt;
  final int lastPositionSeconds;
  final String? subtitlePath;
  final String? subtitleFormat;

  OfflineMediaItem({
    required this.id,
    required this.title,
    required this.thumbnailUrl,
    required this.sourceUrl,
    required this.localPath,
    required this.fileSizeBytes,
    required this.createdAt,
    required this.expiresAt,
    required this.lastPositionSeconds,
    this.subtitlePath,
    this.subtitleFormat,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'thumbnailUrl': thumbnailUrl,
        'sourceUrl': sourceUrl,
        'localPath': localPath,
        'fileSizeBytes': fileSizeBytes,
        'createdAt': createdAt.toIso8601String(),
        'expiresAt': expiresAt.toIso8601String(),
        'lastPositionSeconds': lastPositionSeconds,
        if (subtitlePath != null) 'subtitlePath': subtitlePath,
        if (subtitleFormat != null) 'subtitleFormat': subtitleFormat,
      };

  static OfflineMediaItem fromJson(Map<String, dynamic> json) => OfflineMediaItem(
        id: (json['id'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        thumbnailUrl: (json['thumbnailUrl'] ?? '').toString(),
        sourceUrl: (json['sourceUrl'] ?? '').toString(),
        localPath: (json['localPath'] ?? '').toString(),
        fileSizeBytes: (json['fileSizeBytes'] ?? 0) is num
            ? (json['fileSizeBytes'] as num).toInt()
            : int.tryParse((json['fileSizeBytes'] ?? '0').toString()) ?? 0,
        createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? DateTime.now(),
        expiresAt: DateTime.tryParse((json['expiresAt'] ?? '').toString()) ?? DateTime.now(),
        lastPositionSeconds: (json['lastPositionSeconds'] ?? 0) is num
            ? (json['lastPositionSeconds'] as num).toInt()
            : int.tryParse((json['lastPositionSeconds'] ?? '0').toString()) ?? 0,
        subtitlePath: (() {
          final sp = (json['subtitlePath'] ?? '').toString();
          return sp.isEmpty ? null : sp;
        })(),
        subtitleFormat: (() {
          final sf = (json['subtitleFormat'] ?? '').toString();
          return sf.isEmpty ? null : sf;
        })(),
      );
}

class OfflineMediaService {
  static final OfflineMediaService _instance = OfflineMediaService._internal();
  factory OfflineMediaService() => _instance;
  OfflineMediaService._internal();

  final Dio _dio = Dio();
  List<OfflineMediaItem> _items = [];


  Future<Directory> _baseDir() async {
    final dir = await getApplicationSupportDirectory();
    final base = Directory('${dir.path}/offline');
    if (!await base.exists()) await base.create(recursive: true);
    return base;
  }

  Future<File> _metaFile() async {
    final base = await _baseDir();
    final f = File('${base.path}/offline_media.json');
    if (!await f.exists()) {
      await f.writeAsString(jsonEncode({'items': []}));
    }
    return f;
  }

  Future<void> _loadMeta() async {
    final f = await _metaFile();
    final text = await f.readAsString();
    final data = jsonDecode(text);
    final items = (data['items'] as List<dynamic>).cast<Map<String, dynamic>>();
    _items = items.map(OfflineMediaItem.fromJson).toList();
    await _purgeExpired();
  }

  Future<void> _saveMeta() async {
    final f = await _metaFile();
    await f.writeAsString(jsonEncode({'items': _items.map((e) => e.toJson()).toList()}));
  }

  Future<void> _purgeExpired() async {
    final now = DateTime.now();
    final toRemove = _items.where((e) => now.isAfter(e.expiresAt)).toList();
    for (final r in toRemove) {
      try {
        final file = File(r.localPath);
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
    _items.removeWhere((e) => now.isAfter(e.expiresAt));
    await _saveMeta();
  }

  Future<List<OfflineMediaItem>> list() async {
    await _loadMeta();
    return List.unmodifiable(_items);
  }

  Future<OfflineMediaItem?> getById(String id) async {
    await _loadMeta();
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx == -1) return null;
    return _items[idx];
  }

  Future<bool> isDownloaded(String id) async {
    final item = await getById(id);
    return item != null && !item.isExpired && await File(item.localPath).exists();
  }

  Future<OfflineMediaItem> download({
    required String id,
    required String title,
    required String sourceUrl,
    required String thumbnailUrl,
    Duration ttl = const Duration(hours: 48),
    void Function(int received, int total)? onProgress,
  }) async {
    await _loadMeta();
    final base = await _baseDir();
    final ext = sourceUrl.toLowerCase().contains('.mp4') ? 'mp4' : 'bin';
    final dest = File('${base.path}/downloads/$id.$ext');
    if (!await dest.parent.exists()) await dest.parent.create(recursive: true);

    await _dio.download(
      sourceUrl,
      dest.path,
      onReceiveProgress: onProgress,
      options: Options(responseType: ResponseType.bytes, followRedirects: true, receiveTimeout: const Duration(minutes: 5)),
    );
    final stat = await dest.stat();
    final item = OfflineMediaItem(
      id: id,
      title: title,
      thumbnailUrl: thumbnailUrl,
      sourceUrl: sourceUrl,
      localPath: dest.path,
      fileSizeBytes: stat.size,
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(ttl),
      lastPositionSeconds: 0,
      subtitlePath: null,
      subtitleFormat: null,
    );
    _items.removeWhere((e) => e.id == id);
    _items.add(item);
    await _saveMeta();
    return item;
  }

  Future<void> saveSubtitle({
    required String id,
    required String format,
    required String content,
  }) async {
    await _loadMeta();
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    final base = await _baseDir();
    final subsDir = Directory('${base.path}/subtitles');
    if (!await subsDir.exists()) await subsDir.create(recursive: true);
    final ext = (format.toLowerCase() == 'vtt') ? 'vtt' : 'srt';
    final path = '${subsDir.path}/$id.$ext';
    final file = File(path);
    await file.writeAsString(content);
    final cur = _items[idx];
    _items[idx] = OfflineMediaItem(
      id: cur.id,
      title: cur.title,
      thumbnailUrl: cur.thumbnailUrl,
      sourceUrl: cur.sourceUrl,
      localPath: cur.localPath,
      fileSizeBytes: cur.fileSizeBytes,
      createdAt: cur.createdAt,
      expiresAt: cur.expiresAt,
      lastPositionSeconds: cur.lastPositionSeconds,
      subtitlePath: path,
      subtitleFormat: ext,
    );
    await _saveMeta();
  }

  Future<void> delete(String id) async {
    await _loadMeta();
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      final item = _items[idx];
      try {
        final f = File(item.localPath);
        if (await f.exists()) await f.delete();
        if (item.subtitlePath != null && item.subtitlePath!.isNotEmpty) {
          final sf = File(item.subtitlePath!);
          if (await sf.exists()) await sf.delete();
        }
      } catch (_) {}
      _items.removeWhere((e) => e.id == id);
      await _saveMeta();
    }
  }

  Future<void> setLastPosition(String id, Duration position) async {
    await _loadMeta();
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      final cur = _items[idx];
      _items[idx] = OfflineMediaItem(
        id: cur.id,
        title: cur.title,
        thumbnailUrl: cur.thumbnailUrl,
        sourceUrl: cur.sourceUrl,
        localPath: cur.localPath,
        fileSizeBytes: cur.fileSizeBytes,
        createdAt: cur.createdAt,
        expiresAt: cur.expiresAt,
        lastPositionSeconds: position.inSeconds,
      );
      await _saveMeta();
    }
  }

  Future<Duration> getLastPosition(String id) async {
    final item = await getById(id);
    if (item == null) return Duration.zero;
    return Duration(seconds: item.lastPositionSeconds);
  }
}
