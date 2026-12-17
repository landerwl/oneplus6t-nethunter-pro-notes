# Credits and licenses

This repository is a collection of notes and workarounds from one OnePlus 6T
(fajita) running Kali NetHunter Pro. Most of it is assembled with AI assistance
(DeepSeek). Everything is as-is; see [LICENSE](LICENSE).

## Third-party work

- **q6voiced** (`call-audio/q6voiced/q6voiced.c`): based on the postmarketOS
  [q6voiced](https://gitlab.postmarketos.org/postMarketOS/q6voiced) daemon,
  Copyright (c) 2020 postmarketOS, MIT. The copy here has modifications for the
  tested setup: ALSA PCM API, `SIGUSR1` reopen handling and a retry when an
  active call has no open PCMs. See
  [call-audio/q6voiced/LICENSE](call-audio/q6voiced/LICENSE).

- **ALSA UCM VoiceCall.conf** (`call-audio/ucm/VoiceCall.conf`): based on the
  OnePlus 6T file from `alsa-ucm-conf`, BSD-3-Clause; original file authors
  Caleb Connolly and Joel Selvaraj. The tested change is an appended `Speaker`
  section. See [call-audio/ucm/LICENSE.BSD-3-Clause](call-audio/ucm/LICENSE.BSD-3-Clause).

- **Linux kernel `q6voice-dai.c` / `q6voice.h`**
  (`call-audio/kernel/`): Linux kernel code, GPL-2.0, with copyright notices
  retained in the files (The Linux Foundation and Stephan Gerhold). The only
  functional change in the supplied source is forcing CVD v2.3 instead of
  reading the device-tree property. The driver family comes from the
  mainline/sdm845 kernel work; this repository does not claim authorship of it.

- The `7.3-sdm845` kernel package, PulseAudio, callaudiod, ALSA UCM and
  ModemManager are third-party projects with their own licenses and maintainers.

## What is ours

The helper script, systemd unit, sudoers snippet, modem notes/script, Wi-Fi test
notes and documentation were written for this phone. They are released under
GPL-2.0-or-later (the q6voiced and UCM files keep their more permissive
licenses).

## AI assistance

The repository was assembled by a non-developer with an AI assistant (DeepSeek).
It was tested on one phone only. Do not treat it as a supported product, and
read the warnings in each folder before copying files to a device.
