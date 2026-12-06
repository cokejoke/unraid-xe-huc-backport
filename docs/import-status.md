# Build and import status

All original build inputs, upstream patches and commit messages, and the GPL-2.0 license are present. CI verified the pinned SHA256 input manifest.

## Verified module reproduction

[Build #3](https://github.com/cokejoke/unraid-xe-huc-backport/actions/runs/47674729581), commit `c04ba91f19c2d5d3f3a714c0208474b0006c0d4a`, successfully produced both modules. The downloaded artifact was unpacked and its package SHA256 checked against the manifest. The decompressed module bytes match the previously hardware-tested local modules exactly:

| Module | SHA256 |
| --- | --- |
| xe.ko | `efc73440f6e66df2fbb27b4a37490de84d400d4a91b1a0a39ed6311cbd8a2210` |
| mei-gsc.ko | `df81230f460adcda0cda9c30943da0b55debf98e37e8083ad6416907d80ebe9d` |

Package SHA256: `4278f16fe63c64378461430a0721292e006a9c086ed5a430cd993083bcf9eff1`.

Build #2 used a random source directory; the Xe executable sections matched, but embedded source filenames differed. Build #3 uses the same fixed source path as the hardware-tested build (`/work/source-rebuild`) and reproduces both decompressed modules byte for byte.

This verifies module reproduction for 6.18.58-Unraid only. The CI package revision 2 has not itself been boot-tested. Release approval, packaging/installation verification and long-term stability testing remain separate. No automated deployment is configured.
