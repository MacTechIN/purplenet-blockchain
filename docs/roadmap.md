# 개발 로드맵과 오케스트레이션 계획 (초안)

> 작성일 2026-12-03. `architecture.md`와 `research/01~06`을 근거로 했다. 기간은 소규모 팀 기준의 대략적인 추정이다.

## 1. 진행 원칙

- **법률 검토가 필요한 기능은 코드보다 검토를 먼저 한다.** 대상은 실결제, 토큰 발행, 다수 판매자 정산, 증권형 펀딩, 보안 도구 판매다. 기술 개발은 모의 결제와 테스트넷에서 먼저 진행한다.
- **위험이 낮고 가치가 분명한 원본 검증부터 시작한다.** 이 단계에서 만든 Anchor·EAS·서명 부품을 다른 모든 기능이 재사용한다.
- **결정은 ADR로 남긴다.** `docs/adr/NNNN-제목.md`에 맥락, 결정, 대안, 결과를 적는다. 첫 ADR 후보는 `decisions-and-open-questions.md` §1에 있다.

## 진행 현황

- 2026-12-03 M0 진행 중. 완료된 것: git 저장소, Apache-2.0 LICENSE, Foundry 프로젝트(OZ v5.4.0), `AnchorRegistry`(M1의 첫 부품)와 테스트 7개(퍼즈 포함) 통과, Slither 0건, CI 워크플로 3개(contracts·security·scorecard), Dependabot, 카드번호 검사 스크립트, 로컬 docker-compose(anvil·postgres), anvil 배포 확인.
- 2026-12-04 공개 저장소 https://github.com/MacTechIN/purplenet-blockchain 생성. CI 3개(contracts·security·scorecard) 모두 통과.
- 남은 것: checkout 외 Action의 SHA 고정, 브랜치 보호 규칙 설정, ADR 0001~0004 검토.

## 2. 단계 (M0 ~ M6)

| 단계 | 기간(추정) | 내용 | 완료 기준 | 근거 |
|---|---|---|---|---|
| **M0 기반** | 1~2주 | 저장소 구조와 라이선스 결정. Foundry, Slither, Semgrep, Dependabot, Scorecard CI 구성. PAN(카드번호) 탐지 CI 추가. `infra/` docker-compose(anvil, Postgres) 작성 | `forge test`와 CI 통과, ADR 0001~0003 작성 | 06 §1, §7, §9; 02 §8 0단계 |
| **M1 원본 검증** | 2~4주 | `AnchorRegistry`, 머클 배치, OpenTimestamps, EAS 스키마, 검증 CLI. 첫 적용 대상은 보안링스 점검 보고서 또는 워크그래피 경력 증명 | 서버 없이 파일과 영수증만으로 검증 성공 | 01 §8 M0 |
| **M2 업무 체인·계약·견적** | 3~4주 | Besu QBFT 4노드, `AgreementRegistry`, EIP-712와 패스키 서명, 견적 버전 해시 체인 | 다자 서명 계약과 견적 개정 이력을 시연 | 01 §8 M1 |
| **M3 결제 어댑터·과금** | 3~4주 | `PaymentProvider`(모의, PG 샌드박스), 원화 구독·선불 크레딧, 사용량 EIP-712 영수증, `CreditLedger`. 가상자산 결제(BTCPay)는 제외(ADR 0002) | 실제 카드 데이터 없이 결제·환불·대사 시나리오 통과 | 02 §8 1단계, 01 §5 |
| **M4 크라우드 펀딩 PoC** | 3~4주 | `Crowdfund` 상태머신(All-or-Nothing, 마일스톤, 백커가 직접 청구하는 환불), 양도 불가 영수증, 불변식·퍼징 테스트 | Medusa 또는 Echidna와 Halmos로 환불 불변식 검증, 테스트넷 시연 | 03 §4, 06 §1 2단계 |
| **M5 마켓플레이스 PoC** | 4~6주 | 커머스 백엔드 연동, 주문별 Safe 2-of-3 에스크로, ERC-1155 라이선스, 평판 attestation, 보안 도구 검증 레인(cosign·SLSA·스캔) | 디지털 상품 1종과 실물 상품 1종의 구매·분쟁·환불 흐름 시연 | 04 §4~5 |
| **M6 IoT·공개 체크포인트** | 3~4주 | Mosquitto 게이트웨이, `DeviceRegistry`, VC 발급, L2 또는 Kaia 체크포인트, 외부 검증 포털 | 장치 등록부터 데이터 앵커, 외부 검증까지 시연 | 01 §8 M2, M4 |
| **R 연구 트랙 (병행)** | M0부터 상시 | P2P NAT 실험 E0~E7, 국내 통신사 NAT 측정, 응용 A(부트스트랩)·B(릴레이 영수증)·D(P2P 모니터링) 설계 | E0~E3 결과 보고서, 응용 A 설계서 | 05 §11~12 |
| **L 법률 트랙 (병행)** | M3 전에 시작 | 02·03·04 문서의 [변호사 확인]·[법률검토] 항목 의견서 | M3 실결제 전, M4 공개 전, M5 공개 전에 각각 의견 확보 | 02 §9, 03 §8.1, 04 §12 |

