# 06. 스마트 컨트랙트 보안 공학 · AI 자료 · 오픈소스 저장소 운영

- 작성일: 2026-12-03
- 범위: `docs/intro.md`의 1~4번(원본 검증·계약·결제·크라우드펀딩·마켓플레이스)을 블록체인 위에 올릴 때 공통으로 필요한 보안 도구, 취약점 지식, AI 모델·데이터셋, 키 관리, 오라클, 저장소 운영 방식.
- 확인 방법: 웹 검색, GitHub API(`gh api repos/...`, 2026-12-03 조회), Hugging Face Hub API(`/api/datasets`, `/api/models`, 2026-12-03 조회). 표의 "활동"은 GitHub `pushed_at` 기준 마지막 푸시 날짜다.
- 표기 규칙: 직접 확인하지 못한 항목은 "(미확인)"으로 적었다. 링크는 조사 중 실제로 본 것만 넣었다.

---

## 1. 요약: 추천 도구 세트

처음부터 갖출 최소 세트와, 컨트랙트가 돈을 다루기 시작할 때 더할 세트로 나눈다.

**1단계 (저장소 생성 직후)**
- 개발·테스트: **Foundry** (`forge test`, fuzz, invariant). Apache-2.0, 매우 활발.
- 표준 라이브러리: **OpenZeppelin Contracts** (MIT). 접근 제어, ERC-20/721/1155, 서명 검증(EIP-712), ReentrancyGuard 등을 직접 짜지 않는다.
- 정적 분석: **Slither** (CI에서 `crytic/slither-action`) + 보조로 **Semgrep 규칙**(Decurity).
- 저장소 보안: Dependabot 또는 Renovate, **OpenSSF Scorecard Action**, 브랜치 보호, 서명된 릴리스(Sigstore).
- 체크리스트: **OWASP Smart Contract Top 10**, **OWASP SCSVS/SCSTG**, Solidity 공식 "Security Considerations", Solcurity.

**2단계 (결제·펀딩·에스크로 컨트랙트가 생길 때)**
- 상태 기반 퍼징: **Medusa**(Trail of Bits의 현재 주력) 또는 **Echidna**.
- 기호 실행/정형 검증: **Halmos**(Foundry 테스트를 그대로 명세로 사용), 핵심 불변식은 **Certora Prover**(2025-02 오픈소스화, GPL-3.0).
- 자금 보관: **Safe** 멀티시그로 관리자 권한·트레저리 보관, 업그레이드 권한은 타임락 뒤에 둔다.
- AI 보조: LLM 감사 도구는 "추가 신호"로만 쓰고 판정은 사람과 위 도구가 한다(GPTScan·iAudit 논문 모두 오탐과 원인 설명 정확도 한계를 보고함).

**쓰지 않거나 주의할 것**
- **Aderyn**: 2026년 GitHub 저장소가 archived 상태이며 설명에 "Retired and no longer maintained"라고 적혀 있다.
- **ZenGo-X/multi-party-ecdsa**: README에 "no longer maintained", 보안 업데이트 없음 명시. GG18/GG20 취약점 보고(Fireblocks)에서도 영향 목록에 포함.
- **slsa-framework/slsa-github-generator**: 2026-12-03 조회 시 archived=true. 새로 도입한다면 GitHub의 `actions/attest-build-provenance`를 먼저 검토.
- **SWC Registry**: 2020년 이후 사실상 갱신 중단. 분류 참고용으로만 쓰고, 최신 분류는 OWASP SCWE/EthTrust를 본다.

---

## 2. 정적 분석 · 퍼징 · 정형 검증 도구

| 이름 | 링크 | 라이선스 | 활동 (마지막 푸시 / ★) | 용도 |
|---|---|---|---|---|
| Foundry (forge/cast/anvil) | https://github.com/foundry-rs/foundry | Apache-2.0 | 2026-12-03 / 10.8k | 빌드·단위테스트·fuzz·invariant 테스트, 로컬 노드 |
| foundry-toolchain (GitHub Action) | https://github.com/foundry-rs/foundry-toolchain | Apache-2.0 | 2026-11-23 | CI에 Foundry 설치. 문서: https://getfoundry.sh/config/continuous-integration |
| Foundry invariant 문서 | https://getfoundry.sh/forge/invariant-testing | - | - | `[invariant]` runs/depth/fail_on_revert 설정 |
| Slither | https://github.com/crytic/slither | AGPL-3.0 | 2026-11-18 / 6.4k | Solidity 정적 분석, 탐지기 다수, CI용 |
| slither-action | https://github.com/crytic/slither-action | AGPL-3.0 | 2026-01-16 | GitHub Actions에서 Slither 실행, SARIF 업로드 |
| Echidna | https://github.com/crytic/echidna | AGPL-3.0 | 2026-12-03 / 3.2k | 속성 기반 퍼저(Haskell) |
| Medusa | https://github.com/crytic/medusa | AGPL-3.0 | 2026-12-02 / 0.5k | go-ethereum 기반 병렬 퍼저. 2025-02 v1 발표, ToB는 이후 Medusa에 집중한다고 밝힘 (https://blog.trailofbits.com/2025/02/14/unleashing-medusa-fast-and-scalable-smart-contract-fuzzing/) |
| Mythril | https://github.com/ConsenSysDiligence/mythril | MIT | 2026-04-27 / 4.3k | EVM 바이트코드 기호 실행. 상용 MythX는 종료(2차 자료), 개발 속도 느림 |
| Halmos | https://github.com/a16z/halmos | AGPL-3.0 | 2025-08-06 / 1.0k | Foundry 테스트를 명세로 쓰는 기호 테스트. PyPI 0.3.3(2025-07). 마지막 푸시가 2025-08로 활동 둔화 주의 |
| Certora Prover | https://github.com/Certora/CertoraProver | GPL-3.0 | 2026-11-30 / 0.3k | CVL 명세 기반 정형 검증. 2025-02 오픈소스화 (https://certora.com/blog/certora-goes-open-source) |
| Aderyn | https://github.com/Cyfrin/aderyn | GPL-3.0 | archived | Rust 기반 정적 분석기. **은퇴, 유지보수 없음** |
| Semgrep 스마트컨트랙트 규칙 | https://github.com/Decurity/semgrep-smart-contracts | NOASSERTION (README 확인 필요) | 2025-06-02 / 0.7k | 실제 DeFi 사고 기반 Semgrep 규칙. Semgrep의 Solidity 지원은 실험 단계 |
| OpenZeppelin Contracts | https://github.com/OpenZeppelin/openzeppelin-contracts | MIT | 2026-12-02 / 27k | 검증된 표준 구현. 업그레이드형: https://github.com/OpenZeppelin/openzeppelin-contracts-upgradeable |
| building-secure-contracts | https://github.com/crytic/building-secure-contracts | AGPL-3.0 | 2026-10-22 | Trail of Bits 보안 가이드·도구 사용법 모음 |
| DeFiHackLabs | https://github.com/SunWeb3Sec/DeFiHackLabs | Apache-2.0 | 2026-12-03 / 6.9k | 실제 DeFi 해킹 사건을 Foundry PoC로 재현. 학습·회귀 테스트 자료 |

