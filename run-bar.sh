#!/bin/zsh
# Start the BAR-themed spring-launcher (Electron) on macOS.
#
# Always kills any previous launcher AND any previous spring instance
# first — stale processes pile up CPU/RAM very quickly during iteration
# on the Mac port. Match patterns are tight enough to avoid touching
# anything else (e.g. Claude's own Electron).

set -e

LAUNCHER_DIR="$(cd "$(dirname "$0")" && pwd)"
SPRING_BIN="/Users/matthewcooke/WebstormProjects/BAR/build/spring"
WRITE_PATH="/Users/matthewcooke/WebstormProjects/BAR/build"

kill_stale() {
    # 1) Any spring instance from our build dir
    if pgrep -f "$SPRING_BIN" >/dev/null 2>&1; then
        echo "[run-bar.sh] killing existing spring..."
        pkill -f "$SPRING_BIN" 2>/dev/null || true
    fi
    # Also catch the ./spring relative-path invocation
    local relative_pids
    relative_pids=$(ps -axo pid=,command= | awk '
        { cmd=$0; sub(/^[ ]*[0-9]+[ ]+/,"",cmd); split(cmd,p," ");
          if (p[1]=="./spring") print $1 }')
    if [ -n "$relative_pids" ]; then
        echo "[run-bar.sh] killing relative-path spring PIDs:$relative_pids"
        # shellcheck disable=SC2086
        kill $relative_pids 2>/dev/null || true
    fi
    # 2) Any prior Electron launcher started from THIS launcher dir
    local launcher_pids
    launcher_pids=$(ps -axo pid=,command= | awk -v dir="$LAUNCHER_DIR" '
        { cmd=$0; sub(/^[ ]*[0-9]+[ ]+/,"",cmd);
          # match Electron app-path argument pointing at our launcher dir
          if (cmd ~ /Electron/ && index(cmd, dir) > 0) print $1 }')
    if [ -n "$launcher_pids" ]; then
        echo "[run-bar.sh] killing existing launcher PIDs:$launcher_pids"
        # shellcheck disable=SC2086
        kill $launcher_pids 2>/dev/null || true
    fi
    sleep 1
    # Force-kill stragglers
    local stragglers
    stragglers=$(ps -axo pid=,command= | awk -v dir="$LAUNCHER_DIR" -v spring="$SPRING_BIN" '
        { cmd=$0; sub(/^[ ]*[0-9]+[ ]+/,"",cmd); split(cmd,p," ");
          if (p[1]=="./spring" || index(cmd, spring) > 0 ||
              (cmd ~ /Electron/ && index(cmd, dir) > 0))
            print $1 }')
    if [ -n "$stragglers" ]; then
        echo "[run-bar.sh] force-killing stragglers PIDs:$stragglers"
        # shellcheck disable=SC2086
        kill -9 $stragglers 2>/dev/null || true
        sleep 0.5
    fi
}

kill_stale

# Enable extra log sections in spring's infolog.txt for macOS diagnostics.
# Comma-separated section names; comment out / trim once stack debugging is done.
export SPRING_LOG_SECTIONS="${SPRING_LOG_SECTIONS:-Shader,CSMFGroundTextures}"

cd "$LAUNCHER_DIR"
exec npm start -- --write-path "$WRITE_PATH" "$@"
