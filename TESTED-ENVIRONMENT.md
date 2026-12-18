# Tested environment and post-reboot verification

One OnePlus 6T (fajita) running Kali GNU/Linux Rolling. These values were
recorded on 2026-12-18; earlier audio results are from 2026-12-16. The
environment is experimental and may differ on other installations.

## Software

| Item | Tested version / identifier |
|---|---|
| OS | Kali GNU/Linux Rolling |
| Kernel | `7.3-sdm845 #7.3.9-1 SMP PREEMPT Tue Dec 15 08:22:01 UTC 2026 aarch64` |
| PulseAudio | `17.0+dfsg1-3` |
| callaudiod | `0.1.99-1+b1` |
| alsa-ucm-conf | `1.2.16.1-1` |
| q6voiced | modified SIGUSR1 build from [call-audio/q6voiced/](call-audio/q6voiced/) |
| q6voice-dai | module built from 7.1 source with `qcom,cvd-v2.3` forced |
| Display/TFA | TFA98xx speaker amplifier path via `hw:0,2` |

`callaudiod` is a session process in this setup, not a systemd unit.
`systemctl is-active callaudiod` therefore reports `inactive` even when it is
running and owns the `org.mobian_project.CallAudio` D-Bus name.

## Tested file hashes

Source hashes match the files in this repository. Binary/module hashes are
recorded for the tested build and identify what was installed on the phone; the
binaries themselves are not published.

| File | SHA256 |
|---|---|
| `call-audio/speakerphone-q6voice.sh` (installed) | `2448a5bfa409c7cef0fb0d7c99249f7c2aa4744d13164991f1bd91454b2850f6` |
| `call-audio/ucm/VoiceCall.conf` (installed) | `3f2893ba97566484a2d5a88eae589ef6e22ff3451057f124e759281c3745c504` |
| `call-audio/q6voiced/q6voiced.c` (source) | `124834bb06359c43fd474ac1baa02ebf1fbc218b1a8e8416da61836bc259a579` |
| `/usr/libexec/q6voiced` (installed binary) | `72c358aa81d8edb1f85fcb1a161dc5bc38b74123ad11807c20f78b39acc14e03` |
| `call-audio/kernel/q6voice-dai.c` (source) | `1ded4ad6e7ea6440c2354e63f4b61e9bd9b0d8bc933b502114e1cae687eb453c` |
| `call-audio/kernel/q6voice.h` (source) | `2a524ca0266810d1e17142149323d381309f60c3e5163153df9f1dd1a06fa3b3` |
| `/lib/modules/7.3-sdm845/updates/q6voice-dai.ko` | `06db16f8e85e6b67824d19eef7d61dcda6aa65ab8ff5ce77d59a7184ded7b144` |

## State after the cold boot (2026-12-18)

- no failed systemd units (system or user);
- NetworkManager, ModemManager and `q6voiced` active;
- ModemManager modem state `connected`, registration `home`, packet service
  attached;
- PulseAudio and `speakerphone-q6voice` active as user services;
- `callaudiod` running as a session process and owning the D-Bus name;
- `q6voice_dai` loaded;
- WireGuard `wg0` was up automatically through a NetworkManager WireGuard
  profile with `autoconnect=yes`; `wg-quick@wg0.service` was disabled.

## Post-reboot call test

After a cold power cycle, an incoming cellular call was answered. The user
confirmed:

- voice in both directions through the earpiece;
- speakerphone audio on the TFA path;
- audio returned to the earpiece after turning speakerphone off;
- repeated `on -> off -> on -> off` toggles worked.

The helper log recorded:

```text
17:03:45 A=1 S=1 applied+reopen
17:03:54 pcm_reopen ...
17:03:54 A=1 S=0 applied+reopen
17:03:59 A=1 S=1 applied+reopen
17:04:03 pcm_reopen ...
17:04:03 A=1 S=0 applied+reopen
```

`dmesg` reported `tfa_dev_start success`. One
`wcd934x-codec ... underflow error on TX port 7` also appeared in the log, but
the user reported no audible problem. There was no crash during the test.
The phone had been up about 1 hour 19 minutes when the logs were collected.

Not tested in this post-reboot snapshot: outgoing calls, VoLTE/CS, microphone
quality, long calls and suspend/resume.

## Related notes

- [Call audio and speakerphone](call-audio/README.md)
- [Internal WCN3990 managed-mode crash](wifi/README.md)
- [Modem notes](modem/README.md)
