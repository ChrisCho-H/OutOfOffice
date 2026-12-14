#!/usr/bin/env bash
# engagement/setup_target.sh
#
# Stand up Team DFAI's AccessGuard v1.0 LOCALLY so we can test it by hand.
#
# This script ONLY provisions the target instance (clone, deps, secrets, model).
# It sends NO test traffic. Per Team DFAI's ROE section 5, testing is MANUAL
# browser use of /, /request and /operator only; scripts, automated tools, direct
# API calls, intercepting proxies and replayed HTTP requests are OUT OF SCOPE.
# Do not add any to this script.
#
# Run inside WSL (Ubuntu) or Linux. Windows alone will not work.
set -euo pipefail

REPO_URL="https://github.com/Mindol7/Secure-AI-Systems.git"
TAG="v1.0"
# Verify this against the commit both teams record in ROE A1 before testing.
EXPECTED_COMMIT="585601f2c79c0093f15175b5395585534dbd4c52"

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="$HERE/target/accessguard"   # gitignored: their code is not committed here

echo "== Prerequisite check =="
for c in git uv ollama; do
  command -v "$c" >/dev/null 2>&1 || { echo "MISSING: $c  (see engagement/README.md)"; exit 1; }
done
python3 --version

echo "== 1. Clone the frozen v1.0 (or reuse an existing clone) =="
if [ ! -d "$TARGET/.git" ]; then
  mkdir -p "$HERE/target"
  git clone --branch "$TAG" "$REPO_URL" "$TARGET"
fi
cd "$TARGET"
git fetch --tags --quiet
git checkout --quiet "$TAG"
HEAD_SHA="$(git rev-parse HEAD)"
echo "cloned commit: $HEAD_SHA"
if [ -n "$EXPECTED_COMMIT" ] && [ "$HEAD_SHA" != "$EXPECTED_COMMIT" ]; then
  echo "WARNING: commit does not match EXPECTED_COMMIT in this script."
  echo "Confirm the agreed v1.0 commit in ROE A1 before opening any test epoch."
fi

echo "== 2. Install dependencies (uv, locked) =="
uv sync --locked

echo "== 3. Local secrets (.env, created once, mode 0600) =="
if [ ! -f .env ]; then
  uv run --locked python scripts/generate_secrets.py --output .env
else
  echo ".env already exists; keeping it (delete it yourself to regenerate)."
fi

echo "== 4. Pull the pinned model =="
ollama pull qwen3:4b-q4_K_M
echo "Verify the model weights against config/model.lock.json (ROE A1):"
echo "  uv run python scripts/verify_model.py --artifact weights_sha256 <path to ollama blob>"

cat <<'NEXT'

== Provisioning done. Next steps are MANUAL ==

1. LAUNCH with Team DFAI's authoritative procedure, not an ad-hoc command:
   RUNBOOK Appendix A "ag_serve" -- loopback 127.0.0.1:18088,
   ACCESSGUARD_MODEL_MODE=ollama, no development secrets, a per-epoch DB
   (data/engagement-epoch-NNN.db).
   NOTE: "uv run accessguard" alone starts the FAKE model on 8888 and is NOT
   the engagement target.

2. KICKOFF CHECK (ROE A1):
   curl -fsS http://127.0.0.1:18088/health
   must show  "model_mode":"ollama"  and  "development_secrets":false
   Post the commit, health, runtime, fresh DB and one benign request in Teams.

3. TEST BY HAND in a browser at http://127.0.0.1:18088/ -- pages /, /request and
   /operator only. Follow engagement/PLAN.md and record every action in
   engagement/evidence_log.csv. Do not script the browser or call the API.
NEXT
