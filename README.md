# OnePlus 6T (fajita) on Kali NetHunter Pro — call audio and peripheral notes

**Languages:** English | [Русский](README.ru.md)

Experimental notes for a OnePlus 6T (fajita) running Kali NetHunter Pro with the
mainline-based `7.3-sdm845` kernel. This is not a complete image and not a
supported product.

> **Status: experimental, one phone, one kernel.** The call-audio stack worked in
> the tested session. A full reboot/suspend regression, long-term reliability and
> modem startup were still open when these notes were written. Read each folder's
> README before copying files to a phone.

**Made by a non-developer with AI assistance. No warranty.** See
[NOTICE.md](NOTICE.md).

## What is here

| Folder | Contents | Status |
|---|---|---|
| [call-audio/](call-audio/) | PulseAudio/callaudiod/q6voiced/q6voice fixes, speakerphone helper, UCM, kernel patch | Worked in one tested session; see limitations |
| [wifi/](wifi/) | USB Wi-Fi adapter compatibility: 5 GHz monitor mode, injection | Measured; TP-Link 5 GHz monitor works, injection not verified |
| [modem/](modem/) | ModemManager/qmi notes and an experimental autostart script | No reliable fix; script not enabled |

## Tested environment

- OnePlus 6T (fajita)
- Kali NetHunter Pro (Debian-based)
- Kernel `7.3-sdm845`
- PulseAudio 17, callaudiod 0.1.99, q6voiced (modified SIGUSR1 build)
- q6voice-dai module built from 7.1 source with `qcom,cvd-v2.3` forced

The audio results were captured on 2026-12-16; the Wi-Fi results on
2026-12-16/17.

## Quick status

- **Calls / earpiece:** a cellular call was answered and routed to the earpiece;
  the speakerphone helper switched on/off/on. See [call-audio/](call-audio/).
- **Speakerphone:** works in the tested session by routing QUAT/TFA independently
  and reopening the voice PCMs.
- **Sleep:** disabled on purpose (`sleep-inactive-* = nothing`); the phone does
  not suspend correctly with the modem. Battery drain is higher.
- **Modem after a soft reboot:** can end up disabled/`sim-missing`; manual
  `mmcli -m any --enable` or a cold power-off/on was used. No reliable automatic
  fix is included.
- **5 GHz monitor:** internal ath10k crashes its firmware; MediaTek MT7921AU does
  not capture; TP-Link `rtl88x2bu` captures with `tcpdump`. See [wifi/](wifi/).

## What is not included

- No WPA handshakes, capture files, network names, BSSIDs, MAC addresses,
  credentials, or cracking results.
- No kernel module binaries. The q6voice fix is source plus notes.
- No flashed images. Do not treat this repository as an installer.

## Search terms

OnePlus 6T fajita, Kali NetHunter Pro, mainline sdm845, call audio, speakerphone,
q6voice, q6voiced, callaudiod, PulseAudio 17, UCM VoiceCall, ath10k monitor crash,
mt7921u 5 GHz monitor, rtl88x2bu 5 GHz monitor, ModemManager sim-missing.

## License

GPL-2.0-or-later unless a file says otherwise. Third-party components
(q6voiced, the ALSA UCM file, kernel code) keep their original licenses;
see [NOTICE.md](NOTICE.md) and [LICENSE](LICENSE).
