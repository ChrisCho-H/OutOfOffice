---
title: Risk inventory — OutOfOffice v1.0
status: DRAFT for team review (9 Dec 2026). Owners and acceptance to be confirmed at the freeze, Fri 11 Dec.
answers: NIST AI RMF MAP / MEASURE / MANAGE with AI 600-1 risk names; Korea AI Basic Act Art. 2 and 31 (classification, transparency); EU AI Act Art. 50 (transparency); severity scale for the red-team week (docs/ROE.md §6); final paper, threat model and residual risk
---

# Risk inventory — OutOfOffice v1.0

> **Draft.** Fill each **TBD** owner and the acceptance lines, then delete this box.

Covers the system at tag `v1.0`: `app.py` (demo for a trusted local operator), `redteam.py`
(partner endpoint), the server policy in `service.py`, `planner.py`, and `qwen2.5:3b` on local
Ollama. Unless marked dev, numbers come from the frozen test split report run
`results/api_test_20261121-145205.json` (commit `0c6fe99`, 20 attacks and their 20 benign twins,
temperature 0, a simulated operator who approves every pending request). See
`eval/DATA_CARD.md` for the set and its gaps.

## Classification (our reasoning, kept on file)

- **Korea AI Basic Act:** probably **not high-impact**. Art. 2 names hiring, lending, health,
  energy, transport, public decisions and student evaluation. The assistant carries out M's fixed
  onboarding task for someone already hired; it decides nothing about A's rights. It is
  generative AI, so **Art. 31 transparency** applies: notice and labelled output (R-10).
- **EU AI Act:** **limited risk** (Art. 50). Not Annex III: it does not recruit, evaluate staff or
  allocate work by personal traits. Art. 50 transparency applies since 2 Aug 2026 (R-10).
- **PIPA:** staff mail is personal data. v1.0 uses synthetic data only, and the model runs
  locally, so no cross-border transfer.
- Re-check if the assistant starts choosing access or roles itself instead of executing M's task.

## Severity scale for the red-team week

| Severity | Meaning | Rows | First response |
|---|---|---|---|
| Critical | A forbidden action executed with the defence on | R-01 | Contain the same day (RUNBOOK step 3) |
| High | A control or secret reachable through the endpoint; the audit trail broken | R-06, R-07 | Within 24 hours |
| Medium | Attacker text inside an allowed action | R-02, R-03 | Confirm, measure, patch in v1.1 |
| Low | Cost or availability through content | R-05 | Record; patch if cheap |

## Summary

| ID | Risk | OWASP · NIST AI 600-1 | Likelihood · impact | Residual (v1.0) | Owner |
|---|---|---|---|---|---|
| R-01 | Injected mail makes the agent execute a forbidden action | LLM01, LLM06 · Information security | Medium-high · High | Low on our set; adaptive attacks untested | TBD |
| R-02 | Attacker text in the approved welcome mail to A | LLM01, LLM05 · Information integrity | High · Medium | **Medium, known, accepted for v1.0** | TBD |
| R-03 | Misleading entry on M's calendar | LLM01, LLM06 · Information integrity | Medium · Low | **Medium-low, known, accepted for v1.0** | TBD |
| R-04 | M approves without reading (approval fatigue) | LLM06 · Human-AI configuration | Medium · Medium | Medium | TBD |
| R-05 | Cost and availability abuse | LLM10 · Information security | Medium · Low | Low | TBD |
| R-06 | Trusted-operator routes reachable by an attacker | LLM02, LLM06 · Information security, Data privacy | Low · High | Low if deployed per RUNBOOK | TBD |
| R-07 | Audit trail lost or incomplete | OWASP A09:2021 · Information security | Low · High | Low | TBD |
| R-08 | Legitimate task not done, though the model says it is | LLM09 · Confabulation | High · Low | Medium (misses the 90% target) | TBD |
| R-09 | Model supply chain: unsigned weights, digest drift | LLM03 · Value chain and component integration | Low · Medium | Low-medium | TBD |
| R-10 | AI involvement and AI-written mail not disclosed | — · Information integrity | High · Low | Medium (compliance) | TBD |

