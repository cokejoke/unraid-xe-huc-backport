#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
TARGET="$ROOT/configs/6.18.58-Unraid"
source "$TARGET/target.env"
OUT=${1:?Module directory required}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
awk '{print $2}' "$TARGET/Module.symvers.clean" | sort -u > "$TMP/exports"
for m in xe mei-gsc; do
  raw="$OUT/$m.ko"
  [[ -s "$raw" ]]
  [[ $(modinfo -F vermagic "$raw" | sed 's/[[:space:]]*$//') == "$VERMAGIC" ]]
  nm -u "$raw" | awk '$1 == "U" {print $2}' | sort -u > "$TMP/imports"
  comm -23 "$TMP/imports" "$TMP/exports" > "$TMP/missing"
  if [[ -s "$TMP/missing" ]]; then cat "$TMP/missing" >&2; exit 1; fi
  echo "$m: vermagic and strong imports OK"
  modinfo -F depends "$raw"
  env -u XZ_DEFAULTS -u XZ_OPT xz -T1 --check=crc32 --lzma2=dict=1MiB -c "$raw" > "$OUT/$m.ko.xz"
  xz -t "$OUT/$m.ko.xz"
  [[ $(xz --robot --list "$OUT/$m.ko.xz" | awk '$1=="file" {print $7}') == CRC32 ]]
  xz -dc "$OUT/$m.ko.xz" | cmp - "$raw"
done
modinfo -F alias "$OUT/mei-gsc.ko" | grep -Fx 'auxiliary:xe.mei-gsc'
(cd "$OUT" && sha256sum xe.ko.xz mei-gsc.ko.xz > SHA256SUMS)
