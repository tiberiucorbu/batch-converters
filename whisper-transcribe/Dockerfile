FROM python:3.11-slim

# Install system dependencies
RUN apt-get update && apt-get install -y \
    ffmpeg \
    && rm -rf /var/lib/apt/lists/*

# Install Python packages
RUN pip install --no-cache-dir openai-whisper

# Create app directory
WORKDIR /app

# Copy transcription script
COPY transcribe.py /app/transcribe.py
RUN chmod +x /app/transcribe.py

# Set user
USER 1000

# Default command
CMD ["python3", "/app/transcribe.py"]
