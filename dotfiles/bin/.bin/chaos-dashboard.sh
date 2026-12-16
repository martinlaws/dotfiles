#!/usr/bin/env bash
# chaos-dashboard.sh — run the chaos dashboard's server as a supervised service on :2424.
#
# Loaded by ca.mlaws.chaos-dashboard (~/dotfiles/config/launchd/). It exists for
# the desk panel (reMarkable 2), which fetches /frame.raw from this server, so
# it has to be up without anyone opening a tab.
#
# It runs dashboard/src/server.ts (node:http) from source through tsx: no
# framework and no build step, so a restart is a second or two.
#
# Four things here look like boilerplate and are not:
#
# 1. PATH. The autosave plists set PATH=/opt/homebrew/bin:… which resolves
#    Homebrew's node (v26.8.2). dashboard/node_modules was installed under fnm's
#    default (v24.13.0). That is a silent major-version swap, not a "command not
#    found" you would notice. The fnm ALIAS path below is stable across reboots;
#    `which node` is NOT — it returns ~/.local/state/fnm_multishells/<PID>_<ts>/
#    which is per-shell and gone after a restart.
#
# 2. The host gate. ~/dotfiles is shared with the MacBook Pro, and
#    dashboard/.cache/calendar.json is git-TRACKED on purpose (remote /morning
#    has no `hey` binary and reads the committed copy). Two machines refreshing
#    it on a timer, both with autosave fswatch committing, fight over a tracked
#    file — and a laptop that has been shut for a day would push a stale cache
#    that /morning then trusts. Studio only.
#
# 3. exit 0 on every precondition failure. The plist's KeepAlive is
#    {SuccessfulExit: false}: a crash (non-zero) relaunches after the throttle,
#    and an exit 0 stays down until someone fixes the cause and kickstarts it.
#    Say what broke, in the log, and stop.
#
# 4. exec, not a child. launchd supervises the server process itself, so its
#    signals reach it and a crash is the server's own exit code.

set -uo pipefail

export PATH="$HOME/.local/share/fnm/aliases/default/bin:$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"

DASHBOARD="$HOME/code/chaos/dashboard"
EXPECT_HOST="${CHAOS_DASHBOARD_HOST:-studio}"
LABEL="ca.mlaws.chaos-dashboard"

# Timestamped, because the agent this replaces failed 1,279 consecutive times
# into an untimestamped log and nobody could tell when it had started.
log() { printf '%s  %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"; }

# /usr/sbin/scutil by absolute path: launchd's PATH has no /usr/sbin, and the old
# `hostname -s` fallback followed the network (2026-09-23). Unreadable → unknown.
host="$(/usr/sbin/scutil --get LocalHostName 2>/dev/null || true)"; host="${host:-unknown}"
if [ "$host" != "$EXPECT_HOST" ]; then
  log "✗ not the dashboard host — this is '$host', expected '$EXPECT_HOST'. Not starting."
  log "  The calendar cache is git-tracked; two machines on a timer fight over it."
  exit 0
fi

[ -d "$DASHBOARD" ] || { log "✗ $DASHBOARD not present. Not starting."; exit 0; }
cd "$DASHBOARD" || { log "✗ cannot cd to $DASHBOARD. Not starting."; exit 0; }

command -v node >/dev/null 2>&1 || {
  log "✗ node not on PATH — is ~/.local/share/fnm/aliases/default/bin still there?"
  exit 0
}
[ -d node_modules/tsx ] || {
  log "✗ node_modules/tsx missing — run 'npm ci' in $DASHBOARD, then:"
  log "    launchctl kickstart -k gui/\$(id -u)/$LABEL"
  exit 0
}
[ -f src/server.ts ] || {
  log "✗ src/server.ts missing — is $DASHBOARD on a commit from before the server? Not starting."
  exit 0
}

# 127.0.0.1 deliberately: /frame.raw renders by pointing headless Chrome at this
# same server, and the desk panel reaches it only through the tether's ssh -R
# tunnel over the USB cable. No reason to put the whole dashboard —
# every reader, every client name — on the LAN.
#
# `node --import tsx`, not the tsx CLI and not `npm start`: one process, the
# server itself, so launchd supervises it directly and its pid is the one the
# frame's renders name. The server binds 127.0.0.1 itself; PORT is the port.
log "starting src/server.ts on 127.0.0.1:2424 (node $(node --version))"
PORT=2424 exec node --import tsx src/server.ts
