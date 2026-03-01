#!/bin/bash
# Style presets: formal, informal, official, business, diplomatic, academic, simple, technical
# Or provide a custom prompt like: "Rewrite this to be more friendly and approachable"
STYLE=${STYLE:-formal}

# Model to use (default: local)
# Options: local (uses any .gguf in models/), llama3-8b, mistral-7b, phi3-mini, tinyllama
MODEL=${MODEL:-local}

# Output suffix (default: _<style>)
OUTPUT_SUFFIX=${OUTPUT_SUFFIX:-_${STYLE}}

# Keep original text in output (default: false)
# Set to true/1/yes to include original text before transformation with clear delimiters
KEEP_ORIGINAL=${KEEP_ORIGINAL:-false}

# Get the parent directory (ffmpeg-normalizer root)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PARENT_DIR="$(dirname "$SCRIPT_DIR")"

podman run --rm \
    -v "$SCRIPT_DIR":/data \
    -v "$HOME/out":/out \
    -v "$PARENT_DIR/models":/models:z \
    -e STYLE="$STYLE" \
    -e MODEL=$MODEL \
    -e OUTPUT_SUFFIX="$OUTPUT_SUFFIX" \
    -e KEEP_ORIGINAL="$KEEP_ORIGINAL" \
    text-restyle
