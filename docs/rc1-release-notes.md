# Development candidate: Unraid 7.3.4 / Linux 6.18.58-Unraid

The Xe and MEI-GSC modules from CI build #3 reproduce the previously hardware-tested module bytes exactly. The revision 2 Slackware package and management PLG have not yet been boot-tested together on Unraid.

- Target: exact stock bzimage SHA256 7e21061909723d34f6961b7fac1dbde46697c13fff6a2d2dbdd144bb4e978732.
- Build #3: https://github.com/cokejoke/unraid-xe-huc-backport/actions/runs/47674729581
- Module source: https://github.com/cokejoke/unraid-xe-huc-backport/tree/c04ba91f19c2d5d3f3a714c0208474b0006c0d4a
- Matching kernel source archive: https://github.com/ich777/unraid_kernel/releases/download/6.18.58-Unraid/linux-6.18.58-Unraid.tar.xz
- Backport source, configuration, upstream authorship and GPL-2.0 license are included in the repository.

Keep a flash backup and stock boot entry. Never install the driver package live. Use the manager to stage it for the next opt-in boot only. No automatic deployment or upgrade to a different kernel is enabled.

Before publishing even as a prerelease, validate the UI on Unraid, the revision 2 package at early boot, the stock fallback, HuC authentication and Jellyfin encoding. Test rollback and record results.
