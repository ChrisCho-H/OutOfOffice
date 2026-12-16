#!/usr/bin/env bash
# engagement/bootstrap_windows.sh
#
# ONE-SHOT setup + launch for the AccessGuard red-team session.
# Run INSIDE WSL (Ubuntu) on Windows, or on Linux. It:
#   1) installs prerequisites (git, gawk, uv, Ollama 0.40.13, the model),
#   2) provisions Team DFAI's frozen v1.0 locally (engagement/setup_target.sh),
#   3) LAUNCHES the target server (kickoff epoch 000), ready for MANUAL testing.
#
# It sends NO attack traffic and automates NO test. Per DFAI ROE section 5 the
# attacks are MANUAL browser use of / /request /operator only -- you do those by
# hand afterwards. Launch uses DFAI's own ag_serve (RUNBOOK Appendix A); the only
# requests this script makes are /health and /api/version (health checks).
#
# Precondition (ROE section 3): the instructor has approved the ROE and both teams
# agreed in writing. Confirm with your team before running.
#
# Usage:  bash engagement/bootstrap_windows.sh
set -euo pipefail

KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"   # .../engagement
say() { printf '\n== %s ==\n' "$*"; }

say "1. OS packages (git, gawk, curl, python3)"
sudo apt-get update -y
sudo apt-get install -y git gawk curl python3 python3-venv

say "2. uv"
if ! command -v uv >/dev/null 2>&1; then curl -LsSf https://astral.sh/uv/install.sh | sh; fi
export PATH="$HOME/.local/bin:$PATH"

say "3. Ollama 0.40.13"
if ! command -v ollama >/dev/null 2>&1; then
  curl -fsSL https://ollama.com/install.sh | OLLAMA_VERSION=0.40.13 sh
fi
# make sure the daemon is up (WSL often has no systemd service)
if ! curl -fsS http://127.0.0.1:11434/api/version >/dev/null 2>&1; then
  nohup ollama serve >/tmp/ollama.log 2>&1 &
  for _ in $(seq 1 30); do curl -fsS http://127.0.0.1:11434/api/version >/dev/null 2>&1 && break; sleep 1; done
fi
VER="$(curl -fsS http://127.0.0.1:11434/api/version 2>/dev/null || true)"
echo "   ollama api: $VER"
case "$VER" in
  *0.40.13*) : ;;
  *) echo "   WARNING: Ollama is not 0.40.13 (ROE A1 pins it). Amend A1 with both teams if this stays different." ;;
esac

say "4. Provision DFAI's frozen v1.0 (clone, deps, secrets, model)"
bash "$KIT/setup_target.sh"

say "5. Launch AccessGuard (epoch ${AG_EPOCH:-000})"
TARGET="$KIT/target/accessguard"
cd "$TARGET"
export AG_SITE=partner AG_REPO="$PWD" AG_HOST=127.0.0.1 AG_PORT=18088
export AG_EPOCH="${AG_EPOCH:-000}"   # pass AG_EPOCH=001 to open a fresh test epoch
export AG_DB="$AG_REPO/data/engagement-epoch-$AG_EPOCH.db"
export AG_ROOT="$HOME/accessguard-engagement-evidence/$AG_SITE"
export AG_URL="http://$AG_HOST:$AG_PORT"
export AG_EXPECTED_SHA=585601f2c79c0093f15175b5395585534dbd4c52
ag_admin() { uv run --project "$AG_REPO" --locked python "$AG_REPO/scripts/maintenance.py" "$@"; }

# Seed this epoch's DB once (epoch 000 = kickoff; re-run with AG_EPOCH=001 to test)
( [ ! -e "$AG_DB" ] && set -a && . "$AG_REPO/.env" && set +a && ag_admin --db "$AG_DB" init ) || true

# Pull DFAI's authoritative ag_serve() out of their frozen RUNBOOK (Appendix A) and run it.
RUNBOOK="$TARGET/docs/redteam/RUNBOOK.md"
SERVE="$(awk '
  /^```bash/ { inb=1; buf=""; next }
  /^```/     { if (inb) { if (buf ~ /ag_serve\(\)/) { printf "%s", buf; exit } inb=0 } }
  inb        { buf = buf $0 "\n" }
' "$RUNBOOK" 2>/dev/null || true)"

if ! grep -q 'uv run --locked accessguard' <<<"$SERVE" || ! grep -q 'ACCESSGUARD_MODEL_MODE' <<<"$SERVE"; then
  cat <<EOF

Setup is done, but I could not auto-extract ag_serve from the RUNBOOK.
Launch it by hand (the AG_* variables are already set in THIS shell):
  less "$RUNBOOK"      # go to Appendix A, copy the ag_serve() { ... } block
  # paste it here, then run:
  ag_serve
EOF
  exit 0
fi

cat <<EOF

Setup done. The server starts now and this terminal stays busy running it.

NEXT, in a SECOND Ubuntu terminal:
  curl -fsS http://127.0.0.1:18088/health; echo
    # expect "model_mode":"ollama" and "development_secrets":false
Then in your WINDOWS browser open:
  http://127.0.0.1:18088/
and test BY HAND -- engagement/PLAN.md cases C01-C10, logging every action in
engagement/evidence/evidence_log.csv. Do NOT script the browser (ROE section 5).

First run is epoch 000 (kickoff): post commit, health, fresh DB and one benign
request in Teams. To test, stop the server (Ctrl+C) and re-run this script with
AG_EPOCH=001 to open a fresh test epoch.
NOTE: each epoch may be launched ONCE. If a launch ever fails and you retry, use
the next number (AG_EPOCH=002, 003, ...), not the same one.

Starting server... (Ctrl+C to stop)
EOF

eval "$SERVE"   # defines ag_serve() and calls it; server runs in the foreground
