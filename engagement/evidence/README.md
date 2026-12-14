# evidence/ — filled logs and captures (kept out of Git)

Working copies of the evidence go here: the filled-in `evidence_log.csv`, screen
captures, and the redacted handoff material for Team DFAI. Everything except this
README is gitignored.

Keep (ROE §7, §10):

- the filled evidence log (copy of `../evidence_log.csv`);
- per-epoch notes and screenshots keyed by request ID / canary;
- the redacted `request_done` / `confirm` log lines our instance operator exports
  for cited request IDs.

Our local instance operator keeps the raw DB backups, audit-chain checks and full
logs outside this repo until final grades are confirmed. Never store real
credentials, the test password or personal data here.
