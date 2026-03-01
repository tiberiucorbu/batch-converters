# FFmpeg Media Converters

Containerized batch media converters using ffmpeg. Containers ensure consistent ffmpeg behavior across different systems and distros.

## Available Converters

- **ts2mp4** - Convert TS video files to MP4 format
- **mts2mp4** - Convert MTS video files to MP4 format
- **timelapse** - Create timelapse videos from JPG/PNG image sequences
- **audio-extract** - Extract audio tracks from video files (supports multiple audio streams)
- **whisper** - Transcribe audio/video to text using OpenAI Whisper (99+ languages)
- **photo-to-gpx** - Create GPX tracks from geotagged photos (extracts GPS coordinates)
- **text-restyle** - Batch restyle text using local LLMs via llama.cpp (formal, business, diplomatic, etc.)

Video converters preserve metadata and timestamps using exiftool.

## Quick Start

### Option 1: Using the unified script (Recommended)

```bash
# Convert TS/MTS videos to MP4
./convert.sh ts2mp4 /path/to/videos

# Convert with custom output directory
./convert.sh ts2mp4 /path/to/videos /path/to/output

# Create timelapse from images
./convert.sh timelapse /path/to/images ./output

# Extract audio from videos
./convert.sh audio-extract /path/to/videos ./output

# Transcribe audio/video to text
./convert.sh whisper /path/to/videos ./output

# Transcribe with specific language (faster, more accurate)
WHISPER_LANGUAGE=en ./convert.sh whisper /path/to/videos ./output

# Create GPX track from geotagged photos
./convert.sh photo-to-gpx /path/to/photos ./output

# Restyle text files with Ollama
./convert.sh text-restyle /path/to/texts ./output

# Restyle with specific style
STYLE=formal ./convert.sh text-restyle /path/to/texts ./output
STYLE=business ./convert.sh text-restyle /path/to/texts ./output
```

The script will automatically build containers if needed.

### Option 2: Using Makefile

```bash
# Build all containers
make build

# Convert videos (defaults to current directory for input, ./output for output)
make ts2mp4 INPUT=/path/to/videos
make mts2mp4 INPUT=/path/to/videos OUTPUT=~/converted

# Create timelapse
make timelapse INPUT=/path/to/photos

# Extract audio
make audio-extract INPUT=/path/to/videos

# Transcribe to text
make whisper INPUT=/path/to/videos

# Restyle text files
make text-restyle INPUT=/path/to/texts
make text-restyle INPUT=/path/to/texts STYLE=business
```

### Option 3: Manual execution

```bash
# Build base image first
cd ffmpeg-base
bash build.sh

# Build specific converter
cd ../ts2mp4
bash build.sh

# Run converter
bash run.sh
```

## How It Works

Each converter:
1. Runs in an isolated Alpine Linux container with ffmpeg and exiftool
2. Mounts your input directory as `/data` (read-only)
3. Mounts your output directory as `/out` (writable)
4. Processes files and preserves metadata
5. Skips already-converted files

## Whisper Transcription

The Whisper tool uses OpenAI's Whisper AI model for transcription.

### Model Sizes (choose based on speed vs accuracy):

- **tiny** - Fastest, ~75MB, decent accuracy
- **base** - Good balance, ~140MB, recommended for CPU (default)
- **small** - Better accuracy, ~460MB, slower
- **medium** - High accuracy, ~1.5GB, much slower on CPU
- **large** - Best accuracy, ~2.9GB, very slow on CPU

### Output Formats:

- **TXT** - Plain text transcript
- **SRT** - Subtitle file with timestamps (default)
- **JSON** - Full result with timestamps and metadata

### Supported Languages:

Whisper supports 99+ languages including: English, Spanish, French, German, Italian, Portuguese, Dutch, Russian, Chinese, Japanese, Korean, Arabic, Hindi, and many more.

### Environment Variables:

```bash
WHISPER_MODEL=base          # Model size (default: base)
OUTPUT_FORMATS=txt,srt      # Output formats (default: txt,srt)
WHISPER_LANGUAGE=en         # Force language (default: auto-detect)
WHISPER_TASK=transcribe     # Task: 'transcribe' or 'translate' (default: transcribe)
```

