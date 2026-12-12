#!/usr/bin/env bash
# Starts the frontier_explorer container (build it first with:
#   docker build -t frontier_explorer:latest .
# ). Open each of your 4 "terminals" with:
#   docker exec -it frontier_explorer bash
set -euo pipefail

IMAGE="frontier_explorer:latest"
CONTAINER="frontier_explorer"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

mkdir -p "${REPO_DIR}/maps"

if [ -n "$(docker ps -q -f name="^${CONTAINER}$")" ]; then
  echo "Container '${CONTAINER}' is already running. Open another terminal into it with:"
  echo "  docker exec -it ${CONTAINER} bash"
  exit 0
fi

docker rm -f "${CONTAINER}" >/dev/null 2>&1 || true

docker run -d \
  --name "${CONTAINER}" \
  --network host \
  --gpus all \
  -e DISPLAY="${DISPLAY}" \
  -v /tmp/.X11-unix:/tmp/.X11-unix \
  -v "${REPO_DIR}/maps:/root/frontier_explorer_ws/maps" \
  "${IMAGE}"

echo "Started '${CONTAINER}'. Open a terminal into it with:"
echo "  docker exec -it ${CONTAINER} bash"
