#!/bin/bash

TOTAL_START=$(date +%s)
PROCESSED=0
SKIPPED=0

find /data/ -type f -iname "*.MTS" -print0 | while IFS= read -r -d '' file; do
    fname=$(basename "${file}")
    output="/out/${fname%.*}.mp4"

    if [ ! -e "$output" ]; then
        FILE_START=$(date +%s)
        echo "Processing: $fname"
        ffmpeg -n -i "${file}" -map_metadata 0 -movflags use_metadata_tags -c:v copy -c:a aac -strict experimental -b:a 128k "${output}"
        exiftool -tagsFromFile "${file}" "${output}"
        FILE_END=$(date +%s)
        FILE_TIME=$((FILE_END - FILE_START))
        echo "  ✓ Completed in ${FILE_TIME}s"
        PROCESSED=$((PROCESSED + 1))
    else
        echo "Skipping: $fname (already exists)"
        SKIPPED=$((SKIPPED + 1))
    fi
done

exiftool "-filemodifydate<datetimeoriginal" "-filecreatedate<datetimeoriginal" /out/*.mp4 2>/dev/null
rm -rf /out/*_original 2>/dev/null

TOTAL_END=$(date +%s)
TOTAL_TIME=$((TOTAL_END - TOTAL_START))
MINUTES=$((TOTAL_TIME / 60))
SECONDS=$((TOTAL_TIME % 60))

echo ""
echo "Summary:"
echo "  Processed: $PROCESSED files"
echo "  Skipped: $SKIPPED files"
if [ $MINUTES -gt 0 ]; then
    echo "  Total time: ${MINUTES}m ${SECONDS}s"
else
    echo "  Total time: ${SECONDS}s"
fi