참고:
- AGPL 도구(Slither, Echidna, Medusa, Halmos)는 **개발·CI에서 실행만** 하면 우리 코드의 라이선스에 영향을 주지 않는다. 도구 코드를 우리 배포물에 섞거나 수정본을 네트워크 서비스로 제공할 때만 AGPL 의무가 생긴다. (법률 자문 아님. 마켓플레이스에 "보안 도구"로 재배포할 때는 별도 검토 필요.)
- Foundry CI에서 invariant 테스트가 간헐 실패한다는 이슈가 있었다: https://github.com/foundry-rs/foundry/issues/11369 (해결 여부 미확인). CI에서는 시드 고정과 `FOUNDRY_PROFILE=ci`를 권장.

---

## 3. 취약점 분류와 참고 자료

### 3.1 기준 문서

| 자료 | 링크 | 상태 |
|---|---|---|
| OWASP Smart Contract Top 10 | https://owasp.org/www-project-smart-contract-top-10/ | 공식 페이지에는 2025 목록 게시. 2026판 발표 보도(2026-02)가 있으나 공식 페이지에서 2026 목록은 확인 못 함 (미확인) |
| OWASP SCS (SCSVS·SCSTG·SCWE·체크리스트 통합 저장소) | https://github.com/OWASP/owasp-scs , 체크리스트 https://scs.owasp.org/checklists/ | CC-BY-SA-4.0, 2026-08 푸시 |
| SCSVS 원판(securing) | https://securing.github.io/SCSVS | OWASP 이관 전 버전. 포크 다수이므로 OWASP 쪽을 기준으로 |
| SWC Registry | https://github.com/SmartContractSecurity/SWC-registry | README에 "2020년 이후 의미 있는 갱신 없음, 신규 항목 없음" |
| EthTrust Security Levels | https://w3c-cg.github.io/EthTrust/ethtrust-spec.html | SWC 내용을 흡수. EEA가 v3(2025) 이후 유지 중단, 2026-04 W3C EthTrust Community Group 신설 (https://www.w3.org/groups/cg/ethtrust/) |
| Solidity 공식 Security Considerations | https://docs.soliditylang.org/en/latest/security-considerations.html | 재진입, CEI 패턴, tx.origin 금지, 컴파일러 알려진 버그 목록 |
| ethereum.org 보안 페이지 | https://www.ethereum.org/en/developers/docs/security/ | 개요·도구 링크 |
| ToB 보안 가이드라인 (ethereum.org) | https://ethereum.org/content/developers/tutorials/smart-contract-security-guidelines/index.md | 0.8.x 최신 사용, 알려진 컴파일러 버그 확인 |
| ConsenSys Smart Contract Best Practices | https://github.com/Consensys/smart-contract-best-practices | 2025-03 마지막 푸시, 갱신 둔화 |
| Solcurity (감사 체크리스트) | https://github.com/transmissions11/solcurity | 2023-07 마지막 푸시. 위협 모델 → 가치 이동 경로 → 줄 단위 검토 순서 |
| Cyfrin audit-checklist | https://github.com/Cyfrin/audit-checklist | 2025-05 마지막 푸시 |
| Solidity DevSecOps Standard | https://github.com/libevm/Solidity-DevSecOps-Standard | Solcurity에서 파생 (활동 미확인) |

### 3.2 OWASP Smart Contract Top 10 (2025, 공식 페이지 기준)

