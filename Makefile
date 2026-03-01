.PHONY: help build build-base build-ts2mp4 build-mts2mp4 build-timelapse build-audio-extract build-whisper build-photo-to-gpx build-text-restyle clean

# Default target
help:
	@echo "FFmpeg Media Converter - Available commands:"
	@echo ""
	@echo "Building:"
	@echo "  make build             - Build all containers"
	@echo "  make build-base        - Build base ffmpeg container"
	@echo "  make build-ts2mp4      - Build TS to MP4 converter"
	@echo "  make build-mts2mp4     - Build MTS to MP4 converter"
	@echo "  make build-timelapse   - Build timelapse stitcher"
	@echo "  make build-audio-extract - Build audio extractor"
	@echo "  make build-whisper     - Build Whisper transcriber"
	@echo "  make build-photo-to-gpx - Build photo to GPX converter"
	@echo "  make build-text-restyle - Build Ollama text restyler"
	@echo ""
	@echo "Converting (examples):"
	@echo "  make ts2mp4 INPUT=/path/to/videos [OUTPUT=./output]"
	@echo "  make mts2mp4 INPUT=/path/to/videos [OUTPUT=./output]"
	@echo "  make timelapse INPUT=/path/to/images [OUTPUT=./output]"
	@echo "  make audio-extract INPUT=/path/to/videos [OUTPUT=./output]"
	@echo "  make whisper INPUT=/path/to/videos [OUTPUT=./output] [WHISPER_MODEL=base]"
	@echo "  make photo-to-gpx INPUT=/path/to/photos [OUTPUT=./output]"
	@echo "  make text-restyle INPUT=/path/to/texts [OUTPUT=./output] [STYLE=formal]"
	@echo ""
	@echo "Cleaning:"
	@echo "  make clean             - Remove all container images"
	@echo ""
	@echo "For more details, use: ./convert.sh"

# Build targets
build: build-base build-ts2mp4 build-mts2mp4 build-timelapse build-audio-extract build-whisper build-photo-to-gpx build-text-restyle

build-base:
	@cd ffmpeg-base && bash build.sh

build-ts2mp4: build-base
	@cd ts2mp4 && bash build.sh

build-mts2mp4: build-base
	@cd mts2mp4 && bash build.sh

build-timelapse: build-base
	@cd timelapse-stich && bash build.sh

build-audio-extract: build-base
	@cd audio-extract && bash build.sh

build-whisper:
	@cd whisper-transcribe && bash build.sh

build-photo-to-gpx:
	@cd photo-to-gpx && bash build.sh

build-text-restyle:
	@cd text-restyle && bash build.sh

# Converter targets
INPUT ?= .
OUTPUT ?= ./output

ts2mp4: build-ts2mp4
	@./convert.sh ts2mp4 "$(INPUT)" "$(OUTPUT)"

mts2mp4: build-mts2mp4
	@./convert.sh mts2mp4 "$(INPUT)" "$(OUTPUT)"

timelapse: build-timelapse
	@./convert.sh timelapse "$(INPUT)" "$(OUTPUT)"

audio-extract: build-audio-extract
	@./convert.sh audio-extract "$(INPUT)" "$(OUTPUT)"

whisper: build-whisper
	@WHISPER_MODEL=$(WHISPER_MODEL) ./convert.sh whisper "$(INPUT)" "$(OUTPUT)"

photo-to-gpx: build-photo-to-gpx
	@./convert.sh photo-to-gpx "$(INPUT)" "$(OUTPUT)"

text-restyle: build-text-restyle
	@STYLE=$(STYLE) MODEL=$(MODEL) ./convert.sh text-restyle "$(INPUT)" "$(OUTPUT)"

# Clean target
clean:
	@echo "Removing container images..."
	-@podman rmi -f ts2mp4 mts2mp4 timelapse-stich audio-extract whisper-transcribe photo-to-gpx text-restyle ffmpeg-base 2>/dev/null || true
	@echo "Done!"
