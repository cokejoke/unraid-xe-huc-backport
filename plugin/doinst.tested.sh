#!/bin/sh

set -eu

case " $(cat /proc/cmdline) " in
    *" xe_huc_backport=1 "*) ;;
    *) exit 0 ;;
esac

RELEASE=6.18.58-Unraid
PAYLOAD=/usr/local/share/xe-huc-backport

[ "$(uname -r)" = "$RELEASE" ] || exit 0

sha256sum -c "$PAYLOAD/kernel.sha256" || exit 0

(
    cd "$PAYLOAD"
    sha256sum -c SHA256SUMS
) || exit 1

if [ -d /sys/module/xe ] || [ -d /sys/module/mei_gsc ]; then
    logger -t xe-huc-backport "Skipped: modules already loaded"
    exit 1
fi

XE="/lib/modules/$RELEASE/kernel/drivers/gpu/drm/xe/xe.ko.xz"
MEI="/lib/modules/$RELEASE/kernel/drivers/misc/mei/mei-gsc.ko.xz"

test -f "$XE"
test -f "$MEI"

install -m 0644 "$PAYLOAD/xe.ko.xz" "$XE.new"
install -m 0644 "$PAYLOAD/mei-gsc.ko.xz" "$MEI.new"

mv -f "$XE.new" "$XE"
mv -f "$MEI.new" "$MEI"

logger -t xe-huc-backport "Patched modules installed successfully"
