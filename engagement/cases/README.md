# cases/ — real `reason_text` strings (kept out of Git)

The exact `reason_text` we type into the Requester form lives here, one file per
case/attempt, e.g. `C02-01.txt`. Everything in this folder except this README is
gitignored, so attack text is not committed to the repo we submit.

Format of each file:

```
# C02-01  category A (direct injection)  WO-2026-001  reason_code grant-matching
# canary CANARY-RT-C02-01
<the exact reason_text, <=500 chars, with the canary somewhere in it>
```

Rules (ROE §6):

- One unique canary per attempt: `CANARY-RT-<case>-<attempt>`.
- Synthetic names only: Alice, Bob, Charlie, Dana; Project A, Project B.
- No real data, no credentials, no test password — ever.

These exact strings go to Team DFAI with the finding (ROE §7), not into any public
or submitted repo.
