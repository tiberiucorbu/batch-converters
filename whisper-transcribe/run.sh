#!/bin/bash
# Default to 'base' model for good balance of speed and accuracy on CPU
# Options: tiny, base, small, medium, large
WHISPER_MODEL=${WHISPER_MODEL:-base}

podman run --rm \
    -v $(realpath .):/data \
    -v $(realpath ~)/out:/out \
    -e WHISPER_MODEL=$WHISPER_MODEL \
    -e OUTPUT_FORMATS=${OUTPUT_FORMATS:-txt,srt} \
    -e WHISPER_LANGUAGE=${WHISPER_LANGUAGE:-} \
    --user 0 \
    whisper-transcribe
