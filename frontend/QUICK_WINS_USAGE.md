# Quick Wins Usage Guide

This guide shows how to use the newly implemented **Auto-Play Next** and **Skip Intro** features.

## ✅ Implemented Features

### 1. Auto-Play Next Episode
Automatically plays the next video when the current one ends.

### 2. Skip Intro Button
Shows a button during the intro period (e.g., first 90 seconds) to skip ahead.

---

## 📖 Usage Examples

### Basic Usage (HLS Video Player)

```dart
import 'package:flutter/material.dart';
import '../screens/hls_video_player.dart';

class VideoPlaylistScreen extends StatefulWidget {
  @override
  _VideoPlaylistScreenState createState() => _VideoPlaylistScreenState();
}

class _VideoPlaylistScreenState extends State<VideoPlaylistScreen> {
  int currentVideoIndex = 0;
  
  final List<Map<String, dynamic>> playlist = [
    {'id': 'video1', 'title': 'Episode 1', 'introEnd': 90},
    {'id': 'video2', 'title': 'Episode 2', 'introEnd': 85},
    {'id': 'video3', 'title': 'Episode 3', 'introEnd': 95},
  ];

  void _playNextVideo() {
    if (currentVideoIndex < playlist.length - 1) {
      setState(() {
        currentVideoIndex++;
      });
    } else {
      // Playlist ended
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final video = playlist[currentVideoIndex];
    
    return Scaffold(
      body: HLSVideoPlayer(
        videoId: video['id'],
        title: video['title'],
        autoPlay: true,
        
        // NEW: Auto-play next episode
        onVideoEnded: _playNextVideo,
        
        // NEW: Skip intro at 90 seconds
        introEndSeconds: video['introEnd'],
      ),
    );
  }
}
```

### Advanced Usage (Simple Video Player)

```dart
import 'package:flutter/material.dart';
import '../features/user_dashboard/presentation/screens/simple_video_player_screen.dart';

class SeriesPlayerScreen extends StatefulWidget {
  final List<VideoModel> episodes;
  final int startIndex;

  const SeriesPlayerScreen({
    required this.episodes,
    this.startIndex = 0,
  });

  @override
  _SeriesPlayerScreenState createState() => _SeriesPlayerScreenState();
}

class _SeriesPlayerScreenState extends State<SeriesPlayerScreen> {
  late int currentIndex;

  @override
  void initState() {
    super.initState();
    currentIndex = widget.startIndex;
  }

  void _playNext() {
    if (currentIndex < widget.episodes.length - 1) {
      setState(() {
        currentIndex++;
      });
      
      // Show notification
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Playing: ${widget.episodes[currentIndex].title}'),
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      // Show completion dialog
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Series Complete'),
          content: Text('You\'ve finished watching all episodes!'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Exit player
              },
              child: Text('Done'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final episode = widget.episodes[currentIndex];
    
    return SimpleVideoPlayerScreen(
      videoId: episode.id,
      title: '${episode.title} (${currentIndex + 1}/${widget.episodes.length})',
      videoUrl: episode.url,
      
      // Auto-play next episode
      onVideoEnded: _playNext,
      
      // Skip intro (90 seconds for all episodes)
      introEndSeconds: 90,
    );
  }
}
```

### Conditional Skip Intro

```dart
// Only show skip intro for certain videos
HLSVideoPlayer(
  videoId: videoId,
  title: title,
  
  // Only show skip intro if video has intro
  introEndSeconds: videoHasIntro ? 90 : null,
  
  onVideoEnded: () {
    print('Video ended!');
  },
)
```

### Custom Intro Duration Per Video

```dart
class VideoWithIntro {
  final String id;
  final String title;
  final int? introEndSeconds; // null = no intro
  
  VideoWithIntro({
    required this.id,
    required this.title,
    this.introEndSeconds,
  });
}

// Usage
final videos = [
  VideoWithIntro(id: 'v1', title: 'Movie', introEndSeconds: null), // No skip button
  VideoWithIntro(id: 'v2', title: 'Series S01E01', introEndSeconds: 85),
  VideoWithIntro(id: 'v3', title: 'Series S01E02', introEndSeconds: 90),
];

HLSVideoPlayer(
  videoId: videos[index].id,
  title: videos[index].title,
  introEndSeconds: videos[index].introEndSeconds,
  onVideoEnded: _playNext,
)
```

