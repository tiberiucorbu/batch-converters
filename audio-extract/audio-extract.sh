#!/bin/bash

set -e

TOTAL_START=$(date +%s)
PROCESSED=0
SKIPPED=0
EXTRACTED_STREAMS=0

# Count video files
video_count=$(find /data -maxdepth 1 -type f \( -iname "*.mp4" -o -iname "*.mkv" -o -iname "*.avi" -o -iname "*.mov" -o -iname "*.mts" -o -iname "*.ts" -o -iname "*.m4v" -o -iname "*.webm" \) | wc -l)

echo "Found $video_count video files"

if [ "$video_count" -eq 0 ]; then
    echo "Error: No video files found in /data"
    exit 1
fi

# Process each video file
find /data -maxdepth 1 -type f \( -iname "*.mp4" -o -iname "*.mkv" -o -iname "*.avi" -o -iname "*.mov" -o -iname "*.mts" -o -iname "*.ts" -o -iname "*.m4v" -o -iname "*.webm" \) -print0 | while IFS= read -r -d '' file; do
    fname=$(basename "${file}")
    base="${fname%.*}"

    FILE_START=$(date +%s)
    echo ""
    echo "Processing: $fname"

    # Get audio stream info
    audio_streams=$(ffprobe -v error -select_streams a -show_entries stream=index,codec_name,channels,channel_layout -of csv=p=0 "${file}" 2>/dev/null)

    if [ -z "$audio_streams" ]; then
        echo "  No audio streams found, skipping"
        continue
    fi

    # Count audio streams
    stream_count=$(echo "$audio_streams" | wc -l)
    echo "  Found $stream_count audio stream(s)"

    # Extract each audio stream
    stream_index=0
    while IFS= read -r stream_info; do
        # Parse stream info: stream_index,codec,channels,layout
        IFS=',' read -r idx codec channels layout <<< "$stream_info"

        echo "  Stream $idx: $codec, $channels channel(s) ($layout)"

        # Determine output format based on codec
        case "$codec" in
            aac)
                ext="m4a"
                codec_opts="-c:a copy"
                ;;
            mp3)
                ext="mp3"
                codec_opts="-c:a copy"
                ;;
            opus)
                ext="opus"
                codec_opts="-c:a copy"
                ;;
            vorbis)
                ext="ogg"
                codec_opts="-c:a copy"
                ;;
            flac)
                ext="flac"
                codec_opts="-c:a copy"
                ;;
            pcm*|wav)
                ext="wav"
                codec_opts="-c:a pcm_s16le"
                ;;
            *)
                # Default: convert to AAC in M4A container
                ext="m4a"
                codec_opts="-c:a aac -b:a 192k"
                ;;
        esac

        # Build output filename
        if [ "$stream_count" -eq 1 ]; then
            output="/out/${base}.${ext}"
        else
            output="/out/${base}_audio${idx}.${ext}"
        fi

        if [ -e "$output" ]; then
            echo "    Output exists, skipping: $(basename "$output")"
            SKIPPED=$((SKIPPED + 1))
        else
            echo "    Extracting to: $(basename "$output")"
            ffmpeg -y -i "${file}" -map 0:a:$stream_index $codec_opts -vn "$output" 2>&1 | grep -E "(Duration|time=|error)" || true

            if [ -f "$output" ]; then
                echo "    ✓ Extracted successfully"
                EXTRACTED_STREAMS=$((EXTRACTED_STREAMS + 1))
            else
                echo "    ✗ Failed to extract"
            fi
        fi

        stream_index=$((stream_index + 1))
    done <<< "$audio_streams"

    FILE_END=$(date +%s)
    FILE_TIME=$((FILE_END - FILE_START))
    echo "  Completed in ${FILE_TIME}s"
    PROCESSED=$((PROCESSED + 1))
done

TOTAL_END=$(date +%s)
TOTAL_TIME=$((TOTAL_END - TOTAL_START))
MINUTES=$((TOTAL_TIME / 60))
SECONDS=$((TOTAL_TIME % 60))

echo ""
echo "Summary:"
echo "  Videos processed: $PROCESSED"
echo "  Audio streams extracted: $EXTRACTED_STREAMS"
echo "  Streams skipped: $SKIPPED"
if [ $MINUTES -gt 0 ]; then
    echo "  Total time: ${MINUTES}m ${SECONDS}s"
else
    echo "  Total time: ${SECONDS}s"
fi
