#!/bin/bash

set -e

echo "Building all containers..."
echo ""

# Build base image with TLS verification disabled
echo "Building ffmpeg-base..."
cd ffmpeg-base
podman build --tls-verify=false -t ffmpeg-base .
cd ..
echo "✓ ffmpeg-base built"
echo ""

# Build ts2mp4
echo "Building ts2mp4..."
cd ts2mp4
podman build --tls-verify=false -t ts2mp4 .
cd ..
echo "✓ ts2mp4 built"
echo ""

# Build mts2mp4
echo "Building mts2mp4..."
cd mts2mp4
podman build --tls-verify=false -t mts2mp4 .
cd ..
echo "✓ mts2mp4 built"
echo ""

# Build timelapse-stich
echo "Building timelapse-stich..."
cd timelapse-stich
podman build --tls-verify=false -t timelapse-stich .
cd ..
echo "✓ timelapse-stich built"
echo ""

# Build audio-extract
echo "Building audio-extract..."
cd audio-extract
podman build --tls-verify=false -t audio-extract .
cd ..
echo "✓ audio-extract built"
echo ""

# Build whisper-transcribe
echo "Building whisper-transcribe (this may take a few minutes)..."
cd whisper-transcribe
podman build --tls-verify=false -t whisper-transcribe .
cd ..
echo "✓ whisper-transcribe built"
echo ""

# Build photo-to-gpx
echo "Building photo-to-gpx..."
cd photo-to-gpx
podman build --tls-verify=false -t photo-to-gpx .
cd ..
echo "✓ photo-to-gpx built"
echo ""

# Build text-restyle
echo "Building text-restyle..."
cd text-restyle
podman build --tls-verify=false -t text-restyle .
cd ..
echo "✓ text-restyle built"
echo ""

echo "All containers built successfully!"
