FROM python:3.11-slim

# Install build dependencies for llama-cpp-python
RUN apt-get update && apt-get install -y \
    build-essential \
    cmake \
    wget \
    && rm -rf /var/lib/apt/lists/*

# Install Python packages
RUN pip install --no-cache-dir \
    llama-cpp-python \
    huggingface-hub

# Create app and models directory
WORKDIR /app
RUN mkdir -p /models

# Copy restyling script
COPY restyle.py /app/restyle.py
RUN chmod +x /app/restyle.py

# Default command
CMD ["python3", "/app/restyle.py"]
