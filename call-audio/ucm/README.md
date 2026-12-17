# VoiceCall.conf (UCM) with a Speaker compatibility stub

`VoiceCall.conf` is the OnePlus 6T (fajita) voice-call UCM configuration used in
the tested Kali NetHunter Pro setup. It is based on the ALSA `alsa-ucm-conf`
file by Caleb Connolly and Joel Selvaraj (BSD-3-Clause); the original headers
are kept in the file. See [LICENSE.BSD-3-Clause](LICENSE.BSD-3-Clause).

## What was changed

A `SectionDevice."Speaker"` was appended. It exists so callaudiod can expose a
speaker control/profile:

```text
SectionDevice."Speaker" {
	Comment "Speaker (temporary earpiece-route compatibility for callaudiod)"

	EnableSequence [
		cset "name='RX INT0_1 MIX1 INP0' RX0"
	]

	DisableSequence [
		cset "name='RX INT0_1 MIX1 INP0' ZERO"
	]

	Value {
		PlaybackPriority 100
		PlaybackPCM "hw:${CardId},0"
		PlaybackVolume "RX0 Digital Volume"
	}
}
```

This is a compatibility stub, not the real speaker path. In the tested setup
the helper kept the Earpiece profile and routed TFA/QUAT independently. The
actual speaker amplifier is opened in the helper; the stub should not be read as
a working `hw:0,2` speaker route.

## Path

On the tested image the UCM root was `/usr/share/alsa/ucm2`; `fajita.conf`
includes `/OnePlus/fajita/VoiceCall.conf`.

```sh
sudo cp -a /usr/share/alsa/ucm2/OnePlus/fajita/VoiceCall.conf \
           /root/VoiceCall.conf.stock
sudo install -m 0644 VoiceCall.conf \
           /usr/share/alsa/ucm2/OnePlus/fajita/VoiceCall.conf
```

Restore the backup to roll back. This file is specific to the OnePlus 6T; do not
copy it to another device.

## License

BSD-3-Clause, copyright the ALSA project and the original authors. See
[LICENSE.BSD-3-Clause](LICENSE.BSD-3-Clause).
