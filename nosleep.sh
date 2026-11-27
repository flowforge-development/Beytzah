#!/usr/bin/env bash
# nosleep.sh — keep the machine awake (no suspend, no idle-sleep, no blank).
# Usage:  nosleep.sh [start|status|stop|help]
set -u

PIDFILE="${TMPDIR:-/tmp}/nosleep.pid"
LOG="${TMPDIR:-/tmp}/nosleep.log"
WHY="Long-running job — keep the machine awake (nosleep.sh)"

usage() { sed -n '2,4p' "$0"; echo "usage: nosleep.sh [start|status|stop|help]"; }

start() {
  if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
    echo "nosleep already running (pid $(cat "$PIDFILE"))"
    return 0
  fi
  nohup bash "$0" run >>"$LOG" 2>&1 &
  echo $! > "$PIDFILE"
  echo "nosleep started (pid $!) — log: $LOG"
}

run() {
  # Preferred: systemd-logind inhibit — blocks sleep, idle action, and lid
  # switch while the (sleeping) child lives. exec so the pidfile pid IS the
  # inhibitor: kill it later and the inhibit is released cleanly.
  if command -v systemd-inhibit >/dev/null 2>&1; then
    echo "$(date): holding systemd-inhibit (sleep, idle, handle-lid-switch): $WHY"
    exec systemd-inhibit --what=sleep:idle:handle-lid-switch --why="$WHY" \
      bash -c 'while :; do sleep 86400; done'
  fi

  # Fallback: periodic screensaver/blanking pokes (X11 + freedesktop).
  echo "$(date): no systemd-inhibit — using xset/dbus poke loop"
  while :; do
    if [ -n "${DISPLAY:-}" ] && command -v xset >/dev/null 2>&1; then
      xset s off     2>/dev/null || true
      xset -dpms     2>/dev/null || true
      xset s noblank 2>/dev/null || true
    fi
    if command -v dbus-send >/dev/null 2>&1; then
      dbus-send --session --dest=org.freedesktop.ScreenSaver \
        --type=method_call /org/freedesktop/ScreenSaver \
        org.freedesktop.ScreenSaver.Inhibit \
        string:"nosleep" string:"$WHY" 2>/dev/null || true
    fi
    sleep 300
  done
}

status() {
  echo "== nosleep =="
  if [ -f "$PIDFILE" ]; then
    p=$(cat "$PIDFILE")
    if kill -0 "$p" 2>/dev/null; then
      echo "running: pid $p"
    else
      echo "NOT running (stale pidfile: $p is dead)"
    fi
  else
    echo "not started"
  fi
  if command -v systemd-inhibit >/dev/null 2>&1; then
    echo "-- logind inhibitors --"
    systemd-inhibit --list 2>/dev/null | sed -n '4,$p' || echo "(inhibit list failed)"
  fi
  echo "-- recent log --"
  tail -3 "$LOG" 2>/dev/null
}

stop() {
  if [ -f "$PIDFILE" ]; then
    p=$(cat "$PIDFILE")
    kill "$p" 2>/dev/null && echo "stopped pid $p (inhibit released with it)"
    # also catch a detached fallback-loop child
    pkill -f "nosleep.sh run" 2>/dev/null || true
    rm -f "$PIDFILE"
  else
    echo "not running"
  fi
}

case "${1:-start}" in
  start)   start ;;
  run)     run ;;
  status)  status ;;
  stop)    stop ;;
  -h|--help|help) usage ;;
  *)       usage ;;
esac