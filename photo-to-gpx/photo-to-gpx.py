#!/usr/bin/env python3

import os
import json
import subprocess
import time
from pathlib import Path
from datetime import datetime
import xml.etree.ElementTree as ET
from xml.dom import minidom

def get_image_metadata(image_path):
    """Extract GPS and timestamp metadata from image using exiftool"""
    try:
        result = subprocess.run(
            ['exiftool', '-json', '-GPSLatitude', '-GPSLongitude', '-GPSAltitude',
             '-DateTimeOriginal', '-CreateDate', '-ModifyDate', str(image_path)],
            capture_output=True,
            text=True,
            check=True
        )

        data = json.loads(result.stdout)[0]

        # Extract GPS coordinates
        lat = data.get('GPSLatitude')
        lon = data.get('GPSLongitude')
        alt = data.get('GPSAltitude')

        # Try multiple date fields
        timestamp = (data.get('DateTimeOriginal') or
                    data.get('CreateDate') or
                    data.get('ModifyDate'))

        if lat is None or lon is None:
            return None

        # Convert to float (exiftool returns strings or floats)
        try:
            lat = float(lat)
            lon = float(lon)
            if alt is not None:
                # Remove unit suffix if present (e.g., "100 m")
                if isinstance(alt, str):
                    alt = float(alt.split()[0])
                else:
                    alt = float(alt)
        except (ValueError, TypeError, IndexError):
            return None

        return {
            'lat': lat,
            'lon': lon,
            'alt': alt,
            'time': timestamp,
            'file': os.path.basename(image_path)
        }
    except Exception as e:
        return None

def parse_timestamp(ts_str):
    """Parse various timestamp formats"""
    if not ts_str:
        return None

    formats = [
        '%Y:%m:%d %H:%M:%S',
        '%Y-%m-%d %H:%M:%S',
        '%Y:%m:%d %H:%M:%S%z',
        '%Y-%m-%dT%H:%M:%S',
    ]

    for fmt in formats:
        try:
            return datetime.strptime(ts_str, fmt)
        except ValueError:
            continue

    return None

def create_gpx(trackpoints, output_path, track_name="Photo Track"):
    """Generate GPX file from trackpoints"""

    # Create GPX root
    gpx = ET.Element('gpx', {
        'version': '1.1',
        'creator': 'photo-to-gpx',
        'xmlns': 'http://www.topografix.com/GPX/1/1',
        'xmlns:xsi': 'http://www.w3.org/2001/XMLSchema-instance',
        'xsi:schemaLocation': 'http://www.topografix.com/GPX/1/1 http://www.topografix.com/GPX/1/1/gpx.xsd'
    })

    # Create metadata
    metadata = ET.SubElement(gpx, 'metadata')
    name = ET.SubElement(metadata, 'name')
    name.text = track_name

    if trackpoints:
        time = ET.SubElement(metadata, 'time')
        time.text = trackpoints[0]['time'].isoformat() + 'Z'

    # Create track
    trk = ET.SubElement(gpx, 'trk')
    trk_name = ET.SubElement(trk, 'name')
    trk_name.text = track_name

    # Create track segment
    trkseg = ET.SubElement(trk, 'trkseg')

    # Add track points
    for point in trackpoints:
        trkpt = ET.SubElement(trkseg, 'trkpt', {
            'lat': str(point['lat']),
            'lon': str(point['lon'])
        })

        if point['alt'] is not None:
            ele = ET.SubElement(trkpt, 'ele')
            ele.text = str(point['alt'])

        if point['time']:
            time = ET.SubElement(trkpt, 'time')
            time.text = point['time'].isoformat() + 'Z'

        # Add comment with filename
        cmt = ET.SubElement(trkpt, 'cmt')
        cmt.text = point['file']

    # Pretty print XML
    xml_str = ET.tostring(gpx, encoding='unicode')
    dom = minidom.parseString(xml_str)
    pretty_xml = dom.toprettyxml(indent='  ')

    # Remove extra blank lines
    lines = [line for line in pretty_xml.split('\n') if line.strip()]
    pretty_xml = '\n'.join(lines)

    # Write to file
    with open(output_path, 'w', encoding='utf-8') as f:
        f.write(pretty_xml)

def main():
    start_time = time.time()

    data_dir = Path('/data')
    output_dir = Path('/out')

    # Find all image files
    image_extensions = ['.jpg', '.jpeg', '.png', '.heic', '.heif', '.tif', '.tiff']
    image_files = []

    for ext in image_extensions:
        image_files.extend(data_dir.glob(f'*{ext}'))
        image_files.extend(data_dir.glob(f'*{ext.upper()}'))

    image_files = sorted(set(image_files))

    print(f"Found {len(image_files)} image file(s)")

    if not image_files:
        print("No image files found")
        return

    # Extract GPS data from images
    trackpoints = []
    skipped = 0

    for img in image_files:
        print(f"Processing: {img.name}", end=' ')
        metadata = get_image_metadata(img)

        if metadata:
            # Parse timestamp
            dt = parse_timestamp(metadata['time'])
            if dt:
                metadata['time'] = dt
                trackpoints.append(metadata)
                print(f"✓ GPS: {metadata['lat']:.6f}, {metadata['lon']:.6f}")
            else:
                print("✗ No valid timestamp")
                skipped += 1
        else:
            print("✗ No GPS data")
            skipped += 1

    if not trackpoints:
        print("\nNo images with GPS data found!")
        return

    # Sort by timestamp
    trackpoints.sort(key=lambda x: x['time'])

    print(f"\n{len(trackpoints)} points with GPS data")
    print(f"{skipped} images skipped (no GPS or timestamp)")

    # Generate GPX file
    timestamp_str = trackpoints[0]['time'].strftime('%Y%m%d_%H%M%S')
    output_file = output_dir / f'track_{timestamp_str}.gpx'

    create_gpx(trackpoints, output_file, track_name=f"Photo Track {timestamp_str}")

    elapsed_time = time.time() - start_time
    minutes = int(elapsed_time // 60)
    seconds = int(elapsed_time % 60)

    print(f"\n✓ GPX track created: {output_file.name}")
    print(f"  Start: {trackpoints[0]['time'].strftime('%Y-%m-%d %H:%M:%S')}")
    print(f"  End:   {trackpoints[-1]['time'].strftime('%Y-%m-%d %H:%M:%S')}")
    print(f"  Points: {len(trackpoints)}")
    if minutes > 0:
        print(f"  Total time: {minutes}m {seconds}s")
    else:
        print(f"  Total time: {seconds}s")

if __name__ == '__main__':
    main()
