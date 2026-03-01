#!/bin/bash
podman run --rm -v $(realpath .):/data -v $(realpath ~)/out:/out --user 0 photo-to-gpx
