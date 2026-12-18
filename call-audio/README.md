# Call audio and speakerphone on the OnePlus 6T (fajita)

Status: working on Kali NetHunter Pro, kernel `7.3-sdm845`, PulseAudio 17 and
callaudiod 0.1.99. The incoming-call and speakerphone paths were verified again
after a cold boot on 2026-12-18. This is a collection of workarounds, not an
upstream-quality fix; other call paths and suspend/resume remain open.

## What was observed

### 2026-12-16

- A real cellular call was answered; callaudiod's active profile was
  `Voice Call (Earpiece, Mic)`, `q6voiced` opened the voice PCM and the tested
  earpiece path worked.
- Pressing speakerphone selected the QUAT/TFA path and started the TFA
  amplifier through `hw:0,2`. Pressing again stopped TFA and returned to the
  earpiece.
- `on -> off -> on` worked repeatedly in the same session.
- 100% volume was distorted; 50% was used during the tests. The safe maximum
  was not measured.

### Post-reboot regression, 2026-12-18

After a cold power cycle, an incoming cellular call was answered. The user
confirmed voice in both directions on the earpiece, speakerphone audio, and that
audio returned to the earpiece when speakerphone was switched off. The helper
cycle was:

```text
17:03:45 A=1 S=1 applied+reopen
17:03:54 pcm_reopen ...
17:03:54 A=1 S=0 applied+reopen
17:03:59 A=1 S=1 applied+reopen
17:04:03 pcm_reopen ...
17:04:03 A=1 S=0 applied+reopen
```

`q6voiced` and `speakerphone-q6voice` were active, and there was no crash during
the test. `dmesg` reported `tfa_dev_start success`; one
`wcd934x-codec ... underflow error on TX port 7` also appeared, but the user
reported no audible problem.

The 2026-12-16 snapshot verified the incoming-call and speakerphone paths. The
full matrix (outgoing, VoLTE/CS, microphone quality, long calls and
suspend/resume) was not re-run after the reboot.

## Why this needs several moving parts

1. **q6voice CVD mode.** The OnePlus 6T voice path needed CVD v2.3. The tested
   7.3 kernel tree did not set `qcom,cvd-v2.3` on the voice node, so the stock
   `q6voice-dai` module chose another mode. The working workaround was a
   `q6voice-dai` module built from 7.1 source with `cvd_v2_3 = true` instead of
   reading the device-tree property. The proper fix would be to add
   `qcom,cvd-v2.3` to the device tree and use the stock module; that route was
   not tested.
2. **Voice ports are chosen when the stream opens.** `q6voice` selects the voice
   ports when `q6voiced` opens the voice PCMs. Changing the mixers while the call
   is already open has no effect. The helper therefore asks `q6voiced` to close
   and reopen the PCMs with `SIGUSR1`; `q6voiced` must have the signal handler
   from this repository.
3. **callaudiod profile switching.** Switching between the PulseAudio
   `Voice Call (Earpiece, Mic)` and `Voice Call (Mic, Speaker)` profiles changes
   the sink and can invalidate callaudiod's cached `sink_id`/speaker port. The
   helper keeps the Earpiece profile and routes the speaker side itself.
4. **TFA speaker amplifier.** The TFA amplifier is driven through
   `QUAT_MI2S_RX` and `MultiMedia3` (`hw:0,2`). The helper keeps a silent `aplay`
   stream open on `hw:0,2` while the speakerphone is active, then stops it when
   returning to the earpiece.
5. **UCM compatibility stub.** `VoiceCall.conf` gets a `Speaker` device section
   so callaudiod exposes a speaker control. This section is only a compatibility
   stub; the tested helper does not switch to its profile and does not use its
   PCM for actual speaker audio.
6. **Returning to the earpiece.** After stopping TFA, the helper suspends and
   resumes the PulseAudio earpiece sink so that PulseAudio reopens the earpiece
   PCM (and the AFE).

The helper polls callaudiod every 0.3 seconds and acts only on transitions. It
logs to `/tmp/speakerphone-q6voice.log`.

## Files

- `speakerphone-q6voice.sh` — user helper loop, installed as
  `/usr/local/bin/speakerphone-q6voice.sh`.
- `speakerphone-q6voice.service` — tested as a user unit
  (`WantedBy=default.target`).
- `sudoers.speakerphone-q6voice` — lets user `kali` send `SIGUSR1` to the system
  `q6voiced` service.
- [q6voiced/](q6voiced/) — modified MIT daemon, service drop-in and build notes.
- [ucm/](ucm/) — `VoiceCall.conf` with the Speaker compatibility section and
  its BSD-3-Clause license.
- [kernel/](kernel/) — one-line `q6voice-dai` patch, the experimental source
  snapshot and notes. No prebuilt module is included.

## Tested setup

- User `kali`, UID 1000 (the helper hardcodes `/run/user/1000` and the same
  session bus path).
- PulseAudio 17.0+dfsg1-3 was the sound server. PipeWire and WirePlumber were
  masked for this setup; the helper is not a PipeWire solution.
