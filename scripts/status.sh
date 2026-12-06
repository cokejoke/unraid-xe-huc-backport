#!/bin/bash
set -u
GPU=${1:-0000:03:00.0}
printf 'Kernel: '; uname -r
printf 'Boot: '; cat /proc/cmdline
printf 'Driver: '; readlink "/sys/bus/pci/devices/$GPU/driver" || true
for f in control runtime_status runtime_active_time runtime_suspended_time; do
  printf '%s: ' "$f"; cat "/sys/bus/pci/devices/$GPU/power/$f" || true
done
cat "/sys/bus/pci/devices/$GPU/power_state" || true
cat "/sys/kernel/debug/dri/$GPU/tile0/gt0/uc/huc_info" || true
ls -l /dev/dri/by-path/ || true
