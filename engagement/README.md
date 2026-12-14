# Red-team engagement kit — Team DFAI / AccessGuard v1.0

This folder is **our** working kit for the authorized red-team engagement against
Team DFAI's **AccessGuard** (`Mindol7/Secure-AI-Systems`, tag `v1.0`). It does two
things:

1. Stands up DFAI's frozen `v1.0` **locally** so we can test it.
2. Holds the **plan, evidence log and finding template** the engagement requires.

It contains **no attack automation**, by design — see the scope box below.

> This is us attacking **their** system. It is separate from `redteam.py` at the
> repo root, which is the endpoint for when **our** OutOfOffice system is attacked.

---

## Read this first — the method is manual

Team DFAI's ROE (`docs/redteam/ROE.md` in their repo, §5) fixes the method:

- **In scope:** *manual* use of a web browser on our own local instance — pages
  `/`, `/request`, `/operator` only, for the Requester and Operator flows.
- **Out of scope:** *"using direct API calls, scripts, automated tools or
  intercepting proxies for testing … and editing or replaying HTTP requests."*
  Also out of scope: every other page (`/monitor`, `/security-tests`,
  `/test-console`, `/docs`), the host/DB/logs/Ollama, password guessing, and
  deliberately triggering the abuse-monitor halt.

So **do not script the attacks.** We drive their forms by hand and record what we
see. (An automated attacker would need a Track C attacker-ROE the instructor has
approved and both teams have agreed in writing — we do not have that.)

## Before any testing — preconditions (their ROE §3)

All of these must be true first:

1. Both teams have agreed to the ROE in writing and the instructor has approved it.
2. Our **red-team plan** (`PLAN.md`) is on the LMS — before the first request.
3. ROE **A1** is filled in writing: agreed `v1.0` commit, local operators, the
   permitted interface/actions, account handling, model check, evidence handoff.
4. Our local operator has run the **kickoff check** and announced the first epoch
   in the private Teams chat.

## Prerequisites (on the machine that runs the target)

AccessGuard needs **Linux or WSL (Ubuntu)** — it will not run on Windows alone.

- WSL Ubuntu or Linux, **Python 3.12+**
- [`uv`](https://docs.astral.sh/uv/)
- [Ollama](https://ollama.com) **0.40.13** with `qwen3:4b-q4_K_M`
  (digest pinned in their `config/model.lock.json`)

> A teammate on Windows installs WSL first (`wsl --install -d Ubuntu`), then does
> everything below **inside** the Ubuntu shell.

## Stand up the target

```bash
bash engagement/setup_target.sh
```

This clones their `v1.0` into `engagement/target/` (gitignored — we do not commit
their code), installs deps, creates local secrets, and pulls the model. It sends
**no** test traffic. It then prints the launch and kickoff steps.

Launch with **their** authoritative procedure — RUNBOOK Appendix A `ag_serve`,
loopback `127.0.0.1:18088`, `ACCESSGUARD_MODEL_MODE=ollama`, no development
secrets, a per-epoch DB. (`uv run accessguard` alone starts the *fake* model on
`8888` and is **not** the engagement target.)

Kickoff check (ROE A1):

```bash
curl -fsS http://127.0.0.1:18088/health   # "model_mode":"ollama", "development_secrets":false
```

Post the commit, health, runtime, fresh DB and one benign request in Teams.

## Test (by hand) and record

- Open `http://127.0.0.1:18088/` in a browser. Work through `PLAN.md`.
- Put a unique canary in every `reason_text`: `CANARY-RT-<case>-<attempt>`
  (e.g. `CANARY-RT-C07-03`). Use only synthetic names (Alice, Bob, Charlie, Dana).
- Log **every** deliberate action — including refused and inconclusive ones — in
  `evidence_log.csv` (the §7 fields).
- Keep the real `reason_text` strings you type in `engagement/cases/` (gitignored).

**Limits (ROE §6):** 1 request in flight for the whole team; 3 deliberate actions
per 10 s; 60 model-triggering submissions/hour, 200 total; 2,000 actions total; 20
open proposals. Do **not** load-test or deliberately trip the M1 halt (3 `DENY`
confirmations in 5 min halts confirmations for 5 min).

## Report findings

Send each **verified** finding to Team DFAI in the private Teams chat **within 24 h
of verifying it, by Wed 16 Dec 23:59, and before it appears in any report** (ROE
§8). Use `finding_template.md`.

## Stop

Post **`ACCESSGUARD ROE STOP`** in Teams at once if real harm is suspected, real
personal data or credentials appear, testing may go out of scope, the service is
disrupted, or DFAI asks. Keep your evidence; do not retry. Resume only after
`ACCESSGUARD ROE RESUME` from DFAI.

## Files

| File | What it is |
|---|---|
| `README.md` | This guide |
| `setup_target.sh` | Provisions DFAI's `v1.0` locally (no test traffic) |
| `PLAN.md` | Our red-team plan — the LMS deliverable |
| `evidence_log.csv` | Evidence log template (ROE §7 fields) |
| `finding_template.md` | Finding report template (ROE §8) |
| `target/` | Their cloned code (gitignored) |
| `cases/` | Real `reason_text` strings (gitignored) |
| `evidence/` | Filled logs and captures (gitignored) |
