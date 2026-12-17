#!/bin/bash
export XDG_RUNTIME_DIR=/run/user/1000
export DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus
LOG=/tmp/speakerphone-q6voice.log
last_a=""; last_s=""
earpiece() {
  amixer -q -D hw:0 cset name='SLIMBUS_0_RX Voice Mixer VoiceMMode1' 1
  amixer -q -D hw:0 cset name='QUAT_MI2S_RX Voice Mixer VoiceMMode1' 0
}
speaker() {
  amixer -q -D hw:0 cset name='QUAT_MI2S_RX Voice Mixer VoiceMMode1' 1
  amixer -q -D hw:0 cset name='SLIMBUS_0_RX Voice Mixer VoiceMMode1' 0
}
signal_q6voiced() { sudo -n /usr/bin/systemctl kill -s USR1 q6voiced 2>/dev/null; }
set_profile() { pactl set-card-profile 0 "$1" 2>/dev/null; }
TFA_PIDFILE=/tmp/speakerphone-tfa.pid
start_tfa() {
  amixer -q -D hw:0 cset name='QUAT_MI2S_RX Audio Mixer MultiMedia3' 1
  if [ ! -s "$TFA_PIDFILE" ] || ! kill -0 "$(cat "$TFA_PIDFILE")" 2>/dev/null; then
    aplay -q -D hw:0,2 -f S16_LE -r 48000 -c 2 /dev/zero >/dev/null 2>&1 &
    echo $! > "$TFA_PIDFILE"
  fi
}
kill_tfa() {
  if [ -s "$TFA_PIDFILE" ]; then kill "$(cat "$TFA_PIDFILE")" 2>/dev/null; rm -f "$TFA_PIDFILE"; fi
}
stop_tfa() {
  kill_tfa
  amixer -q -D hw:0 cset name='QUAT_MI2S_RX Audio Mixer MultiMedia3' 0
}
reopen_earpiece_pcm() {
  sink=$(LC_ALL=C pactl list sinks short 2>/dev/null | awk '$2 ~ /Voice_Call__Earpiece__sink/ {print $2; exit}')
  if [ -n "$sink" ]; then
    pactl suspend-sink "$sink" 1 2>/dev/null
    sleep 0.2
    pactl suspend-sink "$sink" 0 2>/dev/null
    sleep 0.2
    echo "$(date +%T) pcm_reopen sink=$sink" >> "$LOG"
  fi
}
current_profile() {
  LC_ALL=C pactl list cards 2>/dev/null | awk -F': ' '/Active Profile:/{print $2; exit}'
}
wait_profile() {
  target="$1"; i=0; p=""
  while [ $i -lt 30 ]; do
    p=$(current_profile)
    [ "$p" = "$target" ] && { echo "$(date +%T) profile=$p" >> "$LOG"; return 0; }
    sleep 0.1; i=$((i+1))
  done
  echo "$(date +%T) profile_timeout target='$target' got='$p'" >> "$LOG"
  return 1
}
kill_tfa
earpiece
last_s=0
while true; do
  A=$(busctl --user get-property org.mobian_project.CallAudio /org/mobian_project/CallAudio org.mobian_project.CallAudio AudioMode 2>/dev/null | awk '{print $2}')
  S=$(busctl --user get-property org.mobian_project.CallAudio /org/mobian_project/CallAudio org.mobian_project.CallAudio SpeakerState 2>/dev/null | awk '{print $2}')
  [ -z "$A" ] && A=0; [ -z "$S" ] && S=0
  if [ "$A" != "$last_a" ]; then
    if [ "$A" = "0" ]; then kill_tfa; earpiece; last_s=0; fi
    last_a="$A"
  fi
  if [ "$A" = "1" ] && [ "$S" != "$last_s" ]; then
    # Keep the active Earpiece profile: switching VoiceCall profiles changes the
    # PulseAudio sink and invalidates callaudiod's cached sink_id/speaker_port.
    # TFA is powered independently via hw:0,2 + q6voice QUAT.
    if [ "$S" = "1" ]; then
      sleep 0.2
      speaker
      start_tfa
      sleep 0.2
    else
      sleep 0.2
      stop_tfa
      earpiece
      reopen_earpiece_pcm
    fi
    signal_q6voiced
    echo "$(date +%T) A=$A S=$S applied+reopen" >> "$LOG"
    last_s="$S"
  fi
  sleep 0.3
done