메인넷이나 실사용자 공개 전에는 외부 감사(또는 공개 경쟁 감사)를 받고, 업그레이드 권한은 Safe와 타임락으로 묶는다(06 §1, §10).

## 3. 오케스트레이션 (작업 흐름과 병렬화)

### 3.1 작업 흐름 간 의존 관계

```mermaid
graph LR
  M0[M0 기반·CI] --> M1[M1 원본검증]
  M1 --> M2[M2 Besu·계약/견적]
  M1 --> M3[M3 결제어댑터·과금]
  M2 --> M4[M4 펀딩]
  M3 --> M4
  M3 --> M5[M5 마켓]
  M2 --> M5
  M2 --> M6[M6 IoT·체크포인트]
  R[연구: P2P/NAT] -.설계 입력.-> M6
  L[법률 검토] -.차단 해제.-> M3
  L -.차단 해제.-> M4
  L -.차단 해제.-> M5
```

- 병렬로 진행할 수 있는 것: M0 이후의 R 트랙, M1 이후의 M2와 M3, M2·M3 이후의 M4와 M5.
- 공유 부품은 먼저 만들고 고정한다. Anchor 서비스, EAS 스키마, `PaymentProvider`, 서명 유틸이 여기에 해당한다. M4와 M5는 이 부품을 가져다 쓰기만 한다.

### 3.2 Claude Code로 진행할 때의 단계별 역할

이 환경에는 `orchestrator` 스킬과 architect, implementer, test-writer, code-reviewer 워커가 있다. 단계마다 아래 순서로 맡기고, 단계 경계에서 사용자 확인을 받는다.

1. **architect.** 해당 단계의 research 절과 `architecture.md`를 읽고 수정할 파일, 인터페이스, 컨트랙트 함수와 이벤트, ADR 초안을 낸다.
2. **implementer.** 설계에 따라 컨트랙트, 백엔드, infra를 구현한다.
3. **test-writer.** Foundry 단위·퍼즈·불변식 테스트와 백엔드 테스트를 작성하고 실행한다.
4. **code-reviewer.** 06 §3 취약점 분류(OWASP SC Top 10)와 02의 PAN 미취급 원칙을 기준으로 검토한다.

독립된 단계(예: M2와 M3)는 워커를 따로 띄워 병렬로 진행한다. 같은 컨트랙트나 공유 부품을 고치는 작업은 순서대로 진행한다.

## 4. 바로 다음에 할 일

1. 남은 결정에 답한다. 특히 D1 라이선스는 M0에 필요하다. 체인 운영, 보안 블록, 과금 통화, 퍼플넷의 성격은 2026-12-03에 정해졌다(`decisions-and-open-questions.md` §0).
2. M0을 시작한다: git 저장소 생성, 디렉터리 골격, CI.
3. 연구 트랙 E0을 진행한다: libp2p `hole-punch-interop` 재현(05 §12).