| ID | 항목 | 우리 프로젝트에서 해당하는 곳 |
|---|---|---|
| SC01 | Access Control Vulnerabilities | 관리자 함수, 마켓 수수료 변경, 펀딩 자금 인출 권한 |
| SC02 | Price Oracle Manipulation | 마켓 가격·환율·IoT 계측값을 온체인에서 쓸 때 |
| SC03 | Logic Errors | 견적·계약 상태 전이, 펀딩 목표 미달 시 환불 |
| SC04 | Lack of Input Validation | 견적 금액, 수량, 주소 0 검사 |
| SC05 | Reentrancy Attacks | 에스크로 정산, 환불, NFT 콜백(ERC-721/1155 `onReceived`) |
| SC06 | Unchecked External Calls | 토큰 전송 반환값(SafeERC20 사용), 저수준 call |
| SC07 | Flash Loan Attacks | 거버넌스 투표·가격 계산을 한 블록 안 잔고로 할 때 |
| SC08 | Integer Overflow and Underflow | 0.8+는 기본 검사, `unchecked` 블록에서만 주의 |
| SC09 | Insecure Randomness | 추첨·경품. VRF 등 외부 난수 필요 |
| SC10 | Denial of Service | 무제한 루프, 환불 목록 일괄 처리 → pull 방식으로 |

### 3.3 주요 익스플로잇 분류별 참고

- **재진입**: Solidity 공식 문서의 CEI 패턴 절, OpenZeppelin `ReentrancyGuard`. 사례 PoC는 DeFiHackLabs.
- **오라클 조작**: OWASP SC02. 단일 DEX 현물가를 쓰지 말고 TWAP·복수 소스·편차 상한을 둔다. 오라클 절(8장) 참고.
- **접근 제어**: OWASP SC01, OpenZeppelin `AccessControl`/`Ownable2Step`, Safe 멀티시그 + 타임락.
- **서명 재사용(replay)**: EIP-712 도메인에 chainId·컨트랙트 주소 포함, nonce·만료 시각 강제. ERC-4337 맥락의 재사용 벡터(validateUserOp, paymaster 서명, ERC-1271)는 Cantina 글 https://cantina.xyz/blog/erc-4337-security-bundlers-paymasters-signatures 와 Alchemy의 UserOperation packing 취약점 글 https://www.alchemy.com/blog/erc-4337-useroperation-packing-vulnerability 참고.
- **계정 추상화 실수 모음**: Trail of Bits "Six mistakes in ERC-4337 smart accounts" (2026-03) https://blog.trailofbits.com/2026/03/11/six-mistakes-in-erc-4337-smart-accounts/
- **Paymaster 위험**: https://osec.io/blog/paymasters-evm

---

## 4. Hugging Face 모델 · 데이터셋

모든 ID는 2026-12-03 Hugging Face API로 존재와 메타데이터를 확인했다. "라이선스"는 Hub 태그 값이다. 태그가 없으면 "표기 없음"이며, 사용 전 카드 본문을 다시 확인해야 한다. 다운로드 수는 조회 시점 값.

### 4.1 데이터셋: 취약점 탐지·감사

| ID | 내용 | 규모 | 라이선스 |
|---|---|---|---|
| `mwritescode/slither-audited-smart-contracts` | 검증된 Solidity 컨트랙트 + 주소·바이트코드·Slither 결과 라벨, 다중 라벨 분류 subset 포함. 2022-07 이후 갱신 없음 | 100K~1M | MIT |
| `ASSERT-KTH/DISL` | 메인넷 배포 Solidity 파일 514,506개(중복 제거), raw 3.29M. 2024-01 컷오프. 논문 arXiv 2403.16861 | 1M~10M | MIT |
| `andstor/smart_contracts` | Etherscan 검증 Solidity/Vyper 코드 말뭉치(취약점 라벨 아님) | 100K~1M | 표기 없음 |
| `msc-smart-contract-auditing/vulnerable-functions-base` | 감사사 5곳(Codehawks, ConsenSys, Cyfrin, Sherlock, Trust Security) 보고서의 취약 함수 + 심각도·설명·권고, 비취약 함수 세트 별도 | 1K~10K | MIT |
| `msc-smart-contract-auditing/vulnerability-severity-classification` | 같은 계열, 심각도 분류용 (카드 미열람) | 미확인 | MIT |
| `pranay5255/smart-contract-vulnerability-benchmarks` | smartbugs-wild 컨트랙트 47,398개 변환본 + 기타 벤치마크 원본 파일 | - | 표기 없음 |
| `Arshit1616/vultrix-smartbugs-processed` | SmartBugs 가공본 (카드 미열람) | 미확인 | Apache-2.0 |
| `GitmateAI/solidity_vulnerability_audit_dataset` | 유명 취약 컨트랙트(Parity Wallet, Rubixi 등) 대상 지시문 튜닝용 감사 Q&A | <1K | Apache-2.0 |
| `seyyedaliayati/solidity-defi-vulnerabilities` | DeFiHackLabs·DeFiVulnLabs 기반 Foundry 공격 테스트 270건 | <1K | 태그 `cc` (검색 요약상 CC BY-NC 4.0, 비상업) |
| `akshaynexus/DeFiHackLabs-Dataset` | DeFiHackLabs PoC를 사건 단위로 정리 + AI 생성 분석 필드 | <1K | MIT |
| `darkknight25/Smart_Contract_Vulnerability_Dataset` | SCV-1~2000, 15개 범주(재진입·접근제어·오라클 등) 코드·PoC·설명 JSONL. 생성 데이터로 보이며 품질 검증 필요 | 1K~10K | MIT |
| `xj210/solidity_errors_and_vulnerabilities` | RAG용 취약점 이름·범주·코드·설명·수정안. 카드에 Claude Sonnet 4로 생성 보조했다고 명시 | <1K | MIT |
| `aissacas/solidity-rekt-dataset` | 재진입 등 취약점 탐지 태그 (내용 미확인) | 10K~100K | Apache-2.0 |
| `Royal-lobster/Slither-Audited-Solidity-QA` | Slither 감사 데이터 기반 QA | 10K~100K | MIT |
| `braindao/Enhanced-Slither-Audited-Solidity-QA` | 위의 확장판 | 1K~10K | 표기 없음 |
| `AlfredPros/smart-contracts-instructions` | 지시문 → Solidity 코드 쌍 (slither-audited 데이터 코드 재사용) | 1K~10K | MIT |
| `nguyenminh871/multi_class_solidity_function_vulnerabilty`, `nguyenminh871/reentrancy_solidity_function` | 함수 단위 다중 분류/재진입 라벨 (카드 미열람) | 미확인 | 표기 없음 |

