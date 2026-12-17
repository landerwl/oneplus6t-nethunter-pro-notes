# q6voice-dai CVD v2.3 workaround (kernel 7.3-sdm845)

This folder records the kernel-side workaround that was part of the working
call-audio setup. It is an experimental hack, not a proper device-tree fix.

## What changed

The tested kernel tree did not set `qcom,cvd-v2.3` on the voice node, so stock
`q6voice-dai` created the voice session in a mode that did not work for calls on
this unit. The tested workaround was a module built from the 7.1 source with:

```diff
-	cvd_v2_3 = of_property_read_bool(np, "qcom,cvd-v2.3");
+	cvd_v2_3 = true;
+	(void)np;
```

The supplied `q6voice-dai.c` and `q6voice.h` are the source snapshot used for
that build (`q6voice-dai.c` already contains the change). The patch file shows
the same difference against the 7.1 source. Both source files keep their original
GPL-2.0 headers and copyright notices.

Files:

- `q6voice-dai.c` — modified 7.1 source snapshot.
- `q6voice.h` — matching 7.1 header.
- `Makefile` — `obj-m += q6voice-dai.o`.
- `q6voice-dai-force-cvd-v2.3.patch` — the one-line change.

## Proper fix (not tested here)

Add `qcom,cvd-v2.3;` to the q6voice-dai device node in the OnePlus 6T device tree
and use the stock module. That is the route upstream should take; it was not
tested during this work. Do not assume the property name or node location in
your tree matches without checking the source.

## Build

The tested module was built out-of-tree from the 7.1 `q6voice-dai.c`/`q6voice.h`
against the `7.3-sdm845` kernel headers. The module binary is not included.

```sh
make -C /lib/modules/7.3-sdm845/build M=$PWD modules
```

The 7.1 source includes the matching `q6voice.h` via `"q6voice.h"`. Build it for
the exact running kernel; a module for another kernel version may fail to load
or break audio. The original build used an older compiler than the running
kernel, which produces a version-mismatch warning/taint. Keep the stock module
available.

## Install and rollback

Back up the stock module first. On the tested phone the replacement lived in
the `updates` directory. Paths may differ on your image.

```sh
sudo cp -a /lib/modules/7.3-sdm845/updates/q6voice-dai.ko \
           /root/q6voice-dai.ko.stock
sudo install -m 0644 q6voice-dai.ko \
                /lib/modules/7.3-sdm845/updates/q6voice-dai.ko
sudo depmod -a 7.3-sdm845
```

To roll back, restore the saved module (or reinstall the kernel package), run
`sudo depmod -a 7.3-sdm845`, and reboot. Keep the kernel package version pinned:
an audio update that replaces the module will undo this workaround.

## Limits

- Tied to the tested kernel and one phone.
- The module was built from a 7.1 source snapshot for a 7.3 kernel; this is not
  a clean upstream build.
- No prebuilt module is published. Build locally and keep your stock module.
- A reboot regression and suspend/resume test were still open.
