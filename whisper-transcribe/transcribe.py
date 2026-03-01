#!/usr/bin/env python3

import whisper
import os
import sys
import time
from pathlib import Path
import json
import ssl
import urllib.request

# Disable SSL verification for corporate proxies
ssl._create_default_https_context = ssl._create_unverified_context

def format_timestamp(seconds):
    """Convert seconds to SRT timestamp format (HH:MM:SS,mmm)"""
    hours = int(seconds // 3600)
    minutes = int((seconds % 3600) // 60)
    secs = int(seconds % 60)
    millis = int((seconds % 1) * 1000)
    return f"{hours:02d}:{minutes:02d}:{secs:02d},{millis:03d}"

def save_srt(segments, output_path):
    """Save transcription as SRT subtitle file"""
    with open(output_path, 'w', encoding='utf-8') as f:
        for i, segment in enumerate(segments, 1):
            start = format_timestamp(segment['start'])
            end = format_timestamp(segment['end'])
            text = segment['text'].strip()
            f.write(f"{i}\n")
            f.write(f"{start} --> {end}\n")
            f.write(f"{text}\n\n")

def save_txt(text, output_path):
    """Save transcription as plain text"""
    with open(output_path, 'w', encoding='utf-8') as f:
        f.write(text.strip())
        f.write('\n')

def save_json(result, output_path):
    """Save full transcription result as JSON"""
    with open(output_path, 'w', encoding='utf-8') as f:
        json.dump(result, f, ensure_ascii=False, indent=2)

def main():
    total_start = time.time()
    processed = 0
    skipped = 0

    # Get model size from environment variable (default: base)
    model_size = os.environ.get('WHISPER_MODEL', 'base')

    # Get output format from environment variable (default: txt,srt)
    output_formats = os.environ.get('OUTPUT_FORMATS', 'txt,srt').split(',')

    # Get language (default: auto-detect)
    language = os.environ.get('WHISPER_LANGUAGE', None)

    # Get task (default: transcribe)
    task = os.environ.get('WHISPER_TASK', 'transcribe')

    print(f"Loading Whisper model: {model_size}")
    print(f"Output formats: {', '.join(output_formats)}")
    print(f"Task: {task}")
    if language:
        print(f"Language: {language}")
    else:
        print("Language: auto-detect")
    print()

    model = whisper.load_model(model_size)

    # Find all media files in /data
    data_dir = Path('/data')
    media_extensions = ['.mp4', '.mkv', '.avi', '.mov', '.mts', '.ts', '.m4v', '.webm',
                       '.mp3', '.m4a', '.wav', '.flac', '.ogg', '.opus', '.aac']

    media_files = []
    for ext in media_extensions:
        media_files.extend(data_dir.glob(f'*{ext}'))
        media_files.extend(data_dir.glob(f'*{ext.upper()}'))

    media_files = sorted(set(media_files))

    if not media_files:
        print("Error: No media files found in /data")
        sys.exit(1)

    print(f"Found {len(media_files)} media file(s)\n")

    for media_file in media_files:
        file_start = time.time()
        print(f"Processing: {media_file.name}")

        base_name = media_file.stem
        output_base = Path('/out') / base_name

        # Check if already transcribed
        txt_exists = Path(f'{output_base}.txt').exists()
        srt_exists = Path(f'{output_base}.srt').exists()

        if txt_exists and srt_exists:
            print(f"  Already transcribed, skipping")
            skipped += 1
            continue

        try:
            # Transcribe
            print(f"  Transcribing... (this may take a while on CPU)")

            transcribe_options = {
                'verbose': False,
                'task': task
            }

            if language:
                transcribe_options['language'] = language

            result = model.transcribe(str(media_file), **transcribe_options)

            detected_lang = result.get('language', 'unknown')
            print(f"  Detected language: {detected_lang}")

            # Save in requested formats
            if 'txt' in output_formats:
                txt_path = f'{output_base}.txt'
                save_txt(result['text'], txt_path)
                print(f"  ✓ Saved text: {Path(txt_path).name}")

            if 'srt' in output_formats:
                srt_path = f'{output_base}.srt'
                save_srt(result['segments'], srt_path)
                print(f"  ✓ Saved subtitles: {Path(srt_path).name}")

            if 'json' in output_formats:
                json_path = f'{output_base}.json'
                save_json(result, json_path)
                print(f"  ✓ Saved JSON: {Path(json_path).name}")

            file_end = time.time()
            file_time = file_end - file_start
            minutes = int(file_time // 60)
            seconds = int(file_time % 60)
            if minutes > 0:
                print(f"  Completed in {minutes}m {seconds}s")
            else:
                print(f"  Completed in {seconds}s")
            processed += 1

        except Exception as e:
            print(f"  ✗ Error: {e}")
            continue

        print()

    total_end = time.time()
    total_time = total_end - total_start
    total_minutes = int(total_time // 60)
    total_seconds = int(total_time % 60)

    print("Summary:")
    print(f"  Processed: {processed} files")
    print(f"  Skipped: {skipped} files")
    if total_minutes > 0:
        print(f"  Total time: {total_minutes}m {total_seconds}s")
    else:
        print(f"  Total time: {total_seconds}s")

if __name__ == '__main__':
    main()
