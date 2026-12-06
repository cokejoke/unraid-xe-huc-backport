On DG2 the GSC both loads and authenticates the HuC. Register as the
I915_COMPONENT_PXP component, as i915 does, so mei_pxp hands us its ops,
and send PXP43 START_HUC_AUTH with the DPA of the firmware in VRAM through
gsc_command(), whose request and reply live in a VRAM page. Leaving the
GSC to mei keeps two drivers from driving the same hardware.

The load is asynchronous. It runs from a worker after every uC load
(probe, GT reset, resume) and when mei binds; a stop before a reset, a
suspend or an FLR waits for a running load and drops a pending one. Each
load gets a fence that signals when it succeeded, failed or stopped
waiting for mei. If mei_pxp does not bind within 10 s the HuC stays
unloaded and later loads stop waiting for it until it binds, as i915's
INTEL_HUC_DELAYED_LOAD_ERROR does.

As on i915, the GSC must be the one loading the HuC (GSC_LOADS_HUC), and
a missing mei module or a failed setup only leaves the HuC unloaded.

A GSC command that never returns still holds up a stop, as on i915; a
mei reset ends it. Video decode does not wait on it past the 10 s.

Nothing selects a DG2 HuC blob yet, so this changes nothing on its own.

Signed-off-by: Arisa Snowbell <arisa.snowbell@gmail.com>
