#!/bin/bash
set -euo pipefail

workspace="$(pwd -P)"

docker run --rm -it \
    --mount "type=bind,source=${workspace},target=/dev-env" \
    dev-env:1.0
