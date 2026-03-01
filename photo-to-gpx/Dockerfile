FROM ffmpeg-base

USER root

# Install Python
RUN apk add python3 py3-pip

COPY photo-to-gpx.py /app/photo-to-gpx.py
RUN chmod +x /app/photo-to-gpx.py

CMD ["python3", "/app/photo-to-gpx.py"]
