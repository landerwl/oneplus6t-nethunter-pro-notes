#!/bin/bash
# Bring the ModemManager modem up after boot.
# Do NOT scan while ModemManager is still initializing the modem: an aggressive
# scan loop during boot caused the modem to end up in sim-missing/failed.
# Wait for modem0 to appear, enable it if disabled, then wait for registration.
# Only if no modem appears after a long wait, do a single scan fallback.
LOG=/var/log/modem-autostart.log

log() { echo "$(date -Is) $*" >> "$LOG"; }
state() {
  mmcli -m any 2>/dev/null | grep -m1 'state:' | \
    sed -E 's/\x1B\[[0-9;]*[mK]//g; s/.*state:[[:space:]]*([a-zA-Z]+).*/\1/'
}
have_modem() { mmcli -L 2>/dev/null | grep -q '/Modem/'; }
registered() { mmcli -m any 2>/dev/null | grep -qE 'registration: (home|roaming)'; }

log "start"
for i in $(seq 1 60); do
  systemctl is-active --quiet ModemManager && break
  sleep 1
done

# Wait for modem0 to appear WITHOUT scanning.
for i in $(seq 1 90); do
  if have_modem; then break; fi
  sleep 1
done

if ! have_modem; then
  log "modem not visible after 90s; one scan fallback"
  mmcli --scan-modems >/dev/null 2>&1
  for i in $(seq 1 30); do
    if have_modem; then break; fi
    sleep 1
  done
fi

if ! have_modem; then
  log "no modem after wait/scan; giving up"
  exit 1
fi

# Enable if disabled/unknown.
for i in $(seq 1 30); do
  st=$(state)
  log "enable loop state=${st:-none}"
  case "$st" in
    disabled|unknown|"")
      mmcli -m any --enable >/dev/null 2>&1
      sleep 2
      ;;
    *)
      break
      ;;
  esac
done

# Wait for registration (LTE/UMTS).
for i in $(seq 1 60); do
  if registered; then
    log "registered"
    exit 0
  fi
  st=$(state)
  if [ "$st" = "disabled" ] || [ -z "$st" ]; then
    mmcli -m any --enable >/dev/null 2>&1
  fi
  sleep 2
done

log "not registered state=$(state) registration=$(mmcli -m any 2>/dev/null | grep -m1 registration: | tr -d ' \t')"
exit 1