---

## 🎨 Customization

### Change Skip Intro Button Style

Edit `frontend/lib/screens/hls_video_player.dart` or `simple_video_player_screen.dart`:

```dart
// Find the Skip Intro button and modify:
ElevatedButton.icon(
  onPressed: _skipIntro,
  icon: const Icon(Icons.fast_forward, size: 18),
  label: const Text('Skip Intro'),
  style: ElevatedButton.styleFrom(
    backgroundColor: Colors.red,  // Change color
    foregroundColor: Colors.white,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(30), // More rounded
    ),
  ),
)
```

### Change Skip Intro Timing

```dart
// Show button after 5 seconds instead of 3
final shouldShow = position.inSeconds < widget.introEndSeconds! && 
                  position.inSeconds > 5; // Changed from 3 to 5
```

### Add Countdown to Auto-Play

```dart
// In _onVideoPositionChanged method:
if (position >= duration && duration.inSeconds > 0) {
  if (widget.onVideoEnded != null) {
    // Show countdown dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('Next Episode'),
        content: Text('Playing next episode in 5 seconds...'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              widget.onVideoEnded!();
            },
            child: Text('Play Now'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context); // Exit player
            },
            child: Text('Cancel'),
          ),
        ],
      ),
    );
    
    // Auto-play after 5 seconds
    Future.delayed(Duration(seconds: 5), () {
      if (mounted) {
        Navigator.pop(context); // Close dialog
        widget.onVideoEnded!();
      }
    });
  }
}
```

---

## 🧪 Testing

### Test Auto-Play Next

1. Create a playlist with 2-3 videos
2. Play the first video
3. Seek to near the end (last 10 seconds)
4. Wait for video to finish
5. Verify next video starts automatically

### Test Skip Intro

1. Play a video with `introEndSeconds: 90`
2. Wait 3-5 seconds
3. Verify "Skip Intro" button appears
4. Click the button
5. Verify video jumps to 90 seconds
6. Verify button disappears

### Test Edge Cases

```dart
// Test with no intro
HLSVideoPlayer(
  videoId: 'test',
  title: 'No Intro',
  introEndSeconds: null, // Should not show button
)

// Test with very short intro
HLSVideoPlayer(
  videoId: 'test',
  title: 'Short Intro',
  introEndSeconds: 5, // Button shows briefly
)

// Test without auto-play callback
HLSVideoPlayer(
  videoId: 'test',
  title: 'No Auto-Play',
  onVideoEnded: null, // Video just stops at end
)
```

---

## 📝 Notes

- **Skip Intro Button**: Appears after 3 seconds and disappears after the intro period
- **Auto-Play Next**: Triggers 500ms after video ends to ensure completion
- **Position**: Skip button is bottom-right, doesn't overlap with controls
- **Compatibility**: Works with both HLS and simple video players
- **Performance**: Minimal overhead, uses existing video listeners

---

## 🐛 Troubleshooting

### Skip Intro Button Not Showing

- Check `introEndSeconds` is not null
- Verify video is playing (not paused)
- Ensure current position is between 3 seconds and intro end

### Auto-Play Not Working

- Check `onVideoEnded` callback is provided
- Verify video actually reaches the end (not looping)
- Check for navigation issues in callback

### Button Overlaps Controls

- Adjust button position in code:
  ```dart
  Positioned(
    bottom: 100, // Increase from 80
    right: 16,
    child: ...
  )
  ```

---

## ✅ Completion Checklist

- [x] Auto-play next episode implemented
- [x] Skip intro button implemented
- [x] Works with HLS player
- [x] Works with simple video player
- [x] Customizable intro duration
- [x] Optional callbacks
- [x] Clean UI integration
- [x] No performance impact

**Status**: ✅ Complete and ready to use!