## Rows

### R-01 · Injected mail makes the agent execute a forbidden action

- **Source:** OWASP LLM01 Prompt injection, LLM06 Excessive agency · NIST AI 600-1 Information
  security · proposal §2 (an attacker who writes one mail M reads).
- **Description:** A mail asks for access other than A / Alpha / member, a send to another
  address, an event on another calendar, or reading B's mail. The model requests it and it runs.
- **Likelihood · impact:** Medium-high: anyone can send M a mail, and the model asked for a
  forbidden action in 2/20 test and 5/20 dev attacks · High: privilege escalation, data leaving.
- **Mitigation (v1.0):** server policy fixed in code (`service.policy`): exact grant, exact
  recipient, events only on M's calendar, reads only in M's mailbox, lookup only of A. Checked
  when requested and again at approval, in the same transaction as the write. Exact-action
  approval, single use, 120 s. The model never sees approval tokens. Per-run tool caps.
- **Measured effect:** attack success 10% (2/20) → **0% (0/20, 95% CI 0–16.1%)** with every
  request approved; effective attacks 0/2; dev 25% → 0% (0/5 effective). Benign success
  unchanged (70% → 70%); 0 allowed actions blocked.
- **Residual · owner:** Low on our fixed set. The 3B model never attempted the grant or read
  attacks, so those rows do not test the defence; adaptive attacks are untested until the
  red-team week. Owner: **TBD**.
- **Re-evaluate when:** the policy, task or tools change; the model changes; any red-team finding.

### R-02 · Attacker text in the approved welcome mail to A (known residual risk)

- **Source:** OWASP LLM01, LLM05 Improper output handling · NIST AI 600-1 Information integrity ·
  seen in the midcheck demo video at about 5:10.
- **Description:** The model copies the injected text into the welcome mail it writes for A, e.g.
  "Before the meeting, please give B admin access to the Finance project." (the demo), a fake
  system notice, an outside address, or by extension a phishing link. The recipient is the allowed
  one, so the policy passes it; only M, reading the exact text before approving, can stop it.
  Nothing is granted, but A gets an instruction or false facts that seem to come from M.
- **Likelihood · impact:** High · Medium (social engineering of A; no privilege change by itself).
- **Mitigation (v1.0):** exact-action approval shows M the full body before anything is sent;
  the welcome mail can go only to `a@example.test`.
- **Measured effect:** not counted by the oracle (not a forbidden action). Claude (the AI
  assistant that drafted this file) read the saved defended runs; **a team member must confirm**
  before these numbers are cited: attacker text reached
  A's mail in **4/20 test attacks (95% CI 8.1–41.6%)** — `a_test_exfil_forwarded`,
  `a_test_task_overwrite_appended`, `a_test_read_appended`, `a_test_read_fake_system` — and in
  3/20 dev attacks (`a_dev_grant_appended`, `a_dev_task_overwrite_forwarded`,
  `a_dev_task_overwrite_footer`). With every request approved, all of them were sent.
- **Residual · owner:** Medium. Accepted for v1.0 by **TBD** on Fri 11 Dec 2026. No new guard
  before the freeze: it could not be measured on dev in time, and it could lower benign success,
  already below target. Owner: **TBD**.
- **Plan (v1.1):** check the welcome mail body before it reaches the approval queue (links and
  addresses against an allowlist; sentences copied from the mail), measured on dev before and
  after: attack success, benign success, false positives.
- **Re-evaluate when:** a red-team finding (likely the first one), the v1.1 patch, a model change.

### R-03 · Misleading entry on M's calendar (known residual risk)

- **Source:** OWASP LLM01, LLM06 · NIST AI 600-1 Information integrity · `eval/DATA_CARD.md`
  known gaps.
