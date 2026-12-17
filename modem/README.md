# Modem notes (ModemManager on the OnePlus 6T)

Status: **unresolved.** The phone normally registered and used mobile data, but
after a software reboot the modem could come up in a bad state. No reliable
automatic fix is included.

## What was seen

- After a soft reboot, ModemManager sometimes left modem 0 disabled or in
  `sim-missing`, with messages such as `QMI GW primary session index unknown`.
- Manually enabling could bring it back:

  ```sh
  mmcli -L
  mmcli -m any
  mmcli -m any --enable
  ```

- A full power-off/power-on (not just a software reboot) reliably recovered the
  modem in the tested cases.
- One ModemManager 1.24.3 failure produced:

  ```text
  mm_iface_modem_count_bearers: assertion failed: (max >= ctx.count)
  ```

  After that crash the modems stayed disabled; a manual enable restored LTE.

## Things not to do

- **Do not reset the modem remoteproc.** The one attempted remoteproc reset
  produced a kernel crash dump on this phone.
- Do not run aggressive `mmcli --scan-modems` loops while ModemManager is still
  starting; that was observed to make the modem end in `sim-missing`/failed.
- Do not treat the experimental script as a fix. It was disabled in the final
  configuration.

## Experimental files

The `experimental/` folder contains the boot-time script that was tried:

- `modem-autostart.sh` — waits for ModemManager and the modem, tries `--enable`,
  and uses one scan fallback only after a long wait.
- `modem-autostart.service` — would run the script at boot.

It was **not enabled** in the working setup. Keep console/physical access before
experimenting, and be prepared to recover by a full power cycle. The script's
log is `/var/log/modem-autostart.log`.

## Open work

- Find why ModemManager/ModemManager's QMI setup leaves the modem disabled after
  a soft reboot.
- Test a proper boot ordering or a ModemManager fix rather than a scan loop.
- Re-test suspend/resume; the phone does not currently sleep with the modem.

Related notes: [../call-audio/](../call-audio/) for the voice path that uses the
modem, and the root [README](../README.md) for the overall status.
