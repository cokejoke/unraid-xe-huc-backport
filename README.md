# Unraid Xe HuC backport

Experimental DG2 HuC authentication via GSC for Intel Arc on Unraid. This is an independent development project, not an official Unraid plugin.

## Status

The local backport has been hardware tested on an ASRock Intel Arc A310 (8086:56a6), Unraid 7.3.4, Linux 6.18.58-Unraid. HuC firmware 7.10.16 authenticated via GSC; AV1 QSV transcoding and short H.264/HEVC QSV tests with low-power requested completed successfully. Runtime suspend (D3hot) was observed. Long-term stability and power consumption have not been measured.

The existing locally tested package is revision 1. CI-built candidates are not approved releases. No automated installation or deployment is enabled. The original build inputs and upstream patches are imported. The first CI build and hardware acceptance of its output are pending; do not install candidates from this repository yet.

## Build and compatibility

The matching prepared kernel source is available from [ich777/unraid_kernel](https://github.com/ich777/unraid_kernel/releases/tag/6.18.58-Unraid). The tested module build used GCC 16.2.0 and GNU binutils 2.44. The stock kernel configuration reports binutils 2.47. A reconstruction of the build is not yet a demonstrated reproducible build.

Each new kernel requires matching source, configuration, symbol table and kernel fingerprint, upstream review, and hardware testing. Candidate modules must pass vermagic, exported-symbol, compression and compatibility checks. A successful CI build alone is insufficient.

## Safety and fallback

The local early-boot package uses an explicit `xe_huc_backport=1` boot flag, matching kernel release and stock bzimage SHA256. A normal boot without this flag remains the rollback option. Keep a flash backup; do not unload graphics drivers live. Never place multiple package revisions in the active package directory.

## Licensing

Kernel changes are subject to applicable Linux kernel GPL-2.0 terms and original file notices. Preserve original authorship and sign-offs. No approved module binaries are published. CI artifacts are untested candidates.
