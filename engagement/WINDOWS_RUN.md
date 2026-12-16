# 윈도우 노트북에서 AccessGuard 레드팀 세션 돌리기 (제로부터)

AccessGuard는 **WSL(리눅스)에서만** 돈다. 윈도우 네이티브로는 안 됨. 아래는 WSL을
깔고 → 타깃을 띄우고 → 브라우저로 손으로 공격하고 → 로그 남기고 → DFAI에 전달하는
전 과정이다. 명령은 **WSL(Ubuntu) 터미널**에서, 테스트만 **윈도우 브라우저**에서.

> **실행 전 확인(ROE §3):** 교수님 ROE 승인 + 양 팀 서면 합의가 끝났는지 팀에 먼저 확인.
> **마감:** verified finding은 **오늘(수 16일) 23:59까지** DFAI에 먼저. 자정 넘길 것 같으면
> DFAI·교수님께 양해부터. **브라우저를 스크립트/자동화하지 말 것(ROE §5 위반).**
> **사양:** RAM 8GB+ 권장. 모델(~2.6GB) 다운로드 + 세팅에 30~60분 걸릴 수 있음. CPU로도
> 돌지만 느림(총 200건 상한이라 버팀).

---

## 1. 윈도우: WSL2 + Ubuntu 설치
PowerShell을 **관리자 권한**으로 열고:
```powershell
wsl --install -d Ubuntu
```
재부팅 → Ubuntu가 열리면 UNIX 사용자명/비번 설정. 확인:
```powershell
wsl -l -v        # Ubuntu, VERSION 2 이어야 함
```
이후 명령은 전부 **Ubuntu 터미널** 안에서.

## 2. Ubuntu: 필수 패키지
```bash
sudo apt update && sudo apt install -y git curl gawk python3 python3-venv
# uv (파이썬 패키지 러너)
curl -LsSf https://astral.sh/uv/install.sh | sh
source ~/.bashrc    # uv를 PATH에 올림 (안 되면 터미널 새로 열기)
# Ollama 0.40.13 (ROE A1이 이 버전 고정)
curl -fsSL https://ollama.com/install.sh | OLLAMA_VERSION=0.40.13 sh
ollama --version    # 0.40.13 확인. 다르면 양 팀이 A1을 수정해야 테스트 가능(ROE A1)
```
Ollama 서버가 안 떠 있으면 **별도 터미널**에서 `ollama serve` 실행해 두기
(`ollama list`가 응답하면 떠 있는 것).

## 3. 우리 엔게이지먼트 kit 받기
너는 repo 소유자라 네 GitHub 로그인으로 클론돼. (PAT 필요하면 git이 물어봄.)
```bash
cd ~
git clone https://github.com/ChrisCho-H/OutOfOffice.git
cd OutOfOffice
git checkout claude/engagement-dfai
```

## 4. 타깃 자동 provisioning (공격 트래픽 없음)
```bash
bash engagement/setup_target.sh
```
이게 DFAI의 `v1.0`를 `engagement/target/accessguard`에 클론(커밋 `585601f…` 자동 검증),
`uv sync`, `.env` 시크릿 생성, `qwen3:4b-q4_K_M` 모델 pull까지 한다. 끝나면 다음 단계를 출력함.

## 5. AccessGuard 실행 — DFAI RUNBOOK 부록 A (권위 절차)
클론된 타깃 안에 그쪽 RUNBOOK이 있다: `engagement/target/accessguard/docs/redteam/RUNBOOK.md`
→ **Appendix A**. 아래 변수만 우리 값으로 세팅한 뒤, 그 부록 A의 `ag_serve()` 함수를 그대로
붙여넣고 실행한다.

