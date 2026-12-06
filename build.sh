#!/usr/bin/env bash
# Build the firmware locally, in ZMK's own Docker image (the one GitHub Actions uses).
#
#   ./build.sh         left and right halves
#   ./build.sh reset   settings_reset for both halves
#
# The .uf2 files land in ./firmware. ZMK's source is kept in the "zmk-zen" Docker volume,
# so only the first build downloads it. To remove everything:
#   docker volume rm zmk-zen && docker rmi zmkfirmware/zmk-build-arm:stable
#
# Keep the board, snippet and Studio flags in step with build.yaml.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p firmware

docker run --rm \
  -v zmk-zen:/zmk \
  -v "$PWD/config:/zmk/config:ro" \
  -v "$PWD/firmware:/out" \
  -w /zmk \
  -e MODE="${1:-firmware}" \
  zmkfirmware/zmk-build-arm:stable bash -euo pipefail -c '
    [ -d .west ] || west init -l config
    # Fetch ZMK only when west.yml (the ZMK version) has changed
    if ! cmp -s config/west.yml .west/west.yml.fetched; then
      west update --fetch-opt=--filter=tree:0
      cp config/west.yml .west/west.yml.fetched
    fi
    west zephyr-export >/dev/null

    build() {  # build <output name> <board> [west args...] -- [cmake args...]
      local name=$1 board=$2; shift 2
      echo "=== Building $name"
      west build -p always -s zmk/app -d "build/$name" -b "$board" "$@" -DZMK_CONFIG=/zmk/config
      cp "build/$name/zephyr/zmk.uf2" "/out/$name.uf2"
    }

    if [ "$MODE" = reset ]; then
      build settings_reset_left  corneish_zen_v2_left  -- -DSHIELD=settings_reset
      build settings_reset_right corneish_zen_v2_right -- -DSHIELD=settings_reset
    else
      build zen_left  corneish_zen_v2_left  -S studio-rpc-usb-uart -- -DCONFIG_ZMK_STUDIO=y
      build zen_right corneish_zen_v2_right --
    fi
  '

ls -lh firmware/*.uf2
