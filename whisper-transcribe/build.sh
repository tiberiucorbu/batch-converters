#!/bin/bash
echo "Building Whisper transcription container..."
echo "Note: This will download Python packages and may take a few minutes"
podman build --tls-verify=false -t whisper-transcribe .
