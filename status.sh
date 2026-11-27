#!/usr/bin/env bash
# status.sh — a universal status prober. Point it at anything and it reports
# how that thing is doing. Everything plugs in the same way:
#
#   status.sh [opts] <thing> [<thing> …]
#
# Things (auto-detected; scheme overrides):
#   path:FILE          is a file there? size? growing? how old?
#   dir:DIR            is a dir there? how many entries? newest?
#   proc:NAME|pid:N    is a process running? cpu%? elapsed?
#   svc:UNIT           is a systemd unit active? uptime?
#   url:URL            http(s) — status code? latency? bytes?
#   cmd:"PROBE"        run any shell probe and show its output
#   sqlite:DB:TABLE    how many rows in a table? (python3)
#   FILE | URL | UNIT | COMMAND          auto-detected otherwise
#
# Options:
#   -w N     watch mode: repeat every N seconds
#   -j       machine-readable JSON lines
#   -q       only print problems (quiet)
#
# Examples:
#   status.sh /data/verse_vectors.db proc:vecbuild url:https://relay.…/health
#   status.sh -w 30 -q proc:levi-relay svc:levi url:https://ritual-nu.vercel.app

set -u
WATCH=""
JSON=0
QUIET=0

while getopts "w:jqh" opt; do
  case "$opt" in
    w) WATCH="$OPTARG" ;;
    j) JSON=1 ;;
    q) QUIET=1 ;;
    h) sed -n '2,26p' "$0"; exit 0 ;;
  esac
done
shift $((OPTIND - 1))

emit() { # key value [verdict]  (verdict: ok|warn|bad|info)
  local k="$1" v="$2" verdict="${3:-ok}"
  if [ "$QUIET" = 1 ] && [ "$verdict" = "ok" ]; then return; fi
  if [ "$JSON" = 1 ]; then
    printf '{"thing":"%s","field":"%s","value":"%s","verdict":"%s"}\n' \
      "$CUR_THING" "$k" "$v" "$verdict"
  else
    printf "%-22s %s\n" "$k:" "$v"
  fi
  case "$verdict" in bad) GLOBAL=1;; esac
}

stamp() { [ "$JSON" = 1 ] && return; printf -- '── %s ──\n' "$(date '+%H:%M:%S')"; }

age() { # seconds -> human
  local s="${1:-0}"; [ "$s" -lt 0 ] 2>/dev/null && s=0
  if   [ "$s" -lt 90 ];  then echo "${s}s"
  elif [ "$s" -lt 5400 ]; then echo "$((s/60))m"
  elif [ "$s" -lt 86400 ]; then echo "$((s/60/60))h$(( (s/60)%60 ))m"
  else echo "$((s/86400))d$(( (s%86400)/3600 ))h"; fi
}

probe_file() {
  local f="$1"
  if [ ! -e "$f" ]; then emit exists "MISSING" bad; return; fi
  if [ ! -f "$f" ]; then emit kind "not-a-file (dir?)" warn; return; fi
  local sz mtime now
  sz=$(stat -c %s "$f" 2>/dev/null || echo 0)
  mtime=$(stat -c %Y "$f" 2>/dev/null || echo 0)
  now=$(date +%s)
  emit size "$sz bytes" ok
  emit modified "$(age $((now - mtime))) ago" ok
  # growth sample (only for small or any file — 0.8s sample)
  sleep 0.8
  local sz2; sz2=$(stat -c %s "$f" 2>/dev/null || echo 0)
  local rate=$(( (sz2 - sz) * 5 / 4 ))
  emit growth "${rate}/s" "$([ "$rate" -gt 0 ] && echo ok || echo info)"
}

probe_dir() {
  local d="$1"
  if [ ! -d "$d" ]; then emit exists "MISSING" bad; return; fi
  local n newest
  n=$(ls -1 "$d" 2>/dev/null | wc -l)
  newest=$(ls -1t "$d" 2>/dev/null | head -1)
  emit entries "$n" ok
  emit newest "${newest:-—}" ok
}

probe_proc() {
  local name="$1" pids cpu etime pid p
  pids=$(pgrep -x "$name" 2>/dev/null || true)
  [ -z "$pids" ] && pids=$(pgrep -f "$name" 2>/dev/null || true)   # script names live in the cmdline, not comm
  if [ -z "$pids" ]; then emit running "NO" bad; return; fi
  emit running "YES (${pids//$'\n'/ })" ok
  for pid in $pids; do
    read -r cpu etime < <(ps -o pcpu=,etime= -p "$pid" 2>/dev/null || echo "- -")
    emit "pid $pid" "cpu ${cpu}% · up ${etime:-?}" ok
  done
}