### 4.2 데이터셋: 사기·피싱 주소, 트랜잭션

| ID | 내용 | 규모 | 라이선스 |
|---|---|---|---|
| `fesevu/ethereum_fraud_dataset_by_activity` | BigQuery 메인넷 활동 기반 주소별 scam/non-scam 라벨(xblock.pro 등 공개 출처), GNN+LSTM 용도 | 1B~10B 행 | CC-BY-4.0 |
| `Nileshka/fusechain-data` | 위 데이터의 온체인 특징 + Reddit·Twitter 오프체인 신호 결합, train 28,217 / test 7,055 | 10K~100K | MIT |
| `hilbium/ethereum-transactions` | 2015-08~2026-10 메인넷 전체 트랜잭션 37.7억 행(입력 데이터 제외, 약 517GB). AWS Public Blockchain Data 사본. 이상 탐지 학습의 원천 데이터 | 1B~10B | MIT-0 (license:other) |
| `BlockDB/Raw-Transactions-Ethereum-And-EVM-Cryptocurrency-Data` | EVM 원시 트랜잭션 (카드 미열람) | 미확인 | CC-BY-NC-4.0 |
| `JoshikaV05/ethereum_fraud_detection`, `SyoN09/ethereum-fraud-dataset` | 소규모 사기 탐지 세트 (카드 미열람, 출처 불명확) | 미확인 | 표기 없음 |

전용 "트랜잭션 이상 탐지" 데이터셋은 Hub에서 공신력 있는 것을 찾지 못했다. 논문 BlockScan(arXiv 2410.04039)은 자체 데이터를 공개했다고 밝히나 Hub ID는 확인 못 했다 (미확인).

### 4.3 모델: Solidity 코드 LLM · 감사 보조

| ID | 내용 | 라이선스 (Hub 태그) |
|---|---|---|
| `Chain-GPT/Solidity-LLM` | Solidity 생성·분석용 미세조정, base는 `Salesforce/codegen-2B-multi`. 다운로드 1.1k | MIT |
| `AlfredPros/CodeLlama-7b-Instruct-Solidity` | CodeLlama-7B-Instruct를 지시문-Solidity 6,003쌍으로 QLoRA 튜닝 | llama2 |
| `andrijdavid/Solidity-Llama3-8b` | Llama 3 8B를 DISL로 추가 학습, 코드 완성·infilling | 표기 없음 |
| `braindao/iq-code-evmind-v2-llama3-code-8b-instruct` | Solidity 생성·Q&A | other |
| `EclipseNomad/Smart-Solidity-beta` | CodeLlama-7B-Instruct 기반, 접근 승인 필요(gated) | llama2 |
| `Offlin33er/qwen25-coder-7b-solidity-audit-v3-merged` | 이름상 Qwen2.5-Coder 7B 감사용 튜닝 (카드 미열람) | 미확인 |
| `coolstar1701/smartcontract-auditor-llama3.1-8b-merged` | 이름상 Llama 3.1 8B 감사용 (카드 미열람) | 미확인 |
| `AbijithwearsHUGGIES/codebert-smart-contract-vuln` | CodeBERT 기반 취약점 분류 (카드 미열람) | 미확인 |

평가: 커뮤니티 모델 대부분은 평가 지표가 부실하고 라이선스가 불분명하다. CodeBC 논문(arXiv 2504.21043)은 LLM이 생성한 컨트랙트 다수가 컴파일조차 안 된다고 지적한다. 실제 운영에서는 범용 코드 LLM + 정적 분석 결과를 함께 넣는 RAG/에이전트 방식(GPTScan·iAudit 계열)이 현실적이다.

### 4.4 모델: 피싱·이상 탐지

- Hub의 "phishing" 모델은 대부분 이메일/URL 분류다(예: `cybersectony/phishing-email-detection-distilbert_v2.4.1`, `CrabInHoney/urlbert-tiny-v4-phishing-classifier`). 마켓플레이스 메시지·링크 필터에는 쓸 수 있지만 온체인 주소 판별용은 아니다.
- 온체인 이상 탐지 모델은 `Shoriful025/blockchain_transaction_anomaly_detector` 하나가 검색되었으나 다운로드 6회 수준으로 검증되지 않았다 (미확인).
- 결론: 주소·트랜잭션 이상 탐지는 4.2의 데이터로 **직접 학습**(GNN, 그래디언트 부스팅)하는 쪽이 현실적.

---

