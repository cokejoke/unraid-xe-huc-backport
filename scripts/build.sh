#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
TARGET="$ROOT/configs/6.18.58-Unraid"
source "$TARGET/target.env"
ARCHIVE=${1:?Usage: build.sh /path/to/kernel.tar.xz /path/to/output}
OUT=${2:?Output directory required}
JOBS=${JOBS:-2}
(cd "$ROOT" && sha256sum -c inputs.sha256)
[[ $(gcc -dumpfullversion) == "$GCC_VERSION" ]]
[[ $(ld --version | head -n1 | awk '{print $NF}') == "$LD_VERSION" ]]
printf '%s  %s\n' "$SOURCE_SHA256" "$ARCHIVE" | sha256sum -c -
mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
tar -xJf "$ARCHIVE" -C "$WORK" --no-same-owner
if [[ -f "$WORK/Makefile" ]]; then SRC=$WORK; else
  roots=()
  while IFS= read -r -d '' f; do
    candidate=$(dirname "$f")
    [[ -f "$candidate/drivers/gpu/drm/xe/Makefile" && -f "$candidate/Kconfig" ]] && roots+=("$candidate")
  done < <(find "$WORK" -mindepth 2 -maxdepth 5 -type f -name Makefile -print0)
  [[ ${#roots[@]} == 1 ]]; SRC=${roots[0]}
fi
cd "$SRC"
# Never let GNU patch auto-detect or change the requested direction.
PATCH_FILE="$ROOT/patches/$RELEASE.patch"
if patch -p1 --dry-run --force --forward --fuzz=0 < "$PATCH_FILE"; then
  echo 'Forward patch check passed.'
elif patch -p1 --dry-run --force --reverse --fuzz=0 < "$PATCH_FILE"; then
  echo 'Patch already present; review upstream rather than building.' >&2
  exit 1
else
  echo 'Patch does not apply cleanly in either direction; manual review required.' >&2
  exit 1
fi
patch -p1 --force --forward --fuzz=0 < "$PATCH_FILE"
make mrproper
cp "$TARGET/unraid-original.config" .config
make olddefconfig
diff -u "$TARGET/rebuild.config" .config
make -j"$JOBS" modules_prepare
cp "$TARGET/Module.symvers.clean" Module.symvers
[[ $(make -s kernelrelease) == "$RELEASE" ]]
make -j"$JOBS" M="$PWD/drivers/gpu/drm/xe" modules
make -j"$JOBS" M="$PWD/drivers/misc/mei" modules
cp drivers/gpu/drm/xe/xe.ko "$OUT/"
cp drivers/misc/mei/mei-gsc.ko "$OUT/"
cp .config "$OUT/build.config"
bash "$ROOT/scripts/validate.sh" "$OUT"
bash "$ROOT/scripts/package.sh" "$OUT"
