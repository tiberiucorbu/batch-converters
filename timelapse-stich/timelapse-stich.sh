#!/bin/bash

set -e

START_TIME=$(date +%s)

# Count image files
jpg_count=$(find /data -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" \) | wc -l)
png_count=$(find /data -maxdepth 1 -type f -iname "*.png" | wc -l)

echo "Found $jpg_count JPG files and $png_count PNG files"

if [ "$jpg_count" -eq 0 ] && [ "$png_count" -eq 0 ]; then
    echo "Error: No JPG or PNG files found in /data"
    exit 1
fi

# Determine which pattern to use (use whichever has more files)
if [ "$png_count" -gt "$jpg_count" ]; then
    PATTERN="/data/*.png"
    PATTERN_ALT="/data/*.PNG"
    FIRST_FILE=$(find /data -maxdepth 1 -type f -iname "*.png" | sort | head -1)
    echo "Using PNG files (more PNG than JPG)"
else
    PATTERN="/data/*.jpg"
    PATTERN_ALT="/data/*.JPG"
    FIRST_FILE=$(find /data -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" \) | sort | head -1)
    echo "Using JPG files"
fi

echo "First file: $FIRST_FILE"

# Get timestamp from first file, fallback to current date if no EXIF data
EXIF_DATE=$(exiftool -T -d "%Y%m%d_%H%M%S" -createdate "$FIRST_FILE" 2>/dev/null)
if [ -z "$EXIF_DATE" ] || [ "$EXIF_DATE" = "-" ]; then
    TIMESTAMP_FILENAME=$(date +%Y%m%d_%H%M%S)
    TIMESTAMP_ISO=$(date +%Y%m%d%H%M.%S)
else
    TIMESTAMP_FILENAME="$EXIF_DATE"
    TIMESTAMP_ISO=$(exiftool -T -d "%Y%m%d%H%M.%S" -createdate "$FIRST_FILE" 2>/dev/null)
fi

out="/out/${TIMESTAMP_FILENAME}_timelapse.mp4"
echo "Output: $out"
echo "Timestamp: $TIMESTAMP_FILENAME"

# Create timelapse
echo "Creating timelapse video..."
ffmpeg -y -framerate 30 -pattern_type glob -i "$PATTERN" -s:v 1440x1080 -c:v libx264 -crf 17 -pix_fmt yuv420p "$out" 2>&1 || \
ffmpeg -y -framerate 30 -pattern_type glob -i "$PATTERN_ALT" -s:v 1440x1080 -c:v libx264 -crf 17 -pix_fmt yuv420p "$out" 2>&1

if [ -f "$out" ]; then
    echo "Copying metadata..."
    exiftool -overwrite_original -tagsFromFile "$FIRST_FILE" "$out" 2>/dev/null || true
    touch -a -d "$TIMESTAMP_ISO" "$out" 2>/dev/null || true
    touch -m -t "$TIMESTAMP_ISO" "$out" 2>/dev/null || true

    END_TIME=$(date +%s)
    TOTAL_TIME=$((END_TIME - START_TIME))
    MINUTES=$((TOTAL_TIME / 60))
    SECONDS=$((TOTAL_TIME % 60))

    echo ""
    echo "✓ Timelapse created successfully: $(basename "$out")"
    echo "  Processed: $((jpg_count + png_count)) images"
    if [ $MINUTES -gt 0 ]; then
        echo "  Total time: ${MINUTES}m ${SECONDS}s"
    else
        echo "  Total time: ${SECONDS}s"
    fi
else
    echo "Error: Failed to create timelapse"
    exit 1
fi