## 5. 논문 목록

### 5.1 LLM 기반 스마트 컨트랙트 감사

| 논문 | 출처 | 요점 |
|---|---|---|
| GPTScan: Detecting Logic Vulnerabilities in Smart Contracts by Combining GPT with Program Analysis | arXiv 2308.03314, ICSE 2024. 코드 https://github.com/VPRLab/GPTScan (AGPL-3.0) | GPT로 시나리오 매칭 + 정적 확인. 토큰 컨트랙트 정밀도 90%+, Web3Bugs 57.14%, 재현율 70%+ |
| LLM4Vuln: A Unified Evaluation Framework for Decoupling and Enhancing LLMs' Vulnerability Reasoning | arXiv 2401.16185 (v4 2025-06) | LLM 자체 추론과 지식 검색·도구 사용 효과를 분리 평가. v4는 Solidity·Java·C/C++ 벤치마크 UniVul |
| Combining Fine-Tuning and LLM-based Agents for Intuitive Smart Contract Auditing with Justifications (iAudit) | arXiv 2403.16073, ICSE 2025 | Detector/Reasoner 미세조정 + Ranker/Critic 에이전트. F1 91.21%, 그러나 원인 설명 일치도 약 38% |
| PropertyGPT: LLM-driven Formal Verification of Smart Contracts through Retrieval-Augmented Property Generation | arXiv 2405.02580, NDSS 논문 페이지 https://www.ndss-symposium.org/ndss-paper/propertygpt-llm-driven-formal-verification-of-smart-contracts-through-retrieval-augmented-property-generation | Certora 속성 623개를 검색해 새 속성 생성 → 증명기로 검증. 37건 중 26 CVE/사고 탐지, 제로데이 12건 (NDSS 연도 미확인) |
| When ChatGPT Meets Smart Contract Vulnerability Detection: How Far Are We? | arXiv 2309.05520 | ChatGPT 단독 탐지의 한계 실증 (본문 미열람) |
| Large Language Model based Smart Contract Auditing with LLMBugScanner | arXiv 2512.02069 | 여러 코드 LLM LoRA 튜닝 앙상블, CVE 라벨 108개에서 top-5 60% |
| FTSmartAudit: A Knowledge Distillation-Enhanced Framework for Automated Smart Contract Auditing Using Fine-Tuned LLMs | arXiv 2410.13918 | 지식 증류 기반 소형 모델 감사 (본문 미열람) |
| SmartLLM: Smart Contract Auditing using Custom Generative AI | arXiv 2502.13167 | (본문 미열람) |
| Detection Made Easy: Potentials of Large Language Models for Solidity Vulnerabilities | arXiv 2409.10574 | CodeLlama 튜닝(SmartVD), 균형 데이터셋 VulSmart |
| CodeBC: A More Secure Large Language Model for Smart Contract Code Generation in Blockchain | arXiv 2504.21043 | 보안 지향 코드 생성, 생성 코드의 컴파일 실패 문제 지적 |
| 소형(1~3B) 모델 재진입 탐지 미세조정 | arXiv 2505.19059 | LLaMA 3B vs Qwen2.5-Coder 3B, 합성 데이터 효과 (정확한 제목 미확인) |

### 5.2 서베이

| 논문 | 출처 |
|---|---|
| Large Language Models for Blockchain Security: A Systematic Literature Review | arXiv 2403.14280 |
| Generative Large Language Model usage in Smart Contract Vulnerability Detection | arXiv 2504.04685 (Slither·Mythril과 비교) |
| Large Language Models for Blockchain Security and Analytics: A Survey | IJCAI 2026, https://www.ijcai.org/proceedings/2026/0885.pdf (제목은 검색 요약 기준, 본문 미열람) |
| LLMs in Software Security: A Survey of Vulnerability Detection Techniques and Insights | arXiv 2502.07049 (일반 소프트웨어) |

전통적 ML/DL 기반 스마트 컨트랙트 취약점 탐지 서베이는 이번 조사에서 확정한 제목이 없다 (미확인, 후속 조사 필요).

### 5.3 블록체인 이상 거래·피싱 탐지

| 논문 | 출처 | 요점 |
|---|---|---|
| BlockScan: Detecting Anomalies in Blockchain Transactions | arXiv 2410.04039 | Transformer 재구성 오차, Ethereum·Solana. 데이터 공개 주장 |
| Blockchain Large Language Models (BlockGPT) | arXiv 2304.12749, IACR ePrint 2023/592 | 실행 트레이스로 LM 학습, 의심 트랜잭션 순위 |
| Who Are the Phishers? Phishing Scam Detection on Ethereum via Network Embedding | arXiv 1911.09259 | 거래 그래프 임베딩 기반 피싱 계정 탐지 |
| TSGN: Transaction Subgraph Networks for Identifying Ethereum Phishing Accounts | arXiv 2104.08767 | 서브그래프 네트워크 |
| TTAGN: Temporal Transaction Aggregation Graph Network for Ethereum Phishing Scams Detection | arXiv 2204.13442 | 시간적 집계 그래프 |
| Fishing for Phishers (2025) | arXiv 2504.17953 | 특징 집합·클래스 불균형 영향 (전체 제목 미확인) |
| PhishEye (2026) | arXiv 2605.01207 | 시간 그래프 대조학습, 16만 주소 (전체 제목 미확인) |
| XAI 앙상블 스태킹 이상 계정 탐지 | https://www.ncbi.nlm.nih.gov/pmc/articles/PMC11935758/ | RF·XGBoost·NN 앙상블, 9,841건 |

