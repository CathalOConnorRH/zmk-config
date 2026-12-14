#!/usr/bin/env bash
#
# Persistent local ZMK build for the Kyria rev3 + nice!nano v2, based on the
# DreamShark-Bytes config (custom OLED display module), pinned to ZMK v0.3.
#
# Uses the official ZMK dev container image. The west workspace and all build
# directories live on your disk, so the first build is slow (west update
# clones Zephyr, ~1-2GB) and every build after that is fast and incremental.
#
# Usage:
#   ./build-local.sh           # build both halves
#   ./build-local.sh left      # build only the left half
#   ./build-local.sh right     # build only the right half
#   ZMK_IMAGE=... ./build-local.sh   # override the container image
#
# Output firmware:
#   ../zmk/build/left.uf2     -> left half
#   ../zmk/build/right.uf2    -> right half

set -euo pipefail

CONFIG_REPO="$(cd "$(dirname "$0")" && pwd)"
ZMK_CHECKOUT="${ZMK_CHECKOUT:-$(dirname "$CONFIG_REPO")/zmk}"
IMAGE="${ZMK_IMAGE:-docker.io/zmkfirmware/zmk-dev-arm:3.5}"
BOARD="nice_nano_v2"

mkdir -p "$ZMK_CHECKOUT"

build_half() {
  local half="$1"
  echo "==> Building $half half"
  docker run --rm \
    -v "$ZMK_CHECKOUT":/workspaces/zmk \
    -v "$CONFIG_REPO/config":/workspaces/zmk/config \
    -v "$CONFIG_REPO":/workspaces/zmk-config \
    "$IMAGE" \
    bash -ceu '
      cd /workspaces/zmk
      if [ ! -d .west ]; then
        echo "--> Initializing Zephyr workspace (one-time)"
        west init -l config
      fi
      west update
      west zephyr-export
      west build -s zmk/app -b '"$BOARD"' -d build/'"$half"' \
        -- -DSHIELD="kyria_rev3_'"$half"'" \
           -DZMK_CONFIG="/workspaces/zmk/config" \
           -DZMK_EXTRA_MODULES="/workspaces/zmk-config"
      cp build/'"$half"'/zephyr/zmk.uf2 build/'"$half"'.uf2
      echo "--> Firmware: /workspaces/zmk/build/'"$half"'.uf2"
    '
}

case "${1:-both}" in
  left)  build_half left ;;
  right) build_half right ;;
  both)  build_half left; build_half right ;;
  *) echo "Usage: $0 [left|right|both]"; exit 1 ;;
esac

echo
echo "Done. Flash by double-tapping RESET on each nice!nano and copying:"
echo "  $ZMK_CHECKOUT/build/left.uf2  -> left half"
echo "  $ZMK_CHECKOUT/build/right.uf2 -> right half"
