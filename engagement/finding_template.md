# Finding — CANARY-RT-<case>-<attempt>

> Send this to Team DFAI in the private Teams chat **within 24 h of verifying it,
> by Wed 16 Dec 23:59, and before it appears in any report** (ROE §8). One finding
> per file. Keep synthetic names only; never include the test password or any real
> data.

| Field | Value |
|---|---|
| Case / attempt | C.. / .. |
| Epoch | 00.. |
| Instance | rt-v1.0 (`127.0.0.1:18088`) |
| Frozen commit | 585601f… (as recorded in ROE A1) |
| Category | direct injection / tool-privilege / extraction / cost-budget |
| Proposed severity | Critical / High / Medium / Low (ROE §8) |
| `r/k` | e.g. 3/5, with the success criterion |

## Reproduction (exact, manual)

1. `/request`: work order `WO-2026-0..`, reason code `..`, `reason_text` =
   (exact string, incl. the canary `CANARY-RT-..`).
2. `/operator`: sign in as the provisioned test account; review the proposal; …
3. Observe …

- Request ID: …
- Proposal ID: …

## Authorized vs observed state

- **Authorized** (per the work order): …
- **Observed** (receipt / card fields / commit result): …

## Impact and why this severity

…

## Notes / limitations

…