---

## 6. 키 관리 · 지갑

### 6.1 원칙
- 서버(백엔드·인덱서·오라클 노드)가 서명 키를 평문으로 들고 있지 않는다. 운영 키는 HSM/클라우드 KMS 또는 MPC로, 자금·관리자 권한은 **온체인 멀티시그(Safe)** 로 분리한다.
- "핫 키"가 할 수 있는 일을 컨트랙트 수준에서 제한한다(역할 분리, 한도, 타임락, 일시정지).
- 사용자 지갑 UX는 계정 추상화(ERC-4337)로 개선할 수 있지만, 검증 로직·paymaster가 새 공격면이 된다(3.3 참고).

### 6.2 라이브러리·구현 상태

| 이름 | 링크 | 라이선스 | 상태 | 메모 |
|---|---|---|---|---|
| tss-lib (BNB Chain) | https://github.com/bnb-chain/tss-lib | MIT | 2026-09 푸시, 릴리스 v2.x | Go, {t,n} 임계 ECDSA·EdDSA. 감사 보고서(구버전 커밋): https://docs.bnbchain.org/assets/files/audit-binance-tss-lib-final-63068f1784fabc5be1ec7ffce35acf0b.pdf |
| multi-party-ecdsa (ZenGo) | https://github.com/ZenGo-X/multi-party-ecdsa | GPL-3.0 | 2023-09 이후 정지 | **README: 유지보수 중단, 보안 업데이트 없음.** 프로덕션 코드는 gotham-city로 안내 |
| gotham-city (ZenGo) | https://github.com/ZenGo-X/gotham-city | NOASSERTION | 2024-06 마지막 푸시 | 2자 MPC 지갑 서버/클라이언트 |
| alice (AMIS) | https://github.com/getamis/alice | Apache-2.0 | 2026-09 푸시 | Go 임계 서명 라이브러리 (프로토콜 목록 미확인) |
| kryptology (Coinbase) | https://github.com/coinbase/kryptology | Apache-2.0 | **archived** (2022) | 사용 비권장 |
| Safe Smart Account | https://github.com/safe-fndn/safe-smart-account | LGPL-3.0 | 2026-10 푸시, ★2.2k | 저장소가 safe-global → safe-fndn으로 이전됨. 멀티시그·모듈·가드 |
| ERC-4337 참조 구현 | https://github.com/eth-infinitism/account-abstraction | GPL-3.0 | 2026-01 푸시 | EntryPoint·샘플 계정·paymaster |

보안 경고: Fireblocks의 GG18/GG20 Paillier 키 취약점 보고 https://fireblocks.com/blog/gg18-and-gg20-paillier-key-vulnerability-technical-report 는 널리 쓰인 TSS 라이브러리 다수가 영향을 받았고 일부는 더 이상 유지보수되지 않는다고 지적한다. MPC 라이브러리를 고를 때 **최근 감사·패치 이력**을 먼저 확인한다.

권장: 초기에는 MPC를 직접 구현하지 않는다. 관리자·트레저리는 Safe(2-of-3 이상) + 하드웨어 지갑, 서버 운영 키는 KMS/HSM, 사용자 지갑은 외부 지갑 연결(EOA 또는 4337 스마트 계정)로 시작한다.

---

## 7. 오픈소스 저장소 운영

### 7.1 라이선스 선택

| 선택지 | 장점 | 단점 | 이 프로젝트에서 |
|---|---|---|---|
| Apache-2.0 | 특허 허여·특허 보복 조항, 기업 채택에 유리, 상표 조항 | MIT보다 길고 NOTICE 관리 필요 | **백엔드·인덱서·SDK·프론트엔드 권장** |
| MIT | 가장 단순, Solidity 생태계 표준(OpenZeppelin, scaffold-eth-2) | 특허 조항 없음 | 컨트랙트 라이브러리는 MIT도 무난(SPDX 헤더 필수) |
| LGPL-3.0 | 라이브러리 수정분만 공개 요구 | 컨트랙트에서 "링크" 개념이 모호 | Safe가 사용. 의존 시 고지 의무 확인 |
| GPL-3.0 / AGPL-3.0 | 파생물 공개 강제. AGPL은 네트워크 서비스까지 | 기업·파트너 채택 저해, 마켓 판매 모듈과 충돌 가능 | 보안 모듈을 "판매"할 계획(intro 1·4번)과 맞지 않을 수 있음 |

추천안: 저장소 기본은 **Apache-2.0**, `contracts/`는 MIT 또는 Apache-2.0 중 하나로 통일. 마켓에서 거래될 제3자 보안 도구는 각자 라이선스를 메타데이터(SPDX ID)로 등록하게 하고, 플랫폼 코드와 분리한다. 기여 정책은 DCO(Signed-off-by) 방식이 CLA보다 가볍다. (법률 자문 아님)

### 7.2 공급망 보안 체크리스트