probe_pid() {
  local pid="$1"
  if ! kill -0 "$pid" 2>/dev/null; then emit running "NO" bad; return; fi
  local cpu etime comm
  read -r cpu etime comm < <(ps -o pcpu=,etime=,comm= -p "$pid" 2>/dev/null || echo "- - -")
  emit running "YES ($comm)" ok
  emit "pid $pid" "cpu ${cpu:-?}% · up ${etime:-?}" ok
}

probe_svc() {
  local u="$1" state sub since
  if ! systemctl cat "$u" >/dev/null 2>&1; then emit exists "NO UNIT" bad; return; fi
  state=$(systemctl is-active "$u" 2>/dev/null || echo unknown)
  since=$(systemctl show -p ActiveEnterTimestamp --value "$u" 2>/dev/null | sed 's/ [A-Z]*$//')
  emit state "$state" "$([ "$state" = active ] && echo ok || echo bad)"
  emit active-since "${since:-—}" info
}

probe_url() {
  local u="$1" out start
  start=$(date +%s%N)
  out=$(curl -s -o /dev/null --max-time 10 -w '%{http_code} %{time_total} %{size_download}' "$u" 2>/dev/null || echo "000 0 0")
  local code t sz; read -r code t sz <<<"$out"
  if [ "$code" -ge 500 ] || [ "$code" = 000 ]; then emit http "DOWN (${code})" bad
  elif [ "$code" -ge 400 ]; then emit http "${code}" warn
  else emit http "${code} · ${t}s · ${sz}b" ok; fi
}

probe_cmd() {
  local p="$1" out
  out=$(bash -c "$p" 2>&1 | head -6)
  emit output "$(printf '%s' "$out" | tr '\n' '|' | cut -c1-200)" info
  [ -n "$out" ] || emit status "no output" warn
}

probe_sqlite() {
  local db="$1" tbl="$2"
  command -v python3 >/dev/null 2>&1 || { emit rows "python3 missing" warn; return; }
  if [ ! -f "$db" ]; then emit exists "MISSING" bad; return; fi
  local n
  n=$(python3 -c "import sqlite3;c=sqlite3.connect('file:$db?mode=ro',uri=True);print(c.execute(f'SELECT COUNT(*) FROM \"$tbl\"').fetchone()[0])" 2>&1)
  case "$n" in
    ''|*Error*|*error*) emit rows "ERR ($n)" warn ;;
    *) emit rows "$n" ok ;;
  esac
}

probe_one() { # sets CUR_THING + dispatches
  local a="$1" scheme body rem
  GLOBAL=0
  case "$a" in
    file:*)  CUR_THING="$a"; probe_file "${a#file:}" ;;
    dir:*)   CUR_THING="$a"; probe_dir  "${a#dir:}" ;;
    proc:*)  CUR_THING="$a"; probe_proc "${a#proc:}" ;;
    pid:*)   CUR_THING="$a"; probe_pid  "${a#pid:}" ;;
    svc:*)   CUR_THING="$a"; probe_svc  "${a#svc:}" ;;
    url:*)   CUR_THING="$a"; probe_url  "${a#url:}" ;;
    cmd:*)   CUR_THING="$a"; probe_cmd  "${a#cmd:}" ;;
    sqlite:*) CUR_THING="$a"; probe_sqlite "$(echo "${a#sqlite:}" | cut -d: -f1)" "$(echo "${a#sqlite:}" | cut -d: -f2-)" ;;
    *) # auto-detect
      CUR_THING="$a"
      if [ "${a:0:4}" = http ]; then probe_url "$a"
      elif [ -e "$a" ]; then [ -d "$a" ] && probe_dir "$a" || probe_file "$a"
      elif systemctl cat "$a" >/dev/null 2>&1; then probe_svc "$a"
      elif pgrep -x "$a" >/dev/null 2>&1 || pgrep -f "$a" >/dev/null 2>&1; then probe_proc "$a"
      elif command -v "$a" >/dev/null 2>&1; then probe_cmd "$a"
      else emit verdict "UNKNOWN (no such file, proc, unit, url, or command)" bad; fi
      ;;
  esac
  [ "$QUIET" = 1 ] || emit verdict "$([ "$GLOBAL" = 1 ] && echo UNHEALTHY || echo OK)" "$([ "$GLOBAL" = 1 ] && echo bad || echo ok)"
}

[ $# -gt 0 ] || { sed -n '2,26p' "$0"; exit 2; }

if [ -n "$WATCH" ]; then
  while :; do
    stamp
    for a in "$@"; do probe_one "$a"; [ "$JSON" = 1 ] || echo; done
    sleep "$WATCH"
  done
else
  for a in "$@"; do probe_one "$a"; [ "$JSON" = 1 ] || echo; done
fi
exit 0