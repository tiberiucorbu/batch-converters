#!/bin/bash
podman run -it --rm -v $(realpath .):/data -v $(realpath ~)/out:/out --user 0 timelapse-stich
