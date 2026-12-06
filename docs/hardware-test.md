# Hardware acceptance

Unraid 7.3.4, 6.18.58-Unraid, ASRock Arc A310 (8086:56a6). Local revision 1 passed boot, HuC and short QSV tests; candidate revision 2 is not tested.

1. Back up the flash. Keep the known working package and original boot entry. Disable Docker and stop the array during boot tests.
2. Boot using stock bzimage and bzroot with the explicit xe_huc_backport=1 flag and the appropriate force_probe options. Confirm both module checksums, Xe binding, GSC authentication and HuC RUNNING; examine dmesg for errors. Test the stock fallback.
3. Start the array and verify Docker storage is really mounted before enabling Docker. Verify /dev/dri/by-path maps the Arc to the render node.
4. Test QSV with the correct device. The example uses renderD129, which may change.

```bash
for CODEC in h264_qsv hevc_qsv; do
    docker exec jellyfin /usr/lib/jellyfin-ffmpeg/ffmpeg \
        -hide_banner -loglevel warning -stats \
        -init_hw_device vaapi=va:/dev/dri/renderD129,driver=iHD \
        -init_hw_device qsv=qs@va -filter_hw_device qs \
        -f lavfi -i testsrc2=size=1920x1080:rate=60 \
        -vf 'format=nv12,hwupload=extra_hw_frames=64' \
        -c:v "$CODEC" -low_power 1 -b:v 4M -maxrate 4M -bufsize 8M \
        -t 5 -f null - || exit 1
done
```

Expect 300 frames each and no errors or fallback warning. Test real AV1 QSV playback, longer concurrent streams, suspend/resume and repeated boots. Check runtime_status and power_state after playback. Measure power at the wall; D3hot alone is not a wattage measurement. The previously observed 5.83x H.264 and 5.3x HEVC are short synthetic results, not guaranteed sustained performance.

Manually record the exact source commit, package hash, Unraid release, stock kernel hash and hardware test results before approval. Do not install multiple revisions. No automatic release or deploy.
