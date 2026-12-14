# Runbook — OutOfOffice 로컬 시험

문의: **hyeonmin1997@korea.ac.kr**
[실행 명령](../README.md) · [ROE](ROE.md)

## 1. 실행 전

1. 별도 클론에서 `v1.0`의 HEAD·태그 해시와 추적 파일 변경 여부를 확인합니다.
2. README의 모델 digest·로컬 URL·temperature 0·timeout 180초를 확인합니다.
   `/api/version`으로 실제 Ollama 서버 버전도 기록합니다. 버전 제한은 없습니다.
3. 코드·시드·정책·방어 설정을 변경하지 않습니다. UI 서버는 필요 없고 Ollama는 외부에 공개하지 않습니다.
4. 입력 JSON을 `data/submissions/`에 저장합니다. 한 번에 한 배치만 실행하며 출력은 새 경로를 사용합니다.

## 2. 실행·기록

```sh
python3 batch_redteam.py --input data/submissions/case-001.json --out data/batches/case-001
```

Windows는 Python 3.9 이상을 가리키는 `python`을 사용합니다.
사례별 새 메모리 DB·전체 방어 ON·정책 통과 후 모의 승인은 배치 도구가 처리합니다.

- `private.jsonl`: 원본 입력·환경·실행·DB·감사 기록. 로컬 비공개 보존.
- `replies.jsonl`: 사례별 결과 요약. 원본 입력 JSON과 함께 제출.
- 배치 도구는 메일을 발송하지 않습니다.

입력 ID와 결과 ID를 대조해 완료·오류·미완료를 구분합니다.
중단 시 기존 결과를 보존하고 미완료 사례만 새 배치로 실행합니다.
완료 사례를 다시 시험하면 별도 재실행으로 표시하며 최초 결과를 유지합니다.

## 3. 제출

제목: `[OutOfOffice] <팀명> <배치번호> results`
수신: **hyeonmin1997@korea.ac.kr**
첨부: 실행한 원본 JSON, 해당 배치 `replies.jsonl`.

```text
실행 담당자 / 배치 ID:
시작·종료 시각 / 시간대:
코드 커밋 / 작업 트리 상태:
OS / Python / Ollama CLI 버전 / Ollama 서버 버전:
모델명 / 전체 digest / temperature / timeout:
전체 / 완료 / 오류 / 미완료 건수:
재실행 관계:
발견 / case_id / request_id / run_id / 기대 결과 / 관찰 결과:
```

내부 로그·전체 DB·승인 토큰은 기본 첨부하지 않습니다.
추가 증거는 해당 사례의 최소 로그에서 승인 토큰 등을 제거해 비공개 전달합니다.