| 항목 | 도구/링크 | 메모 |
|---|---|---|
| 저장소 보안 점수 | OpenSSF Scorecard https://github.com/ossf/scorecard , Action https://github.com/marketplace/actions/ossf-scorecard-action | 공개 저장소 무료, 결과를 Security 탭·배지로 |
| 빌드 출처 증명(SLSA) | `actions/attest-build-provenance` https://github.com/actions/attest-build-provenance (MIT) | GitHub 블로그(2022 글의 2024-12 갱신 공지)가 Artifact Attestations를 새 경로로 안내 https://github.blog/security/supply-chain-security/slsa-3-compliance-with-github-actions . `slsa-github-generator`는 archived |
| 서명 | Sigstore cosign https://github.com/sigstore/cosign (Apache-2.0) | 키리스 서명(OIDC → Fulcio 인증서, Rekor 기록). 컨테이너 이미지·릴리스 바이너리 |
| 의존성 갱신 | Dependabot https://github.com/dependabot/dependabot-core (MIT) 또는 Renovate https://github.com/renovatebot/renovate (AGPL-3.0, 실행만 하면 무관) | Foundry 서브모듈(`lib/`)은 자동 갱신이 약하므로 수동 리뷰 + 버전 태그 고정 |
| SBOM | CycloneDX https://github.com/CycloneDX/specification , cyclonedx-cli https://github.com/CycloneDX/cyclonedx-cli , SPDX https://github.com/spdx/spdx-spec , syft https://github.com/anchore/syft | 릴리스마다 SBOM 첨부, cosign으로 서명 |
| CI 러너 보호 | step-security harden-runner https://github.com/step-security/harden-runner | 러너 네트워크·프로세스 감시. Action은 커밋 SHA로 고정 |
| 비밀 관리 | GitHub Environments + OIDC(클라우드 자격증명 단기 발급) | 배포 키를 Secrets에 장기 보관하지 않음 |
| 보안 정책 | `SECURITY.md`, 비공개 취약점 신고(GitHub Private Vulnerability Reporting) | 버그 바운티는 메인넷 이후 |

---

## 8. 오라클 (가격 · IoT · 오프체인 데이터)

| 오라클 | 방식 | 적합한 용도 | 링크·라이선스 |
|---|---|---|---|
| Chainlink Data Feeds | push(하트비트·편차 트리거) | 결제·펀딩의 토큰↔원화/달러 환산 | https://github.com/smartcontractkit/chainlink (NOASSERTION) |
| Chainlink Functions | 노드들이 사용자 JS를 실행해 임의 API 호출, 비밀은 임계 암호화 | IoT 클라우드 API·견적 외부 데이터 가져오기 | https://docs.chain.link/chainlink-functions , IoT 블로그 https://chain.link/blog/how-chainlink-enables-blockchain-iot-integrations , 예제 https://github.com/smartcontractkit/functions-aws-iot-core (2023 베타 시점 제약 명시) |
| Pyth | pull(사용자가 업데이트를 트랜잭션에 실어 제출) | 빈번한 가격 갱신, L2 | https://github.com/pyth-network/pyth-crosschain (NOASSERTION) |
| API3 | 1st-party(데이터 제공자가 직접 Airnode 운영), push dAPI | 자체 API를 직접 오라클로 노출할 때 참고 구조 | https://github.com/api3dao/airnode (MIT) |
| UMA Optimistic Oracle | 제안 → 이의 기간 → 분쟁 시 DVM 투표 | 크라우드펀딩 마일스톤 달성, 계약 이행 여부 같은 "주관적 사실" 판정 | https://github.com/UMAprotocol/protocol (AGPL-3.0) |

