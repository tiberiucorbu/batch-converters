# Timing Logs

All batch job runners now include comprehensive timing information to help track performance.

## What's Tracked

### Per-File Timing
Each file processed displays:
- Start of processing
- Completion time in seconds (or minutes + seconds for longer operations)
- Status (processed, skipped, or error)

### Summary Statistics
At the end of each batch job:
- **Processed**: Number of files successfully processed
- **Skipped**: Number of files skipped (already exist or errors)
- **Total time**: Overall batch job duration

### Main Script Timing
The `convert.sh` wrapper also tracks total execution time including:
- Container startup
- All file processing
- Container cleanup

## Examples

### Video Conversion (ts2mp4, mts2mp4)
```
Processing: video1.ts
  ✓ Completed in 12s
Processing: video2.ts
  ✓ Completed in 8s
Skipping: video3.ts (already exists)

Summary:
  Processed: 2 files
  Skipped: 1 files
  Total time: 23s
```

### Timelapse Creation
```
Found 120 JPG files and 0 PNG files
Creating timelapse video...

✓ Timelapse created successfully: 20240315_143022_timelapse.mp4
  Processed: 120 images
  Total time: 1m 34s
```

### Audio Extraction
```
Processing: movie.mp4
  Found 2 audio stream(s)
  Stream 0: aac, 2 channel(s) (stereo)
    Extracting to: movie.m4a
    ✓ Extracted successfully
  Stream 1: aac, 6 channel(s) (5.1)
    Extracting to: movie_audio1.m4a
    ✓ Extracted successfully
  Completed in 5s

Summary:
  Videos processed: 1
  Audio streams extracted: 2
  Streams skipped: 0
  Total time: 8s
```

### Whisper Transcription
```
Processing: interview.mp4
  Transcribing... (this may take a while on CPU)
  Detected language: en
  ✓ Saved text: interview.txt
  ✓ Saved subtitles: interview.srt
  Completed in 3m 42s

Summary:
  Processed: 1 files
  Skipped: 0 files
  Total time: 3m 58s
```

### Photo to GPX
```
Processing: IMG_1234.jpg ✓ GPS: 45.123456, -73.654321
Processing: IMG_1235.jpg ✓ GPS: 45.123789, -73.654987
Processing: IMG_1236.jpg ✗ No GPS data

2 points with GPS data
1 images skipped (no GPS or timestamp)

✓ GPX track created: track_20240315_143022.gpx
  Start: 2024-03-15 14:30:22
  End:   2024-03-15 16:45:18
  Points: 2
  Total time: 3s
```

### Text Restyling
```
Processing: email.txt
  Original length: 124 characters
  Paragraphs: 2
  Restyling paragraphs...
    Processing paragraph 1/2...
    Processing paragraph 2/2...
  New length: 321 characters
  ✓ Saved: email_formal.txt
  Completed in 12s

Summary:
  Processed: 1 files
  Skipped: 0 files
  Total time: 45s
```

### Main Script Output
```bash
$ ./convert.sh ts2mp4 /path/to/videos ./output
Converting video files...
Input:  /path/to/videos
Output: ./output

[... file processing ...]

✓ Done!

Total time: 2m 15s
```

## Updated Scripts

All converters now include timing:

1. **convert.sh** - Main wrapper script total time
2. **ts2mp4/ts2mp4.sh** - Video conversion timing
3. **mts2mp4/mts2mp4.sh** - MTS video conversion timing
4. **timelapse-stich/timelapse-stich.sh** - Timelapse creation timing
5. **audio-extract/audio-extract.sh** - Audio extraction timing per file and stream
6. **whisper-transcribe/transcribe.py** - Transcription timing per file
7. **photo-to-gpx/photo-to-gpx.py** - GPX generation timing
8. **text-restyle/restyle.py** - Text restyling timing per file

## Performance Notes

- **Video conversion (ts2mp4/mts2mp4)**: Fast (copy mode), typically 5-15s per file
- **Timelapse**: Depends on image count and resolution, typically 1-3 minutes
- **Audio extraction**: Fast (copy mode when possible), typically 2-10s per file
- **Whisper transcription**: Slowest operation, ~3-5x audio duration on CPU
  - tiny model: fastest, decent accuracy
  - base model: good balance (default)
  - small/medium/large: progressively slower but more accurate
- **Photo to GPX**: Very fast, typically under 5 seconds for hundreds of photos
- **Text restyling**: Depends on text length and model
  - Local Phi-3-mini: 10-30s per paragraph
  - Larger models: slower but higher quality

## Containers Rebuilt

All containers have been rebuilt with timing support (2026-03-01).
