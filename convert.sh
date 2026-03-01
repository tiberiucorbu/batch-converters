#!/bin/bash

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Start timing
START_TIME=$(date +%s)

# Function to print usage
usage() {
    echo "Usage: $0 <converter> <input_dir> [output_dir]"
    echo ""
    echo "Converters:"
    echo "  ts2mp4          - Convert TS/MTS video files to MP4"
    echo "  mts2mp4         - Convert MTS video files to MP4 (same as ts2mp4)"
    echo "  timelapse       - Create timelapse video from JPG images"
    echo "  audio-extract   - Extract audio tracks from video files"
    echo "  whisper         - Transcribe audio/video to text using Whisper AI"
    echo "  photo-to-gpx    - Create GPX track from geotagged photos"
    echo "  text-restyle    - Restyle text files using local LLMs (llama.cpp)"
    echo ""
    echo "Arguments:"
    echo "  input_dir       - Directory containing input files"
    echo "  output_dir      - Directory for output files (default: ./output)"
    echo ""
    echo "Examples:"
    echo "  $0 ts2mp4 /path/to/videos"
    echo "  $0 timelapse ./photos ./my-output"
    echo "  $0 mts2mp4 . ~/Videos/converted"
    echo "  $0 audio-extract /path/to/videos"
    echo "  $0 whisper /path/to/videos"
    echo "  $0 photo-to-gpx /path/to/photos"
    echo "  $0 text-restyle /path/to/texts"
    echo "  STYLE=formal $0 text-restyle /path/to/texts"
    exit 1
}

# Function to check if image exists
check_image() {
    local image=$1
    if ! podman image exists "$image" 2>/dev/null; then
        return 1
    fi
    return 0
}

# Function to build image
build_image() {
    local image=$1
    local dir=$2

    echo -e "${YELLOW}Building $image container...${NC}"
    cd "$dir"
    bash build.sh
    cd - > /dev/null
    echo -e "${GREEN}✓ $image built successfully${NC}"
}

# Function to ensure image is built
ensure_image() {
    local image=$1
    local dir=$2

    if ! check_image "$image"; then
        echo -e "${YELLOW}Image $image not found. Building...${NC}"
        build_image "$image" "$dir"
    fi
}

