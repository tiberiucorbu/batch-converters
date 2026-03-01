FROM alpine:3.20.2

# Use HTTP instead of HTTPS for Alpine repositories to avoid SSL certificate issues
RUN sed -i 's/https/http/g' /etc/apk/repositories

RUN apk --no-cache add ffmpeg exiftool bash

USER 1000

WORKDIR /app
