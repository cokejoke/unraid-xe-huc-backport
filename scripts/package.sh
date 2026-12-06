#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
source "$ROOT/configs/6.18.58-Unraid/target.env"
OUT=${1:?Module directory required}
OUT=$(cd "$OUT" && pwd)
(cd "$OUT" && sha256sum -c SHA256SUMS)
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
PAYLOAD=usr/local/share/xe-huc-backport
mkdir -p "$STAGE/root/$PAYLOAD" "$STAGE/root/install"
install -m 0644 "$OUT/"{xe.ko.xz,mei-gsc.ko.xz,SHA256SUMS} "$STAGE/root/$PAYLOAD/"
printf '%s  /boot/bzimage\n' "$KERNEL_SHA256" > "$STAGE/root/$PAYLOAD/kernel.sha256"
install -m 0755 "$ROOT/plugin/doinst.tested.sh" "$STAGE/root/install/doinst.sh"
sh -n "$STAGE/root/install/doinst.sh"
NAME="xe-huc-backport-$RELEASE-2.txz"
(umask 022; tar -C "$STAGE/root" -cJf "$OUT/$NAME" install usr)
xz -t "$OUT/$NAME"
(cd "$OUT" && sha256sum "$NAME" > "$NAME.sha256")
echo "Candidate: $OUT/$NAME (manual hardware validation required)"
