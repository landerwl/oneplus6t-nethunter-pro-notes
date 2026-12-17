# Wi-Fi adapters on the OnePlus 6T (Kali NetHunter Pro): 5 GHz monitor notes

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
monitor mode on this phone; it may require a reboot to recover.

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
- No claim is made that `tcpdump` captures every frame type on 5 GHz; only that
  it captured frames where the other path produced empty files.