# Check arguments
if [ $# -lt 2 ]; then
    usage
fi

CONVERTER=$1
INPUT_DIR=$2
OUTPUT_DIR=${3:-./output}

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Convert to absolute paths
INPUT_DIR=$(realpath "$INPUT_DIR")
OUTPUT_DIR=$(realpath "$OUTPUT_DIR")

# Create output directory if it doesn't exist
mkdir -p "$OUTPUT_DIR"

# Ensure base image exists (except for converters that don't need it)
if [ "$CONVERTER" != "text-restyle" ]; then
    ensure_image "ffmpeg-base" "$SCRIPT_DIR/ffmpeg-base"
fi

# Run the appropriate converter
case "$CONVERTER" in
    ts2mp4|mts2mp4)
        if [ "$CONVERTER" = "mts2mp4" ]; then
            IMAGE="mts2mp4"
            DIR="$SCRIPT_DIR/mts2mp4"
        else
            IMAGE="ts2mp4"
            DIR="$SCRIPT_DIR/ts2mp4"
        fi

        ensure_image "$IMAGE" "$DIR"

        echo -e "${GREEN}Converting video files...${NC}"
        echo "Input:  $INPUT_DIR"
        echo "Output: $OUTPUT_DIR"

        MSYS_NO_PATHCONV=1 podman run --rm \
            -v "$INPUT_DIR":/data \
            -v "$OUTPUT_DIR":/out \
            --user 0 \
            "$IMAGE"
        ;;

    timelapse)
        ensure_image "timelapse-stich" "$SCRIPT_DIR/timelapse-stich"

        echo -e "${GREEN}Creating timelapse video...${NC}"
        echo "Input:  $INPUT_DIR"
        echo "Output: $OUTPUT_DIR"

        MSYS_NO_PATHCONV=1 podman run --rm \
            -v "$INPUT_DIR":/data \
            -v "$OUTPUT_DIR":/out \
            --user 0 \
            timelapse-stich
        ;;

    audio-extract)
        ensure_image "audio-extract" "$SCRIPT_DIR/audio-extract"

        echo -e "${GREEN}Extracting audio from videos...${NC}"
        echo "Input:  $INPUT_DIR"
        echo "Output: $OUTPUT_DIR"

        MSYS_NO_PATHCONV=1 podman run --rm \
            -v "$INPUT_DIR":/data \
            -v "$OUTPUT_DIR":/out \
            --user 0 \
            audio-extract
        ;;

    whisper)
        ensure_image "whisper-transcribe" "$SCRIPT_DIR/whisper-transcribe"

        # Get optional environment variables
        WHISPER_MODEL=${WHISPER_MODEL:-base}
        OUTPUT_FORMATS=${OUTPUT_FORMATS:-txt,srt}
        WHISPER_LANGUAGE=${WHISPER_LANGUAGE:-}
        WHISPER_TASK=${WHISPER_TASK:-transcribe}

        echo -e "${GREEN}Transcribing with Whisper AI...${NC}"
        echo "Input:  $INPUT_DIR"
        echo "Output: $OUTPUT_DIR"
        echo "Model:  $WHISPER_MODEL"
        if [ -n "$WHISPER_LANGUAGE" ]; then
            echo "Language: $WHISPER_LANGUAGE"
        fi
        echo ""
        echo "Note: This may take a while on CPU (roughly 3-5x the audio duration)"

        MSYS_NO_PATHCONV=1 podman run --rm \
            -v "$INPUT_DIR":/data \
            -v "$OUTPUT_DIR":/out \
            -e WHISPER_MODEL="$WHISPER_MODEL" \
            -e OUTPUT_FORMATS="$OUTPUT_FORMATS" \
            -e WHISPER_LANGUAGE="$WHISPER_LANGUAGE" \
            -e WHISPER_TASK="$WHISPER_TASK" \
            --user 0 \
            whisper-transcribe
        ;;

    photo-to-gpx)
        ensure_image "photo-to-gpx" "$SCRIPT_DIR/photo-to-gpx"

        echo -e "${GREEN}Creating GPX track from photos...${NC}"
        echo "Input:  $INPUT_DIR"
        echo "Output: $OUTPUT_DIR"

        MSYS_NO_PATHCONV=1 podman run --rm \
            -v "$INPUT_DIR":/data \
            -v "$OUTPUT_DIR":/out \
            --user 0 \
            photo-to-gpx
        ;;

    text-restyle)
        ensure_image "text-restyle" "$SCRIPT_DIR/text-restyle"

        # Get optional environment variables
        STYLE=${STYLE:-formal}
        MODEL=${MODEL:-local}
        OUTPUT_SUFFIX=${OUTPUT_SUFFIX:-_${STYLE}}
        KEEP_ORIGINAL=${KEEP_ORIGINAL:-false}

        echo -e "${GREEN}Restyling text with llama.cpp...${NC}"
        echo "Input:  $INPUT_DIR"
        echo "Output: $OUTPUT_DIR"
        echo "Style:  $STYLE"
        echo "Model:  $MODEL"

        if [ "$MODEL" = "local" ]; then
            echo ""
            echo "Using local Phi-3-mini model (2.92 GB, Q6_K)"
            echo "Model location: $SCRIPT_DIR/models/"
        else
            echo ""
            echo "Note: Will download model (~700MB-4GB) if not cached"
        fi

        MSYS_NO_PATHCONV=1 podman run --rm \
            -v "$INPUT_DIR":/data \
            -v "$OUTPUT_DIR":/out \
            -v "$SCRIPT_DIR/models":/models:z \
            -e STYLE="$STYLE" \
            -e MODEL="$MODEL" \
            -e OUTPUT_SUFFIX="$OUTPUT_SUFFIX" \
            -e KEEP_ORIGINAL="$KEEP_ORIGINAL" \
            text-restyle
        ;;

    *)
        echo -e "${RED}Error: Unknown converter '$CONVERTER'${NC}"
        echo ""
        usage
        ;;
esac

echo -e "${GREEN}✓ Done!${NC}"
echo ""

# Calculate and display elapsed time
END_TIME=$(date +%s)
ELAPSED=$((END_TIME - START_TIME))
MINUTES=$((ELAPSED / 60))
SECONDS=$((ELAPSED % 60))

if [ $MINUTES -gt 0 ]; then
    echo -e "${BLUE}Total time: ${MINUTES}m ${SECONDS}s${NC}"
else
    echo -e "${BLUE}Total time: ${SECONDS}s${NC}"
fi
