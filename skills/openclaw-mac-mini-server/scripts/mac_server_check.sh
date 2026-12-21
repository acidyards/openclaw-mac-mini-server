#!/bin/bash
# Read-only health check for a Mac (mini) that runs OpenClaw 24/7.
# Prints one line per check: OK / WARN / FAIL, plus the fix. Changes nothing, needs no sudo.
#   bash mac_server_check.sh [--openclaw /path/to/openclaw]
set -u
OPENCLAW="${OPENCLAW_BIN:-$(command -v openclaw || true)}"
[ "${1:-}" = "--openclaw" ] && OPENCLAW="$2"
OC_HOME="${OPENCLAW_HOME:-$HOME/.openclaw}"
WARN=0; FAIL=0
ok()   { printf 'OK    %s\n' "$1"; }
warn() { printf 'WARN  %s\n      fix: %s\n' "$1" "$2"; WARN=$((WARN+1)); }
fail() { printf 'FAIL  %s\n      fix: %s\n' "$1" "$2"; FAIL=$((FAIL+1)); }

[ "$(uname)" = "Darwin" ] || { echo "This check is for macOS."; exit 2; }
echo "== Power"
PM=$(pmset -g 2>/dev/null)
val() { echo "$PM" | awk -v k="$1" '$1==k {print $2; exit}'; }
[ "$(val sleep)" = "0" ] && ok "system sleep disabled" || fail "system sleep is $(val sleep) min; the Mac stays awake only while some app holds an assertion" "sudo pmset -a sleep 0"
[ "$(val autorestart)" = "1" ] && ok "restarts after power loss" || fail "autorestart is off: after a power cut the Mac stays off" "sudo pmset -a autorestart 1"
[ "$(val womp)" = "1" ] && ok "wake on network enabled" || warn "wake on network (womp) is off" "sudo pmset -a womp 1"
[ "$(val disksleep)" = "0" ] && ok "disk sleep disabled" || warn "disk sleep is $(val disksleep) min" "sudo pmset -a disksleep 0"

echo "== Login after reboot"
FV=$(fdesetup status 2>/dev/null)
AUTOLOGIN=$(defaults read /Library/Preferences/com.apple.loginwindow autoLoginUser 2>/dev/null || true)
if echo "$FV" | grep -q "On"; then
  warn "FileVault is on: after a power cut the Mac waits at the unlock screen and LaunchAgents (gateway, pipeline) do not start until someone logs in" "Accept it and log in remotely after outages, or turn FileVault off and enable automatic login (System Settings > Users & Groups), weighing the security trade-off"
elif [ -n "$AUTOLOGIN" ]; then ok "automatic login as $AUTOLOGIN"; else
  warn "no automatic login: LaunchAgents start only after a user logs in" "System Settings > Users & Groups > Automatically log in as"
fi

echo "== OpenClaw gateway"
if [ -z "$OPENCLAW" ]; then fail "openclaw CLI not found on PATH" "pass --openclaw /absolute/path"; else
  GS=$("$OPENCLAW" gateway status 2>&1)
  echo "$GS" | grep -qi "running" && ok "gateway running" || fail "gateway not running" "openclaw gateway start; check ~/Library/Logs/openclaw/gateway.log"
  echo "$GS" | grep -qi "version manager\|nvm" && warn "gateway service uses Node from nvm; a Node upgrade or nvm change can break it after a reboot" "install a system Node 22.19+/24 (brew install node@24), then: openclaw doctor --repair"
  LINT=$("$OPENCLAW" doctor --lint --json 2>/dev/null || true)
  echo "$LINT" | grep -qi "plaintext\|plain text\|SecretRef" && warn "secrets (bot token, gateway token) stored in plain text in openclaw.json" "openclaw secrets configure && openclaw secrets apply, then openclaw secrets audit --check"
fi
PL="$HOME/Library/LaunchAgents/ai.openclaw.gateway.plist"
[ -f "$PL" ] && grep -q "<key>KeepAlive</key>" "$PL" && ok "gateway LaunchAgent has KeepAlive" || warn "gateway LaunchAgent missing or without KeepAlive" "openclaw gateway install"

echo "== Disk and logs"
FREE_GB=$(df -g "$HOME" | awk 'NR==2 {print $4}')
[ "${FREE_GB:-0}" -ge 20 ] && ok "${FREE_GB} GB free" || fail "only ${FREE_GB} GB free" "find big files: du -sh $OC_HOME/* | sort -h | tail"
BIG=$(find "$OC_HOME" "$HOME/Library/Logs/openclaw" /tmp/openclaw -type f \( -name '*.log' -o -name '*.jsonl' \) -size +1G 2>/dev/null | head -5)
if [ -n "$BIG" ]; then warn "log files over 1 GB: $(echo "$BIG" | tr '\n' ' ')" "rotate by size (see tick.sh in openclaw-telegram-triggers) and stop logging per-item skips"; else ok "no log file over 1 GB"; fi
SESS=$(find "$OC_HOME/agents" -name '*.trajectory.jsonl' 2>/dev/null | wc -l | tr -d ' ')
[ "${SESS:-0}" -lt 20000 ] && ok "$SESS session trajectories" || warn "$SESS session trajectories on disk" "archive old sessions or check what keeps starting agent runs (openclaw-token-audit)"

echo "== Your LaunchAgents"
for p in "$HOME"/Library/LaunchAgents/*.plist; do
  [ -e "$p" ] || continue
  label=$(defaults read "$p" Label 2>/dev/null) || continue
  case "$label" in com.apple.*|com.google.*|com.microsoft.*) continue;; esac
  line=$(launchctl print "gui/$(id -u)/$label" 2>/dev/null | awk -F'= ' '/last exit code/ {print $2; exit}')
  if launchctl print "gui/$(id -u)/$label" >/dev/null 2>&1; then
    case "$line" in
      "") ok "$label loaded (running, no exit recorded)";;
      0|"(never exited)") ok "$label loaded (last exit $line)";;
      *) warn "$label last exit code $line" "tail its StandardErrorPath log";;
    esac
  else warn "$label not loaded" "launchctl bootstrap gui/$(id -u) $p"; fi
done

echo; echo "Summary: $FAIL fail, $WARN warn"
[ "$FAIL" -eq 0 ]
