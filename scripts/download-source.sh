#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
source "$ROOT/configs/6.18.58-Unraid/target.env"
OUT=${1:?Destination archive required}
if [[ ! -f "$OUT" ]]; then
  curl --proto '=https' --proto-redir '=https' -fL --retry 3 "$SOURCE_URL" -o "$OUT.part"
  printf '%s  %s\n' "$SOURCE_SHA256" "$OUT.part" | sha256sum -c -
  mv "$OUT.part" "$OUT"
fi
printf '%s  %s\n' "$SOURCE_SHA256" "$OUT" | sha256sum -c -
