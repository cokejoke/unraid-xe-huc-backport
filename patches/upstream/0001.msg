On DG2 the HuC is loaded and authenticated by the GSC, through the PXP
client that lives on HECI1. Like i915 (intel_gsc.c), add HECI1 as the
"mei-gsc" auxiliary device with 4 MiB of VRAM as the GSC extended
operational memory, and route its interrupt (GSC_IRQ_INTF(0)).

HECI2 keeps its current setup; a HECI1 failure only leaves the HuC
unauthenticated and does not fail the probe.

Signed-off-by: Arisa Snowbell <arisa.snowbell@gmail.com>