**Note:** For mixed-language audio (e.g., Romanian + English), use auto-detect mode (don't set WHISPER_LANGUAGE). Whisper will handle language switching within the audio.

**Corporate Proxy Issues:** If automatic downloads fail, see `whisper-transcribe/README.md` for manual download instructions.

## Photo to GPX

Creates GPS tracks from geotagged photos. Perfect for documenting trips, hikes, or travel routes.

### How It Works:

1. Scans photos for GPS metadata (EXIF data)
2. Extracts latitude, longitude, altitude, and timestamps
3. Sorts by timestamp
4. Generates a GPX track file

### Output:

- **GPX file** - Compatible with Google Earth, Strava, Garmin, etc.
- Track points include: GPS coordinates, elevation, timestamps, and filenames
- Skips photos without GPS data automatically

### Example:

```bash
# Create GPX from vacation photos
./convert.sh photo-to-gpx ~/Photos/vacation2024 ./tracks

# Output: track_20240815_143022.gpx
```

The GPX file can be opened in:
- Google Earth / Google Maps
- GPX viewers (GPXSee, Viking, etc.)
- Fitness apps (Strava, Garmin Connect, etc.)
- Mapping software (QGIS, etc.)

## Text Restyling with llama.cpp

Batch restyle text files using local LLMs via llama.cpp. Perfect for rewriting content in different tones and styles.

**Ready to use** - A Phi-3-mini model (2.92 GB, Q6_K high quality) is already downloaded in `models/`. Runs entirely offline. No GPU required!

**Alternative models:** You can download other models manually or let the tool download them. See `text-restyle/README.md` for options.

### Style Presets:

- **formal** - Professional, formal writing
- **informal** - Casual, friendly tone
- **business** - Corporate, business-appropriate
- **official** - Bureaucratic, official language
- **diplomatic** - Sensitive, diplomatic wording
- **academic** - Scholarly, academic style
- **simple** - Easy-to-understand, simplified
- **technical** - Precise, technical language

### Usage:

```bash
cd text-restyle

# Build the container
./build.sh

# Place your .txt or .md files in the directory
# Then run with desired style:
STYLE=formal ./run.sh

# Use different models
MODEL=mistral-7b STYLE=business ./run.sh

# Keep original text in output for comparison
KEEP_ORIGINAL=true STYLE=formal ./run.sh

# Custom prompts
STYLE="Rewrite this to be more empathetic" ./run.sh
```

### Output:

Files are saved to `~/out/` with style suffix (e.g., `document_formal.txt`)

Use `KEEP_ORIGINAL=true` to include the original text before the transformation with clear delimiters for easy extraction

See `text-restyle/README.md` for detailed examples and options.

## Requirements

- Podman (or Docker with minor script modifications)
- Input files in supported formats
- Sufficient disk space for output files
- For Whisper: ~1-3GB RAM depending on model size

## Container Structure

```
ffmpeg-base/          # Base Alpine image with ffmpeg & exiftool
├── ts2mp4/           # TS to MP4 converter
├── mts2mp4/          # MTS to MP4 converter
├── timelapse-stich/  # JPG/PNG sequence to timelapse video
├── audio-extract/    # Extract audio tracks from videos
└── whisper-transcribe/ # AI transcription using OpenAI Whisper
```

## Troubleshooting

**Containers not found?**
Run `make build` or `./convert.sh` will auto-build them.

**Permission errors?**
Containers run as root (user 0) to ensure write access to output directory.

**Files being skipped?**
Converters skip existing output files to avoid re-processing. Delete the output file to re-convert.

**Model download fails (corporate proxy)?**
Some tools (whisper, text-restyle) download AI models on first run. If your corporate proxy blocks these downloads:
- See `whisper-transcribe/README.md` for Whisper model manual download
- See `text-restyle/README.md` for LLM model manual download

## Examples

```bash
# Convert all TS files in current directory
./convert.sh ts2mp4 .

# Convert MTS files from camera SD card
./convert.sh mts2mp4 /media/sdcard/DCIM ~/Videos/converted

# Create timelapse from photos
./convert.sh timelapse ~/Photos/sunset-sequence ~/Videos/timelapses

# Extract audio from videos (handles multiple audio streams automatically)
./convert.sh audio-extract ~/Videos/movies ~/Music/soundtracks

# Transcribe videos to text and subtitles
./convert.sh whisper ~/Videos/interviews ./transcripts

# Transcribe with specific Whisper model (tiny/base/small/medium/large)
WHISPER_MODEL=small ./convert.sh whisper ~/Videos/lectures ./transcripts

# Transcribe in Spanish
WHISPER_LANGUAGE=es ./convert.sh whisper ~/Videos/spanish ./transcripts

# Restyle text files (uses local Phi-3 model from models/ directory)
STYLE=formal ./convert.sh text-restyle ~/Documents/drafts ./output
STYLE=business ./convert.sh text-restyle ~/Documents/emails ./output

# Download and use different model
MODEL=llama3-8b STYLE=diplomatic ./convert.sh text-restyle ~/Documents/letters ./output

# Download and use smaller/faster model
MODEL=tinyllama STYLE=formal ./convert.sh text-restyle ~/Documents/emails ./output
```