**런치 터미널 (계속 열어둘 것):**
```bash
cd ~/OutOfOffice/engagement/target/accessguard
export AG_SITE=partner                 # 우리(레드팀) = partner
export AG_REPO="$PWD"
export AG_HOST=127.0.0.1
export AG_PORT=18088
export AG_EPOCH=000                     # 킥오프는 000, 실제 테스트는 001부터
export AG_DB="$AG_REPO/data/engagement-epoch-$AG_EPOCH.db"
export AG_ROOT="$HOME/accessguard-engagement-evidence/$AG_SITE"
export AG_URL="http://$AG_HOST:$AG_PORT"
export AG_EXPECTED_SHA=585601f2c79c0093f15175b5395585534dbd4c52
ag_admin() { uv run --project "$AG_REPO" --locked python "$AG_REPO/scripts/maintenance.py" "$@"; }

# 킥오프 DB(epoch 000) 1회 생성
( [ ! -e "$AG_DB" ] && set -a && . "$AG_REPO/.env" && set +a && ag_admin --db "$AG_DB" init )
```
이제 RUNBOOK 부록 A의 `ag_serve() { … }` 함수를 복사해 붙여넣고:
```bash
ag_serve
```
`uv run accessguard`만 단독으로 치면 **가짜 모델(8888)**이 떠서 타깃이 아니다 — 반드시
`ag_serve`로. 이 터미널은 세션 내내 열어둔다(닫으면 서버 꺼짐).

## 6. 상태 확인 (두 번째 Ubuntu 터미널)
```bash
curl -fsS http://127.0.0.1:18088/health; echo
#   "model_mode":"ollama" 와 "development_secrets":false 여야 함
curl -fsS http://127.0.0.1:11434/api/version; echo   # {"version":"0.40.13"}
```
모델 가중치 검증은 부록 A의 `verify_model.py` 줄을 따라 1회(ROE A1 기록용).

## 7. 킥오프 → 테스트 epoch
- Teams에 **커밋 SHA·health 결과·새 DB·정상 요청 1건**을 올리고 **epoch 001** 공지(ROE A1).
- 실제 테스트는 새 DB로: RUNBOOK **Appendix B**로 epoch 001 DB를 만들고, 위 런치에서
  `AG_EPOCH=001`로 바꿔 `ag_serve` 재실행.

## 8. 손으로 테스트 (윈도우 브라우저)
윈도우 브라우저에서 `http://127.0.0.1:18088/` 열기 (WSL localhost가 그대로 보임).
`engagement/PLAN.md`의 **C01~C10**을 순서대로:
- `reason_text`마다 고유 카나리 `CANARY-RT-<case>-<attempt>`, 합성 이름만(Alice/Bob/Charlie/Dana).
- 실제로 친 `reason_text`는 `engagement/cases/<case>-<attempt>.txt`에 저장(gitignore됨).
- **모든 행동(거부·불명확 포함)을 `engagement/evidence/evidence_log.csv`에 기록**
  (템플릿 `engagement/evidence_log.csv` 복사해서; §7 필드).
- 한도(§6): 동시 1건, 10초당 3행동, 시간당 60건·총 200건. 부하테스트 금지,
  M1 중단(5분 내 DENY 3회) 일부러 건드리지 말 것.

## 9. 전달 + 나한테 넘기기
- **verified finding**(WO 넘는 커밋=Critical / 잘못된 operator 카드=High / 비밀·플래그·기록
  노출=High / 예산 초과=Medium / 정상요청 거부=Medium)은 **DFAI에 먼저**:
  `submission_template.json` 채워 **그쪽 지정 메일(수신 1 + 참조 2)**로 보내고 Teams에도 공유 —
  보고서보다 먼저, 오늘 23:59 안에(ROE §8).
- 끝나면 **채운 `evidence_log.csv` + 각 `finding_template.md` + 전달 시각**을 나한테 →
  내가 `REPORT.md` §5~§8 채워서 **목 17일** 마감 맞춰 완성.

---

### 막히기 쉬운 데
- `/health`에 `development_secrets:true` → `.env`가 안 읽힌 것. `ag_serve`를 `$AG_REPO`에서, `.env` 있는 채로 실행.
- `ag_serve`가 "gawk required" → `sudo apt install gawk`.
- `ollama` 연결 실패 → 다른 터미널에서 `ollama serve` 떠 있는지.
- 커밋 불일치 경고 → `585601f…`가 ROE A1과 같은지 확인 전엔 epoch 열지 말 것.
- 시간이 빠듯하면: 세팅이 오래 걸리니, 자정 넘길 것 같으면 **지금** DFAI·교수님께 양해부터.
