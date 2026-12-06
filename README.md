# Unraid Xe HuC backport

Experimental DG2 HuC authentication via GSC for Intel Arc on Unraid. This is an independent development project, not an official Unraid plugin.

## Status

The local backport has been hardware tested on an ASRock Intel Arc A310 (8086:56a6), Unraid 7.3.4, Linux 6.18.58-Unraid. HuC firmware 7.10.16 authenticated via GSC; AV1 QSV transcoding and short H.264/HEVC QSV tests with low-power requested completed successfully. Runtime suspend (D3hot) was observed. Long-term stability and power consumption have not been measured.

The existing locally tested package is revision 1. CI-built candidates are not approved releases. No automated installation or deployment is enabled. The original build inputs and upstream patches are imported. CI build #3 reproduced both decompressed hardware-tested modules byte for byte; the revision 2 package itself has not been boot-tested. See [verified build status](docs/import-status.md).

## Build and compatibility

The matching prepared kernel source is available from [ich777/unraid_kernel](https://github.com/ich777/unraid_kernel/releases/tag/6.18.58-Unraid). The tested module build used GCC 16.2.0 and GNU binutils 2.44. The stock kernel configuration reports binutils 2.47. The fixed source path `/work/source-rebuild` reproduces both original module SHA256 hashes in CI build #3.

Each new kernel requires matching source, configuration, symbol table and kernel fingerprint, upstream review, and hardware testing. Candidate modules must pass vermagic, exported-symbol, compression and compatibility checks. A successful CI build alone is insufficient.

## Safety and fallback

The local early-boot package uses an explicit `xe_huc_backport=1` boot flag, matching kernel release and stock bzimage SHA256. A normal boot without this flag remains the rollback option. Keep a flash backup; do not unload graphics drivers live. Never place multiple package revisions in the active package directory.

## Management plugin (development preview)

The [management preview](manager/xe-huc-manager.plg) is a separate, self-contained PLG for Unraid 7.3.4 or newer. It installs only a read-only status page under Settings and a root-only terminal controller. It does not install, unload or reload drivers, change Syslinux, reboot the machine or download packages on boot.

The controller reports the running kernel, exact supported kernel fingerprint, boot opt-in, staged package, module file hashes, DG2 runtime power state and recent HuC log messages. The commands below apply only to the 6.18.58-Unraid target; unknown or multiple active packages are refused.

- `xe-huc-manager status`: read-only diagnostics.
- `xe-huc-manager check-updates`: request release metadata from GitHub; never installs anything.
- `xe-huc-manager stage-candidate FILE`: manually stage the exact pinned build #3 revision 2 package after verifying kernel and package fingerprints. Keep revision 1 until a maintenance window.
- `xe-huc-manager disable`: back up and remove the recognized package from future early boot, without touching the running driver.
- `xe-huc-manager restore BACKUP-ID`: restore a verified local backup after disabling the active package.

Backups remain under `/boot/config/plugins/xe-huc-manager/backups`. Removing the management PLG removes only its UI and controller, deliberately retaining driver packages and backups. To disable the driver backport, run the disable command first or select the stock boot entry. No automatic release deployment, automatic update installation, or browser-based write endpoint is provided in this preview.

The separate [management CI workflow](.github/workflows/manager.yml) validates XML, shell and PHP syntax and exercises the staging, rejection, backup, restore and removal paths against temporary fixtures. This is not a real Unraid integration test. Install the preview only after reviewing a passing management CI run. The existing locally tested driver package remains the recommended package for the running server.

## Licensing

Kernel changes are subject to applicable Linux kernel GPL-2.0 terms and original file notices. Preserve original authorship and sign-offs. No approved module binaries are published. CI artifacts are untested candidates.
