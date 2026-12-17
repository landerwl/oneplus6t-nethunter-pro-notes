# q6voiced (modified, SIGUSR1 reopen build)

`q6voiced.c` is a modified copy of the postmarketOS
[q6voiced](https://gitlab.postmarketos.org/postmarketOS/q6voiced) daemon. q6voiced
itself is MIT-licensed; see [LICENSE](LICENSE).

The tested snapshot uses the ALSA library (`alsa/asoundlib.h`), not the
tinyalsa API used by some newer upstream revisions. Treat this as the version
that was tested on the phone, not as current upstream.

## Changes from upstream

- `SIGUSR1` sets a reopen request. While a call is active, the daemon closes and
  reopens the voice PCMs, so q6voice picks up the current port mixers.
- If an active call has no PCMs open (for example after a lost race), the main
  loop retries `q6voiced_open()`.
- The service drop-in runs `/usr/libexec/q6voiced hw:0,6` directly. In the
  tested setup this was needed so that `systemctl kill -s SIGUSR1 q6voiced`
  reaches the daemon and not an intermediate wrapper.

An unmodified q6voiced does not handle `SIGUSR1`; a signal can terminate it.
Install this build before enabling the speakerphone helper.

## Build

Dependencies on Debian/Kali:

```sh
sudo apt install build-essential pkg-config libdbus-1-dev libasound2-dev
gcc -O2 -o q6voiced q6voiced.c $(pkg-config --cflags --libs libdbus-1 alsa)
```

The build was done on the phone for the same architecture. Prebuilt binaries
are deliberately not included.

## Install

The tested phone already had a system-level `q6voiced.service` (from the
distribution/package). This repository only adds the drop-in that overrides its
`ExecStart`; it does not provide a complete service unit for other distros.

```sh
sudo install -m 0755 q6voiced /usr/libexec/q6voiced
sudo install -d /etc/systemd/system/q6voiced.service.d
sudo install -m 0644 q6voiced.service.d/direct.conf \
                /etc/systemd/system/q6voiced.service.d/direct.conf
sudo systemctl daemon-reload
sudo systemctl restart q6voiced
```

The daemon runs as a system service and opens the voice PCMs. The user helper in
the parent directory sends `SIGUSR1` through:

```sh
sudo systemctl kill -s USR1 q6voiced
```

## Rollback

Remove `/etc/systemd/system/q6voiced.service.d/direct.conf`, restore the original
`/usr/libexec/q6voiced` (for example reinstall the package), then:

```sh
sudo systemctl daemon-reload
sudo systemctl restart q6voiced
```

## Limits

- The source snapshot was tested with PulseAudio 17/callaudiod 0.1.99 on the
  OnePlus 6T; it is not a general q6voiced release.
- Current upstream may have changed APIs and build requirements.
- The helper depends on the `SIGUSR1` handler; do not mix the helper with an
  unmodified daemon.
- `.ko` modules, `q6voiced` binaries and captured audio are not included.
