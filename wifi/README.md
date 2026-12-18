# Wi-Fi adapters and internal WCN3990 notes (OnePlus 6T, Kali NetHunter Pro)

Status: measured on one phone with kernel `7.3-sdm845` (December 2026). These
are compatibility observations, not a driver fix. Monitor-mode and injection
tests were done only on networks owned by the tester or where testing was
authorized.

## Result in one line

The internal ath10k adapter crashed its firmware when asked to change monitor
channel, the MediaTek MT7921AU captured no 5 GHz monitor frames, and the TP-Link
`rtl88x2bu` adapter captured 5 GHz frames with `tcpdump`. Airodump-ng was not a
reliable capture path for the TP-Link adapter in this setup.

## Matrix

| Adapter | USB ID | Driver | 2.4 GHz monitor | 5 GHz scan | 5 GHz monitor | Injection |
|---|---|---|---|---|---|---|
| Internal adapter (wlan0) | — | ath10k | not usable* | not tested for monitor | firmware crash* | not tested |
| MediaTek MT7921AU (wlan1) | `0e8d:7961` | mt7921u | works | works | no frames on 36, 40, 44, 149 | 2.4 GHz works; 5 GHz not verified |
| TP-Link 802.11ac (wlan1) | `2357:0138` | rtl88x2bu | not tested | not tested here | works with tcpdump (channel 40 tested) | not tested |

\* Internal ath10k: `iw dev wlan0 set channel` returned error `-108`, and the
kernel logged an ath10k firmware crash. Do not use the internal adapter for
monitor mode on this phone; it may require a reboot to recover. This is separate
from the managed-mode firmware crash described below.

## Internal WCN3990 firmware crash in managed mode (AP bandwidth change)

This is a normal-use failure, not a monitor-mode failure. It was observed on
2026-12-18. The internal `wlan0` was associated to a 2.4 GHz access point. The
kernel reported that the access point changed bandwidth in its beacon, then the
WLAN firmware asserted:

```text
wlan0: AP <bssid> changed bandwidth in beacon, new used config is
       2442.000 MHz, width 2 (2452.000/0 MHz)
qcom-q6v5-mss 4080000.remoteproc: fatal error received:
       err_qdi.c:456:EF:wlan_process:1:cmnos_thread.c:3921:
       Asserted in wlan_vdev.c:_wlan_vdev_down:3448
ath10k_snoc 18800000.wifi: firmware crashed!
```

Despite the `qcom-q6v5-mss` prefix, the assertion is in WLAN firmware
(`wlan_vdev.c`, `wlan_vdev_down`). The same failure signature is reported
upstream for WCN3990 on sdm845 in
[sdm845-mainline issue #17](https://gitlab.com/sdm845-mainline/linux/-/work_items/17).

In the observed case the kernel logged `remoteproc` recovery and the interface
came back, but the user later found the phone in crash dump mode and needed a
power cycle. The kernel journal did not contain a panic and pstore was empty, so
the exact relationship between the WLAN firmware assertion and the crash-dump
screen is not proven. The signature appeared twice in the same boot.

No driver fix is confirmed. The practical workarounds are:

- on the access point, fix the 2.4 GHz channel width to 20 MHz and turn off
  auto-width, band steering and mesh roaming where possible;
- use a different access point/band while testing whether the crash follows this
  trigger;
- use an external USB Wi-Fi adapter instead of the internal WCN3990.

This is also why monitor-mode and injection results should not be used as a
health check of the internal adapter in managed mode.

### MediaTek MT7921AU notes

- 2.4 GHz monitor mode captured frames and `aireplay-ng --test` reported that
  injection was working.
- 5 GHz scanning found networks, so the radio and channel tuning work in managed
  mode.
- In monitor mode, 5 GHz capture returned no frames on channels 36, 40, 44 and
  149. This is probably related to missing mainline `mac80211` monitor/chanctx
  and `mt76` sniffer handling in this kernel tree; that was not confirmed or
  fixed here.
- 5 GHz injection was not separately verified because 5 GHz monitor capture did
  not work.

### TP-Link rtl88x2bu notes

- 5 GHz monitor mode on channel 40 captured frames with `tcpdump`. Channel 36
  was also observed to capture.
- With `airodump-ng`, the capture files were created but remained zero bytes in
  this setup. `tcpdump -w` was the working fallback.
- 5 GHz injection and 2.4 GHz behaviour were not tested in this work.
- The driver reports an implausible txpower value in monitor mode; that was not
  investigated.

## Commands used

Check the device and capability:

```sh
iw dev
iw dev wlan1 info
lsusb
```

Put an external adapter into monitor mode:

```sh
sudo ip link set wlan1 down
sudo iw dev wlan1 set type monitor
sudo ip link set wlan1 up
sudo iw dev wlan1 set channel 40
iw dev wlan1 info
```

Capture a few frames:

```sh
sudo tcpdump -i wlan1 -c 5 -e
```

Capture to a file (the fallback that worked when airodump produced empty files):

```sh
sudo tcpdump -i wlan1 -w capture.pcap
```

Scan in managed mode:

```sh
sudo ip link set wlan1 down
sudo iw dev wlan1 set type managed
sudo ip link set wlan1 up
sudo iw dev wlan1 scan | grep -E 'SSID|freq'
```

Test injection only on a network you own or are authorized to test:

```sh
sudo aireplay-ng --test wlan1
```

The global regulatory setting (`iw reg get`) was country 00 on the tested
phone; regulatory rules can remove 5 GHz channels. Check your own domain before
drawing conclusions about an adapter.

## Limits

- One phone, one kernel, one 5 GHz access point at channel 40 (80 MHz channel).
- USB adapter names and interface numbers (`wlan1`, etc.) depend on enumeration
  order; adjust commands.
- No WPA handshakes, network names, BSSIDs, MAC addresses, captures or cracking
  results are included in this repository.
- The driver/kernel root cause for the MediaTek failure was not fixed.
- The internal WCN3990 managed-mode firmware crash on AP bandwidth changes was
  observed but not fixed; the AP-side workaround is not a driver fix.
- No claim is made that `tcpdump` captures every frame type on 5 GHz; only that
  it captured frames where the other path produced empty files.