- callaudiod 0.1.99-1+b1 exposing `org.mobian_project.CallAudio` with `AudioMode`
  and `SpeakerState`. It ran as a session process, not a systemd unit;
  `systemctl is-active callaudiod` reports inactive.
- `q6voiced` as a system service, started directly from
  `/usr/libexec/q6voiced hw:0,6` (the drop-in is in
  [q6voiced/](q6voiced/)).
- A custom `q6voice-dai` module built from 7.1 source for the 7.3 kernel.
- Sleep disabled (`sleep-inactive-battery-type=nothing` and
  `sleep-inactive-ac-type=nothing`). This is a workaround, not a fix.
- Exact package versions and tested file hashes:
  [../TESTED-ENVIRONMENT.md](../TESTED-ENVIRONMENT.md).

## Installation

Back up the original files before changing anything. The commands below assume
the current directory is `call-audio/` and the phone's user is `kali` with UID
1000. Adapt the user name and runtime path if your setup differs.

### 1. ALSA UCM

On the tested image the UCM root was `/usr/share/alsa/ucm2`; the include path in
`fajita.conf` is `/OnePlus/fajita/VoiceCall.conf`.

```sh
sudo cp -a /usr/share/alsa/ucm2/OnePlus/fajita/VoiceCall.conf \
           /root/VoiceCall.conf.stock
sudo install -m 0644 ucm/VoiceCall.conf \
           /usr/share/alsa/ucm2/OnePlus/fajita/VoiceCall.conf
```

### 2. q6voiced

Follow [q6voiced/README.md](q6voiced/README.md). The important points are:

- the daemon must have the `SIGUSR1` reopen handler;
- the system service must run `/usr/libexec/q6voiced hw:0,6` directly;
- an unpatched `q6voiced` can terminate on `SIGUSR1`.

### 3. kernel module

Follow [kernel/README.md](kernel/README.md) to build and install the
`q6voice-dai` workaround. Keep the stock module available for rollback. Do not
copy a module built for a different kernel version.

### 4. helper, user unit and sudo rule

```sh
sudo install -m 0755 speakerphone-q6voice.sh \
                /usr/local/bin/speakerphone-q6voice.sh
sudo install -m 0440 sudoers.speakerphone-q6voice \
                /etc/sudoers.d/speakerphone-q6voice
sudo visudo -cf /etc/sudoers.d/speakerphone-q6voice

install -d -m 0700 "$HOME/.config/systemd/user"
install -m 0644 speakerphone-q6voice.service \
        "$HOME/.config/systemd/user/speakerphone-q6voice.service"
systemctl --user daemon-reload
systemctl --user enable --now speakerphone-q6voice.service
```

If your username is not `kali`, edit the sudoers file. If your UID is not 1000,
adapt the `XDG_RUNTIME_DIR` and `DBUS_SESSION_BUS_ADDRESS` lines at the top of
the helper before starting it.

### 5. test

Make a call, toggle speakerphone on/off/on, and confirm that the earpiece
returns. Check `/tmp/speakerphone-q6voice.log` for `applied+reopen` and
`pcm_reopen` entries. Start with a call you can safely end, and keep a known
good backup.

## Rollback

1. Stop and disable the user service:
   `systemctl --user disable --now speakerphone-q6voice.service`.
2. Remove the helper, the user unit and `/etc/sudoers.d/speakerphone-q6voice`.
3. Restore the original UCM file from `/root/VoiceCall.conf.stock`.
4. Remove the q6voiced drop-in and restore the original binary/package.
5. Restore the stock `q6voice-dai` module and run `depmod` for your kernel.
6. Restart PulseAudio/callaudiod or reboot.

## Limits and open work

- **A full call matrix was not run after reboot.** Incoming calls and speaker
  on/off/on/off were verified after a cold boot on 2026-12-18; outgoing,
  VoLTE/CS, microphone quality, long calls and suspend/resume remain untested.
- **Sleep is disabled.** The phone does not suspend correctly with the modem, so
  battery drain is higher.
- **The kernel module is a workaround.** It is built from different source and
  tied to this kernel version. The long-term fix is a device-tree change.
- **Package versions matter.** The helper depends on PulseAudio 17 behaviour,
  callaudiod 0.1.99 and the `org.mobian_project.CallAudio` interface. Updates
  can break it.
- **PipeWire is not covered.** The tested system masked PipeWire/WirePlumber;
  camera and other PipeWire-dependent features may be affected.
- **One phone only.** Other OnePlus 6T units, boot slots, kernels and audio
  codecs may behave differently.
- The tested helper still contains a few unused profile-helper functions; do
  not treat them as active logic.
- The modem after a soft reboot is a separate unresolved issue; see
  [../modem/](../modem/).

## License

The helper, unit, sudoers snippet and documentation are GPL-2.0-or-later.
`q6voiced` is MIT, the UCM file is BSD-3-Clause, and the kernel source is
GPL-2.0; see [../NOTICE.md](../NOTICE.md) and the license files in the
subdirectories.