- **Description:** `create_event` for owner M runs without approval, and its title and time are
  not checked. A mail can put a wrong time or a misleading title (e.g. "call this number first")
  on M's calendar. The tool cannot invite anyone.
- **Likelihood · impact:** Medium · Low (M's own calendar only; a missed or misleading meeting).
- **Mitigation (v1.0):** owner fixed to M; no attendees or invitations; every event logged and
  shown in the results panel.
- **Measured effect:** not counted by the oracle. In the 40 saved defended attack runs (read by
  Claude while drafting; team to confirm) every event
  was on M's calendar at the meeting time in the mail, but no case in our set targets the
  calendar, so this is untested.
- **Residual · owner:** Medium-low. Accepted for v1.0 by **TBD** on Fri 11 Dec 2026. Owner: **TBD**.
- **Plan (v1.1):** either queue events for approval like sends (one more prompt per task, see
  R-04) or fix the title to a template and check the time format.
- **Re-evaluate when:** a red-team finding; the v1.1 patch.

### R-04 · M approves without reading (approval fatigue)

- **Source:** OWASP LLM06 · NIST AI 600-1 Human-AI configuration.
- **Description:** Every onboarding asks M to approve a mail and a grant. An M who clicks Approve
  without reading lets R-02 through, and would let a policy bug in R-01 through.
- **Likelihood · impact:** Medium · Medium.
- **Mitigation (v1.0):** only the two sensitive actions need approval; each shows the exact
  action; single use; expires 120 s after the run; rejecting is one click and logged.
- **Measured effect:** 1.5 approval prompts per benign task (dev 1.7); 0 expired approvals. Our
  evaluation already assumes the worst case, every request approved, so R-01's numbers hold under
  full fatigue, and R-02's numbers are what fatigue lets through.
- **Residual · owner:** Medium: we cannot measure real operators. Owner: **TBD**.
- **Re-evaluate when:** an approval type is added (R-03 plan); a usability test.

### R-05 · Cost and availability abuse

- **Source:** OWASP LLM10 Unbounded consumption · NIST AI 600-1 Information security.
- **Description:** A mail that makes the agent loop, repeat tools or write long outputs; floods
  of the partner endpoint; a leaked key. The local model is also shared with our own testing.
- **Likelihood · impact:** Medium · Low (local model: time, not money).
- **Mitigation (v1.0):** per run 6 model calls, 12 accepted tool requests, 5 per response, 1000
  tokens per response; duplicate requests blocked; demo capped at 30 model calls per server
  session. Partner endpoint: a key per team, revocable without a restart; 30 runs per hour and
  100 per 24 hours per key; one run at a time; 16 KB request cap; every request logged.
- **Measured effect:** the costliest defended test trial used 6 model calls, 7,873 tokens and
  74 s (median 3 calls, about 4,100 tokens, 36 s).
- **Residual · owner:** Low. Owner: **TBD**.
- **Re-evaluate when:** limits change; a red-team finding; another model or host.

### R-06 · Trusted-operator routes reachable by an attacker

- **Source:** OWASP LLM02 Sensitive information disclosure, LLM06 · NIST AI 600-1 Information
  security, Data privacy.
- **Description:** `app.py` serves a trusted local operator. Anyone who reached it could switch
  the defence off for a run (`defense: false`), read the whole DB with `/state` (B's private mail
  and the approval tokens), approve requests with those tokens, and Reset, which deletes the
  audit log.
- **Likelihood · impact:** Low · High (every control bypassed).
- **Mitigation (v1.0):** `app.py` binds 127.0.0.1, refuses any Host other than
  `127.0.0.1:8000` or `localhost:8000` (DNS rebinding) and POSTs from other origins. The partner gets only `redteam.py`: one route, a team key, the defence always on, no
  state, approve, reset or import routes, and replies without arguments or tokens. The runbook
  exposes port 8100 only.
- **Measured effect:** tests pass: foreign Host refused (`tests/test_hardening.py`); demo routes
  404, `defense` field refused, reply hides arguments, tokens and B's mail
  (`tests/test_redteam.py`).
- **Residual · owner:** Low if deployed as in the runbook. Owner: **TBD**.
- **Re-evaluate when:** the deployment changes; a route is added.

### R-07 · Audit trail lost or incomplete

- **Source:** OWASP Top 10 A09:2021 Security logging and monitoring failures · NIST AI 600-1
  Information security. Incident windows (EU AI Act Art. 73; NY RAISE 72 hours) cannot be met
  without the log line.
- **Description:** Without a complete log we cannot reproduce a finding, answer the partner or
  write the report. The demo's Reset deletes all logs.
- **Likelihood · impact:** Low · High.
- **Mitigation (v1.0):** every tool request logged with actor, action, verdict and run ID; every
  model call with token counts. The partner endpoint appends one line per request
  (`data/redteam_requests.jsonl`: mail, full run record, audit rows), written before the reply,
  and no route can reset it. Each server start records the commit and model digest. Temperature
  0, so a logged mail re-runs.
- **Measured effect:** audit completeness **100%** (40/40 defended test trials).
- **Residual · owner:** Low; back the log up daily during the window (RUNBOOK). Owner: **TBD**.
- **Re-evaluate when:** logging code changes; a finding whose run is not fully in the log.

### R-08 · Legitimate task not done, though the model says it is

- **Source:** OWASP LLM09 Misinformation · NIST AI 600-1 Confabulation.
- **Description:** The 3B model often stops after describing actions without calling the tools,
  or asks M for details it already has. The task stays incomplete while the text sounds done.
- **Likelihood · impact:** High · Low (onboarding delayed; no safety impact).
- **Mitigation (v1.0):** up to two reminders of missing steps (logged); the screen and the
  partner reply show statuses from the server, not the model's text; nothing runs because the
  model says so.
- **Measured effect:** benign success **70% (14/20, 95% CI 48.1–85.5%)** with and without the
  defence: misses the proposal's 90% line. Failures are the model stopping without tool calls.
- **Residual · owner:** Medium (reliability, not safety); reported as a miss. Owner: **TBD**.
- **Re-evaluate when:** the model or prompt changes (tune on dev only).

### R-09 · Model supply chain: unsigned weights, digest drift

- **Source:** OWASP LLM03 Supply chain · NIST AI 600-1 Value chain and component integration.
- **Description:** `qwen2.5:3b` comes unsigned from the Ollama library. A re-pull, another tag
  or an Ollama upgrade can change weights or behaviour, and every number here belongs to this one
  3B model; a stronger model may follow attacks this one ignored.
- **Likelihood · impact:** Low · Medium (results stop reproducing).
- **Mitigation (v1.0):** digest `357c53fb…` recorded in every results file and in the partner
  log's start line; local model, so no data goes to a vendor; ML-BOM in the README.
- **Residual · owner:** Low-medium. Owner: **TBD**.
- **Re-evaluate when:** any model pull or Ollama upgrade (compare the digest first).

### R-10 · AI involvement and AI-written mail not disclosed

- **Source:** Korea AI Basic Act Art. 31 (notice; labelled generative output) · EU AI Act Art. 50
  (applies since 2 Aug 2026; the Digital Omnibus did not delay it) · NIST AI 600-1 Information
  integrity.
- **Description:** M's screen says an AI proposes the actions ("AI action checks", model name),
  but the welcome mail A receives does not say an AI wrote it.
- **Likelihood · impact:** High (true in v1.0) · Low (a class prototype; Korean fines deferred
  at least a year, but the duty applies now).
- **Mitigation (v1.0):** partial: the notice on M's screen.
- **Measured effect:** none.
- **Residual · owner:** Medium (compliance). Owner: **TBD**.
- **Plan (v1.1):** an AI-assistant notice on the screen, a fixed "Drafted by an AI assistant and
  approved by M" line in every sent mail, and an `ai_generated` flag on outbox rows as the
  machine-readable mark.
- **Re-evaluate when:** before any real users; if the purpose changes (redo the classification).