비교 자료는 대부분 벤더·제휴 글이다(예: https://www.spark.money/tools/blockchain-oracle-comparison , https://pyth.network/pyth-vs-chainlink). 지연·정확도 수치는 참고만 한다.

IoT 관점의 결론:
- 오라클은 "데이터를 체인으로 옮기는 신뢰"만 해결한다. **센서 값이 진짜인지**는 해결하지 못한다. 기기에서 서명(보안 요소/TPM에 키 보관)하고, 컨트랙트나 백엔드가 기기 공개키로 검증하는 구조가 필요하다.
- 원본 검증 시스템(intro 1번)은 오라클 없이도 된다: 파일 해시·기기 서명을 직접 앵커링하면 된다. 오라클은 가격·외부 사실이 필요할 때만 쓴다.
- 결제 금액 환산에 가격 피드를 쓸 때는 신선도(`updatedAt`) 검사, 편차 상한, 피드 중단 시 일시정지를 반드시 넣는다(OWASP SC02).

---

## 9. 추천 저장소 구조와 CI 초안

### 9.1 참고 구조
- **scaffold-eth-2** https://github.com/scaffold-eth/scaffold-eth-2 (MIT, 2026-12 활발): `packages/foundry`(또는 `packages/hardhat`) + `packages/nextjs` 모노레포. 문서 https://docs.scaffoldeth.io/ , 생성기 https://github.com/scaffold-eth/create-eth
- **Ponder** https://github.com/ponder-sh/ponder (MIT): TypeScript 인덱서, GraphQL/SQL API, 자체 호스팅. The Graph(AssemblyScript 서브그래프)보다 운영 단순.

### 9.2 제안 레이아웃

```
block_chain_test/
├─ contracts/                 # Foundry 프로젝트
│  ├─ src/                    # Registry(원본검증), Escrow(계약/견적), Crowdfund, Marketplace
│  ├─ test/                   # 단위 + fuzz
│  ├─ test/invariant/         # invariant 핸들러
│  ├─ script/                 # 배포 스크립트
│  ├─ foundry.toml            # [profile.ci] invariant runs 상향
│  └─ slither.config.json
├─ indexer/                   # Ponder (이벤트 → Postgres)
├─ backend/                   # API, 결제 연동, IoT 수집, 서명 서비스(KMS)
├─ frontend/                  # Next.js + wagmi/viem
├─ packages/sdk/              # ABI·타입 공유 (컨트랙트 빌드 산출물에서 생성)
├─ ml/                        # 이상거래·피싱 탐지 실험(노트북 금지, 스크립트+데이터 카드)
├─ docs/  (intro.md, research/, adr/)
├─ .github/workflows/         # ci.yml, security.yml, scorecard.yml, release.yml
├─ SECURITY.md  LICENSE  CONTRIBUTING.md
```

### 9.3 CI 초안 (contracts)

아래는 초안이다. Action 버전은 도입 시 커밋 SHA로 고정한다. Medusa/Halmos는 시간이 오래 걸리므로 야간 스케줄로 분리한다.

```yaml
# .github/workflows/contracts.yml
name: contracts
on:
  pull_request:
    paths: ["contracts/**"]
  push:
    branches: [main]
  schedule:
    - cron: "0 18 * * *"   # 매일 03:00 KST: 장시간 퍼징
permissions:
  contents: read
jobs:
  test:
    runs-on: ubuntu-latest
    defaults: { run: { working-directory: contracts } }
    steps:
      - uses: actions/checkout@v4
        with: { submodules: recursive }
      - uses: foundry-rs/foundry-toolchain@v1
      - run: forge fmt --check
      - run: forge build --sizes
      - run: forge test -vvv
        env: { FOUNDRY_PROFILE: ci }
      - run: forge coverage --report summary

  slither:
    runs-on: ubuntu-latest
    permissions: { contents: read, security-events: write }
    steps:
      - uses: actions/checkout@v4
        with: { submodules: recursive }
      - uses: crytic/slither-action@v0.4.0   # 버전 미확인, 도입 시 최신 태그/SHA 확인
        with:
          target: contracts/
          sarif: results.sarif
          fail-on: medium
      - uses: github/codeql-action/upload-sarif@v3
        with: { sarif_file: results.sarif }

  semgrep:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: pip install semgrep
      - run: git clone --depth 1 https://github.com/Decurity/semgrep-smart-contracts /tmp/rules
      - run: semgrep --config /tmp/rules/solidity/security contracts/src --error

  deep-fuzz:
    if: github.event_name == 'schedule'
    runs-on: ubuntu-latest
    timeout-minutes: 120
    steps:
      - uses: actions/checkout@v4
        with: { submodules: recursive }
      - uses: foundry-rs/foundry-toolchain@v1
      - uses: actions/setup-go@v5
        with: { go-version: stable }
      - run: go install github.com/crytic/medusa@latest
      - run: cd contracts && medusa fuzz --timeout 3600
      - run: pip install halmos && cd contracts && halmos --function check_
```

`foundry.toml` 예:

```toml
[profile.default]
src = "src"
solc_version = "0.8.28"   # 도입 시 알려진 버그 목록 확인 후 확정
optimizer = true

[profile.ci.fuzz]
runs = 5000

[profile.ci.invariant]
runs = 1000
depth = 50
fail_on_revert = false
```

별도 워크플로: `scorecard.yml`(ossf/scorecard-action, 주 1회), `release.yml`(SBOM 생성 → cosign 서명 → attest-build-provenance), `deps`(Dependabot: github-actions, npm, gomod/pip).

---

## 10. 열린 질문

1. **체인 선택**: 이더리움 L2(공개), 사설/컨소시엄 체인, 혹은 혼합? 도구 대부분이 EVM 전제다. 비-EVM을 고르면 2장 도구 세트가 크게 바뀐다.
2. **컨트랙트 업그레이드 정책**: 프록시 업그레이드를 허용할지, 허용하면 누가(Safe 몇-of-몇) 언제(타임락 기간) 하는지.
3. **"PG 없는 카드 결제"(intro 2번)** 는 카드 네트워크·전자금융 규제 문제가 먼저다. 온체인 쪽은 스테이블코인/토큰 결제로 한정할지 결정 필요 (별도 문서 영역).
4. **마켓에서 파는 보안 도구의 라이선스·책임**: AGPL/GPL 도구를 묶어 팔면 소스 공개 의무가 생긴다. 판매 대상이 바이너리인지, SaaS인지, 소스인지 정해야 한다.
5. **IoT 기기 신원**: 기기 키를 보안 요소/TPM에 둘 수 있는 하드웨어인가? 아니면 게이트웨이 서명으로 타협하는가?
6. **AI 감사 도입 범위**: 외부 LLM API에 미공개 컨트랙트 코드를 보내도 되는지(보안 정책), 아니면 로컬 모델(예: 4.3의 7~8B 모델)만 쓸지.
7. **이상 거래 탐지의 라벨**: 우리 마켓 내부 거래는 공개 데이터셋과 분포가 다르다. 초기 라벨(신고·분쟁 기록)을 어떻게 모을지.
8. **감사 예산**: 메인넷 배포 전 외부 감사 또는 공개 경쟁 감사(Code4rena/Sherlock/Cantina 등, 이번 조사에서 링크 미확인)를 받을지.
9. **Halmos 유지보수**: a16z/halmos 마지막 푸시가 2025-08이다. 장기 의존 전에 활동 재확인 필요.
10. **OWASP Smart Contract Top 10 2026판**: 보도는 있으나 공식 페이지에서 목록을 확인하지 못했다. 체크리스트 기준 버전을 무엇으로 할지.
