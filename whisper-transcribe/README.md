# Whisper Transcription

Batch transcription tool using OpenAI's Whisper AI model. Converts audio/video to text in 99+ languages.

## Prerequisites

**Podman** - that's it!

**Note:** Whisper models are automatically downloaded on first run (~140MB-2.9GB depending on model). Runs entirely offline after initial download.

## Setup

Build the Docker image:

```bash
cd whisper-transcribe
./build.sh
```

## Usage

### Basic Usage

Place your audio/video files in the `whisper-transcribe` directory and run:

```bash
./run.sh
```

Output files (`.txt` and `.srt`) will be saved to `~/out/`.

### Model Sizes

Choose based on speed vs accuracy trade-off:

- **tiny** - ~75MB, fastest, decent accuracy
- **base** - ~140MB, good balance (default, recommended for CPU)
- **small** - ~460MB, better accuracy, slower
- **medium** - ~1.5GB, high accuracy, much slower on CPU
- **large** - ~2.9GB, best accuracy, very slow on CPU

```bash
# Use tiny model (fastest)
WHISPER_MODEL=tiny ./run.sh

# Use small model (better quality)
WHISPER_MODEL=small ./run.sh
```

### Language Options

```bash
# Auto-detect language (default)
./run.sh

# Force specific language (faster, more accurate)
WHISPER_LANGUAGE=en ./run.sh
WHISPER_LANGUAGE=es ./run.sh
WHISPER_LANGUAGE=fr ./run.sh
WHISPER_LANGUAGE=ro ./run.sh
```

### Output Formats

```bash
# Text only
OUTPUT_FORMATS=txt ./run.sh

# Subtitles only
OUTPUT_FORMATS=srt ./run.sh

# Both text and subtitles (default)
OUTPUT_FORMATS=txt,srt ./run.sh

# All formats including JSON
OUTPUT_FORMATS=txt,srt,json ./run.sh
```

### Translate to English

Transcribe audio in any language and translate to English:

```bash
WHISPER_TASK=translate ./run.sh
```

## Supported File Types

- Video: `.mp4`, `.mkv`, `.avi`, `.mov`, `.mts`, `.ts`, `.m4v`, `.webm`
- Audio: `.mp3`, `.m4a`, `.wav`, `.flac`, `.ogg`, `.opus`, `.aac`

## Examples

```bash
# Transcribe English videos with base model
cd whisper-transcribe
WHISPER_MODEL=base WHISPER_LANGUAGE=en ./run.sh

# Transcribe Romanian audio with small model
WHISPER_MODEL=small WHISPER_LANGUAGE=ro ./run.sh

# Mixed language (auto-detect)
./run.sh

# High accuracy transcription
WHISPER_MODEL=medium ./run.sh
```

## Performance

Processing time is roughly **3-5x the audio duration** on CPU:
- 10-minute audio = ~30-50 minutes processing
- Smaller models are faster but less accurate
- GPU support would make this much faster (not included in this container)

## Troubleshooting

### First run is slow

The first time you run with a new model, it needs to download ~140MB-2.9GB. Subsequent runs are much faster as the model is cached.

### Out of memory

If you get memory errors, use a smaller model:
- Try `WHISPER_MODEL=tiny` or `WHISPER_MODEL=base`

### Cannot download models (corporate proxy)

If automatic download fails due to corporate proxy/firewall blocking OpenAI servers:

#### Manual Download

1. **Download the model file** on a different network or computer:

**Whisper Model URLs:**
- **tiny**: https://openaipublic.azureedge.net/main/whisper/tiny.pt (~75MB)
- **base**: https://openaipublic.azureedge.net/main/whisper/base.pt (~140MB)
- **small**: https://openaipublic.azureedge.net/main/whisper/small.pt (~460MB)
- **medium**: https://openaipublic.azureedge.net/main/whisper/medium.pt (~1.5GB)
- **large**: https://openaipublic.azureedge.net/main/whisper/large-v2.pt (~2.9GB)

2. **Copy to podman volume:**

```bash
# Create temporary container and copy model file
podman run --rm -v whisper-models:/root/.cache/whisper -v /path/to/downloaded/model:/host alpine sh -c "cp /host/base.pt /root/.cache/whisper/"

# Example for Windows:
podman run --rm -v whisper-models:/root/.cache/whisper -v C:/Users/yourname/Downloads:/host alpine sh -c "cp /host/base.pt /root/.cache/whisper/"
```

3. **Verify the model is in place:**

```bash
podman run --rm -v whisper-models:/root/.cache/whisper alpine ls -lh /root/.cache/whisper/
```

4. **Run normally:**

```bash
WHISPER_MODEL=base ./run.sh
```

The script will detect the pre-downloaded model and skip the download step.

### Alternative: Bundle model in container

If you frequently rebuild containers and can't download models, you can modify the Dockerfile to include the model:

```dockerfile
# Add after the pip install line:
RUN mkdir -p /root/.cache/whisper
COPY base.pt /root/.cache/whisper/base.pt
```

Then rebuild:
```bash
./build.sh
```

## Architecture

- **Container-based**: Runs in isolated Podman container
- **Batch processing**: Processes all media files in current directory
- **Preserves originals**: Original files remain untouched
- **Caching**: Models are cached in `whisper-models` volume for reuse
- **Offline**: Works completely offline after models are downloaded

## Supported Languages

Whisper supports 99+ languages including:

English, Spanish, French, German, Italian, Portuguese, Dutch, Russian, Chinese, Japanese, Korean, Arabic, Hindi, Turkish, Polish, Ukrainian, Romanian, Czech, Swedish, Danish, Finnish, Norwegian, Greek, Hungarian, Thai, Vietnamese, Indonesian, Malay, Filipino, and many more.

For a complete list, see: https://github.com/openai/whisper#available-models-and-languages
