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
# Match the hardware-tested source path: Xe embeds absolute source filenames.
# Use a fresh directory inside the disposable build container. Never reuse
# or delete a pre-existing source tree.
WORK=/work/source-rebuild
mkdir -p /work
if ! mkdir "$WORK"; then
  echo "Build directory already exists or cannot be created: $WORK" >&2
  exit 1
fi
trap 'rm -rf -- "$WORK"' EXIT
tar -xJf "$ARCHIVE" -C "$WORK" --no-same-owner
# The pinned archive is flat; fail closed if its layout changes.
[[ -f "$WORK/Makefile" && -f "$WORK/Kconfig" && -f "$WORK/drivers/gpu/drm/xe/Makefile" ]]
cd "$WORK"
printf 'Fixed source directory: %s\n' "$PWD"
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
