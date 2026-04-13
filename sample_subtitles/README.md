# Sample Subtitle Files

This folder contains sample subtitle files in multiple languages for testing the subtitle feature.

## Available Languages

1. **English** (`english.srt`)
2. **Hindi** (`hindi.srt`)
3. **German** (`german.srt`)
4. **French** (`french.srt`)

## How to Upload

### Using Postman

1. **Start the backend**:
   ```bash
   cd backend/Presentation.API
   dotnet run
   ```

2. **Get your auth token**:
   - Login via the app or API
   - Copy the JWT token

3. **Upload subtitle**:
   - Method: `POST`
   - URL: `http://localhost:5209/api/Subtitle/upload`
   - Headers:
     - `Authorization: Bearer YOUR_TOKEN`
   - Body (form-data):
     - `VideoId`: Your video ID (get from database or API)
     - `Language`: `en` (or `hi`, `de`, `fr`)
     - `LanguageName`: `English` (or `Hindi`, `German`, `French`)
     - `SubtitleFile`: Select the .srt file
     - `IsDefault`: `true` (for default subtitle) or `false`

### Using cURL

```bash
# English
curl -X POST "http://localhost:5209/api/Subtitle/upload" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -F "VideoId=YOUR_VIDEO_ID" \
  -F "Language=en" \
  -F "LanguageName=English" \
  -F "SubtitleFile=@english.srt" \
  -F "IsDefault=true"

# Hindi
curl -X POST "http://localhost:5209/api/Subtitle/upload" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -F "VideoId=YOUR_VIDEO_ID" \
  -F "Language=hi" \
  -F "LanguageName=Hindi" \
  -F "SubtitleFile=@hindi.srt" \
  -F "IsDefault=false"

# German
curl -X POST "http://localhost:5209/api/Subtitle/upload" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -F "VideoId=YOUR_VIDEO_ID" \
  -F "Language=de" \
  -F "LanguageName=German" \
  -F "SubtitleFile=@german.srt" \
  -F "IsDefault=false"

# French
curl -X POST "http://localhost:5209/api/Subtitle/upload" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -F "VideoId=YOUR_VIDEO_ID" \
  -F "Language=fr" \
  -F "LanguageName=French" \
  -F "SubtitleFile=@french.srt" \
  -F "IsDefault=false"
```

## Subtitle Format

These files use the SubRip (.srt) format:

```
[Number]
[Start time] --> [End time]
[Subtitle text]

[Blank line]
```

Example:
```
1
00:00:00,000 --> 00:00:05,000
Welcome to SwiftShare

2
00:00:05,000 --> 00:00:10,000
Watch videos together in real-time
```

## Testing

1. Upload subtitles for a video
2. Create a room with that video
3. Join the room
4. Click the CC (closed caption) button
5. Select a subtitle language
6. Verify subtitles appear on the video
7. Join from another device
8. Verify subtitle selection syncs across devices

## Creating Your Own Subtitles

### Manual Creation
1. Create a new .srt file
2. Follow the format above
3. Use timestamps matching your video
4. Upload via API

### Using Tools
- **Subtitle Edit**: Free subtitle editor (Windows)
- **Aegisub**: Cross-platform subtitle editor
- **Online Tools**: Many free online subtitle creators

### Auto-Generation (Advanced)
Use Whisper AI for automatic subtitle generation:
```bash
pip install openai-whisper
whisper video.mp4 --language en --output_format srt
```

## Language Codes

Common ISO 639-1 language codes:
- `en` - English
- `hi` - Hindi
- `de` - German
- `fr` - French
- `es` - Spanish
- `pt` - Portuguese
- `ar` - Arabic
- `zh` - Chinese
- `ja` - Japanese
- `ko` - Korean

## Notes

- Subtitle files must be in .srt or .vtt format
- Timestamps must match your video duration
- Use UTF-8 encoding for non-English characters
- Keep subtitle text concise (max 2 lines)
- Typical display time: 1-7 seconds per subtitle
