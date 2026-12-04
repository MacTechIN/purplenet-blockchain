# 01. 블록체인 기반 기술 조사 — 원본 검증·계약·견적·IoT 고객관리·보안 과금

- 범위: `docs/intro.md` 1번 항목 (원본 검증 시스템, 계약 시스템, 견적 시스템, IoT 고객관리, 향후 보안 블록·과금 체계)
- 조사일: 2026-12-03
- 표기 규칙
  - 별 수·최근 활동은 2026-12-03 GitHub API 조회값(`stargazers_count`, `pushed_at`)이다. 조회 시점마다 달라진다.
  - "(미확인)"은 검색 결과나 원문에서 직접 확인하지 못한 내용이다.
  - 링크는 검색 결과, 직접 연 페이지, GitHub API로 존재를 확인한 저장소만 넣었다.

---

## 0. 요약 (추천안)

**한 줄 결론:** 처음부터 자체 체인을 크게 만들지 말고, **"오프체인 원본 + 해시/머클 루트 앵커링 + EVM 호환 스마트컨트랙트"** 구조로 시작한다. 업무 로직용 체인은 **Hyperledger Besu(QBFT) 사설·컨소시엄 네트워크**로 두고, 공개 검증용으로 **공개 체인 체크포인트(OpenTimestamps→Bitcoin 및/또는 Ethereum L2)** 를 겹쳐 쓴다.

| 결정 항목 | 추천 | 이유 |
|---|---|---|
| 업무 체인 | Besu + QBFT (EVM) | 즉시 최종성, 검증자 투표로 노드 관리, Apache-2.0, 이더리움 도구(Foundry·viem·OpenZeppelin·EAS)를 그대로 쓴다. 나중에 공개 L2로 옮기기 쉽다. |
| 공개 증명 | OpenTimestamps(무료, Bitcoin) + 선택적으로 Base/Arbitrum 등 L2에 루트 기록 | 사설 체인만으로는 "운영자가 체인을 다시 쓰지 않았다"를 제3자가 믿기 어렵다. 공개 체인에 주기적으로 루트를 박아 두면 해결된다. |
| 원본 검증 데이터 모델 | SHA-256 해시 → 머클 배치 → 루트 앵커링, 증명서는 W3C VC 2.0 / EAS attestation | 문서·사진은 체인에 올리지 않는다. 검증자는 파일+증명만으로 독립 검증한다. 미디어는 C2PA 매니페스트를 함께 붙인다. |
| 계약·견적 | EIP-712 구조화 서명 + 버전 해시 체인 + EAS attestation | 사람이 읽는 서명 화면, 리플레이 방지(도메인 구분), 견적 개정 이력이 위변조 불가. 법적 효력은 전자서명법상 "당사자 약정"으로 확보. |
| IoT | 장치별 키(가능하면 보안요소/P-256) → did:key 수준의 경량 DID, MQTT 브로커(Mosquitto)→게이트웨이가 배치 해시 앵커링 | 장치는 체인을 직접 다루지 않는다. 게이트웨이가 서명 검증·배치·앵커링을 맡는다. |
| 보안 과금 | 오프체인 사용량 측정 + EIP-712 서명 영수증 + 주기적 정산(채널/배치) + ERC-4337 페이마스터로 가스 숨김 | 호출마다 온체인 거래는 비싸고 느리다. 영수증 루트만 기록하고, 분쟁 시 머클 증명으로 해결한다. |
| 개인정보 | 체인에 개인정보 금지. 솔트 해시조차 오프체인 솔트 삭제로 "파기" 가능하게 설계 | 2026-06 개인정보위 「블록체인 서비스 개인정보 보호 가이드라인」 방향과 일치(아래 2.6 참고). |
| 개발 도구 | Foundry(컨트랙트·테스트) + viem(TS 클라이언트) + OpenZeppelin Contracts 5.x + graph-node 또는 자체 인덱서 | 모두 활발하고 라이선스가 허용적이다. Hardhat은 보조로 둔다. |

**하지 말 것:** 처음부터 Fabric/Cosmos/Substrate로 자체 L1을 만드는 것(소규모 팀에 운영 부담이 크다), 개인정보·원본 파일을 온체인/IPFS 공개 네트워크에 그대로 올리는 것, BSL 라이선스 컴포넌트(EMQX, Arbitrum Nitro)를 오픈소스 핵심 의존성으로 삼는 것.

---

## 1. 플랫폼 선택

### 1.1 선택지 비교

| 방식 | 대표 | 장점 | 단점 | 이 프로젝트 적합도 |
|---|---|---|---|---|
| 앵커링 전용 | OpenTimestamps, Chainpoint | 인프라 거의 없음, 비용 0~극소, 공개 체인 신뢰 | 업무 로직(상태·권한·과금) 없음, 확정까지 수 시간(Bitcoin 블록) | 원본 검증의 **공개 증명 계층**으로 필수 |
| 공개 EVM L2 | Base, Arbitrum, Optimism | 공개 검증성, 지갑·생태계, 2026년 수수료 매우 낮음 | 가스비 변동, 토큰·지갑 UX, 규제(가상자산), 데이터 공개 | 체크포인트 기록·향후 마켓플레이스 결제용으로 **선택적** |
| 허가형 EVM | Hyperledger Besu (QBFT/IBFT2) | EVM 도구 재사용, 즉시 최종성, 노드·계정 권한 관리, 기업 사례 | 검증자 운영 필요(≥4노드 권장), 공개 신뢰는 별도 앵커링 필요 | **업무 체인 1순위** |
| 허가형 비EVM | Hyperledger Fabric | 채널·프라이빗 데이터, 국내 공공 시범사업·논문 다수 | Go/Java/Node 체인코드, MSP·CA·오더러 운영 복잡, EVM 생태계와 단절 | 국내 공공 납품 요구가 있을 때만 |
| 앱체인 프레임워크 | Cosmos SDK/CometBFT, Polkadot SDK(Substrate) | 체인 자체를 설계 가능, 모듈식 | 개발·보안·검증자 운영 부담 최대 | 초기 단계에는 과함 |
| 국내 공개 체인 | Kaia(구 Klaytn+Finschia) | EVM 호환, 카카오·라인 생태계, 한국어 문서 | 가상자산 규제·토큰 가격 노출, 거버넌스가 소수 GC 중심(미확인) | 국내 사용자용 공개 체크포인트·결제 후보 |

### 1.2 자료 표 — 체인/합의 플랫폼

| 이름 | 링크 | 라이선스 | 최근 활동/별 수 | 이 프로젝트에서 쓰는 곳 |
|---|---|---|---|---|
| Hyperledger Besu | https://github.com/besu-eth/besu (API상 저장소가 `besu-eth/besu`로 이전됨, 이전 사유 미확인) | Apache-2.0 | 2026-12-03 push, ★1,871, 최신 릴리스 26.11.3 (2026-11-27) | 업무 체인(QBFT) 노드 |
| Besu QBFT 문서 | https://besu.hyperledger.org/private-networks/how-to/configure/consensus/qbft.md | 문서 | — | 검증자 ≥2/3 가동 필요, 검증자 투표로 추가/제거. Clique는 더 이상 지원 안 함 |
| Besu PoA 개념 | https://besu.hyperledger.org/private-networks/concepts/poa | 문서 | — | 합의 선택 근거 |
| Besu 2025 성과·2026 목표 | https://www.lfdecentralizedtrust.org/blog/a-deep-dive-into-besu-milestones-2025-highlights-and-2026-goals?hsLang=en | 블로그 | 2025-12 | 로드맵(discv5 도입, FAST sync 제거 예정) |
| Oracle Blockchain Platform EE (Besu) | https://docs.oracle.com/en/database/other-databases/blockchain-enterprise/26.2/besuobpee/overview.html | 상용 | 2026 사전 GA | 상용 Besu+QBFT 사례 참고 |
| Hyperledger Fabric | https://github.com/hyperledger/fabric | Apache-2.0 | 2026-12-02 push, ★16,791, 최신 v3.1.5 (2026-06-18) | 공공 납품 대안. v3.0에서 BFT 오더러 도입, v2.5가 LTS |
| Fabric What's new | https://hyperledger-fabric.readthedocs.io/en/latest/whatsnew.html | 문서 | — | 버전 선택 |
| fabric-samples | https://github.com/hyperledger/fabric-samples | Apache-2.0 | 2026-10, ★3,020 | PoC 시 참고 |
| fabric-gateway | https://github.com/hyperledger/fabric-gateway | Apache-2.0 | 2026-11, ★196 | Fabric 클라이언트 |
| Fablo | https://github.com/hyperledger-labs/fablo | Apache-2.0 | 2026-11, ★241 | Fabric 로컬 네트워크 빠른 구성 |
| Hyperledger FireFly | https://github.com/hyperledger-firefly/firefly | Apache-2.0 | 2026-10, ★603 | 체인 위 미들웨어(이벤트·토큰·데이터 교환) 참고 |
| Cosmos SDK | https://github.com/cosmos/cosmos-sdk | Apache-2.0 | 2026-12-03, ★7,095, 최신 v0.55.1 | 장기 앱체인 대안 |
| Cosmos EVM | https://github.com/cosmos/evm | Apache-2.0 | 2026-12-02, ★168 | Cosmos+EVM 조합 대안 |
| CometBFT | https://github.com/cometbft/cometbft | Apache-2.0 | 2026-11-30, ★941 | BFT 합의 엔진(대안) |
| Polkadot SDK | https://github.com/paritytech/polkadot-sdk | 혼합(미확인, GitHub가 단일 라이선스로 인식 못함) | 2026-12-03, ★2,812 | 대안(채택 비추천) |
| Kaia 노드 | https://github.com/kaiachain/kaia | LGPL-3.0 | 2026-12-03, ★66, 최신 v3.0.0 (2026-11-12) | 국내 공개 체크포인트 후보 |
| Klaytn (보관됨) | https://github.com/klaytn/klaytn | LGPL-3.0 | 보관(archived), 마지막 2024-08 | 참고만 |
| Kaia 문서/SDK | https://github.com/kaiachain/kaia-docs , https://github.com/kaiachain/kaia-sdk | MIT | 2026-12-03 | 한국어 문서, SDK |
| Kaia 전환 FAQ | https://docs.kaia.io/misc/kaia-transition/faq-chain-transition/ | 문서 | — | Klaytn 메인넷 하드포크로 이어짐, Baobab→Kairos 테스트넷 |
| Optimism (OP Stack) | https://github.com/ethereum-optimism/optimism | MIT | 2026-12-03, ★6,498 | 공개 L2(Base 등) 기반 |
| Arbitrum Nitro | https://github.com/OffchainLabs/nitro | **BSL 1.1** | 2026-12-03, ★971 | L2 사용은 가능하나 코드 재사용 시 라이선스 주의 |
| Base 수수료 문서 | https://docs.base.org/chain/fees | 문서 | — | L2 실행비+L1 보안비 구조 |
| Base vs Arbitrum 2026 비교 | https://eco.com/support/en/articles/15183718-base-vs-arbitrum-2026-which-l2-fits-your-use-case | 블로그 | 2026-09 | growthepie 인용 중앙값 Base 약 $0.0015, Arbitrum 약 $0.0053 (2차 인용, 직접 미확인) |

### 1.3 한국 맥락

- **공공 분야:** 국내 공공 블록체인 시범사업·논문은 Hyperledger Fabric 사례가 많다(기록관리 시스템, 신원인증, 헬스케어 데이터 공유). Besu 기반 국내 공공 사례는 이번 검색에서 확인하지 못했다(미확인).
  - 블록체인 기록관리 시스템(공공선도 시범사업, Fabric 선택): https://www.accesson.kr/jksarm/assets/pdf/4502/journal-20-4-81.pdf
  - Fabric 기반 헬스케어 데이터 공유 연구: https://www.koreascience.or.kr/article/JAKO202012758285305.page?&lang=ko
  - KISA 블록체인 기술발전전략: https://blockchain.kisa.or.kr/file/블록체인기술발전전략.pdf
  - KISA 2023 블록체인 솔루션 기업 편람: https://blockchain.kisa.or.kr/file/2023_블록체인_솔루션_기업_편람.pdf
  - 서울시 블록체인 플랫폼(서울패스 등): https://news.seoul.go.kr/gov/archives/539131
- **한국은행 프로젝트 한강:** 2026-03 2단계 시작, 9개 은행 참여, 예금토큰 개인 간 송금, 전기차 충전시설 보조금 지급에 적용 예정, LG CNS 주사업자. 원장 플랫폼 종류는 확인하지 못했다(미확인). 예금토큰·보조금 정산 모델은 4번(크라우드펀딩)·과금 설계에 참고할 만하다.
  - https://www.hankyung.com/article/202603189430Y
  - https://magazine.hankyung.com/business/article/202607203763b
  - https://byline.network/2026/04/6-357/
- **Kaia:** Klaytn과 Finschia 거버넌스가 2024-02 합병을 승인했고, Kaia 메인넷은 Klaytn 메인넷을 하드포크해 이어진다. 국내 사용자 대상 공개 체크포인트로 쓸 수 있으나, 업무 체인을 공개 체인에 직접 두는 것은 비추천.
  - https://docs.kaia.io/ko/misc/kaia-transition/finschia/
  - https://theblock.co/post/313465/kakao-line-blockchain-mainnet-launches

---

## 2. 원본 검증(타임스탬프·공증) 표준과 패턴

### 2.1 기본 패턴: 해시 + 머클 배치 + 앵커링

1. 원본 파일은 오프체인(암호화된 객체 저장소)에 둔다.
2. `SHA-256(정규화된 파일)` → 일정 주기(예: 1~10분)로 머클 트리 구성.
3. 머클 루트를 (a) Besu 컨트랙트에 기록, (b) OpenTimestamps로 Bitcoin에 고정, (c) 필요 시 공개 L2에 기록.
4. 사용자에게 "영수증"(파일 해시, 머클 경로, 루트, 앵커 트랜잭션, 시각)을 준다. 검증은 서버 없이도 가능해야 한다.

이 구조는 "Two-tier Blockchain Timestamped Notarization"(arXiv:1902.03136) 논문과 AWS 블로그의 문서 공증 설계(월별 머클 루트를 Ethereum에 기록, 문서별 증명은 메타데이터로 보관)와 같다.

| 이름 | 링크 | 라이선스 | 최근 활동/별 수 | 이 프로젝트에서 쓰는 곳 |
|---|---|---|---|---|
| OpenTimestamps client | https://github.com/opentimestamps/opentimestamps-client | LGPL-3.0+ | 2026-10-27, ★440, PyPI 0.7.1 | Bitcoin 앵커링 클라이언트 |
| OpenTimestamps server | https://github.com/opentimestamps/opentimestamps-server | (미확인, GitHub NOASSERTION) | 2026-11-03, ★274 | 자체 캘린더 서버 운영 시 |
| javascript-opentimestamps | https://github.com/opentimestamps/javascript-opentimestamps | (미확인) | 2023-03 이후 정체, ★153 | 브라우저 검증기(정체 주의) |
| typescript-opentimestamps | https://github.com/lacrypta/typescript-opentimestamps | LGPL-3.0 | 2024-11, ★16 | TS 대안(소규모) |
| OpenTimestamps 소개 | https://raw.githubusercontent.com/opentimestamps/opentimestamps.org/master/index.html | — | — | 프로토콜 개요 |
| Chainpoint CLI | https://github.com/chainpoint/chainpoint-cli | Apache-2.0 | 2020-06 이후 정체, ★59 | 설계 참고만(사실상 비활성) |
| Chainpoint 조직 | https://github.com/chainpoint | — | — | 증명 포맷 참고 |
| AWS 문서 공증 블로그 | https://aws.amazon.com/blogs/web3/notarize-documents-on-the-ethereum-blockchain | — | — | 월별 머클 루트 앵커링 사례 |
| OpenZeppelin MerkleProof | https://github.com/OpenZeppelin/openzeppelin-contracts (contracts/utils/cryptography/MerkleProof.sol, API로 파일 존재 확인) | MIT | — | 온체인 머클 증명 검증 |
| Trillian | https://github.com/google/trillian | Apache-2.0 | 2026-12-02, ★3,767 | 투명성 로그(블록체인 대안/보완) |
| Tessera | https://github.com/transparency-dev/tessera | Apache-2.0 | 2026-12-02, ★268 | 타일 기반 투명성 로그 |
| Sigstore Rekor | https://github.com/sigstore/rekor | Apache-2.0 | 2026-12-02, ★1,241 | 보안 모듈·바이너리 서명 기록("보안 블록") 참고 |

> 판단: 원본 검증의 핵심은 "체인"보다 **추가 전용 로그 + 외부 공개 앵커**다. Trillian/Tessera 같은 투명성 로그는 블록체인 없이 같은 성질을 더 싸게 낸다. 블록체인은 여러 기관이 함께 쓰는 상태·권한·과금이 필요할 때 이점이 있다.

### 2.2 W3C Verifiable Credentials 2.0 / DID

- VC 2.0 계열 7개 명세(데이터 모델 2.0, Data Integrity 1.0, EdDSA·ECDSA 크립토스위트, JOSE/COSE, Bitstring Status List 1.0 등)가 2025년 W3C Recommendation이 되었다.
- DID v1.1은 2026-03 Candidate Recommendation, 2026-04-05 이전에는 Recommendation 불가로 공지. 2026-12 현재 최종 상태는 확인 못함(미확인). 구현은 DID v1.0 기준이 안전.
- 활용: "원본 확인서", "계약 체결 증명", "장치 인증서"를 VC로 발급하면 외부 기관·지갑과 호환된다. 폐기는 Bitstring Status List.

| 이름 | 링크 | 라이선스 | 최근 활동/별 수 | 이 프로젝트에서 쓰는 곳 |
|---|---|---|---|---|
| VC 2.0 Recommendation 발표 | https://www.w3.org/news/2025/the-verifiable-credentials-2-0-family-of-specifications-is-now-a-w3c-recommendation | W3C | 2025 | 표준 근거 |
| VC Data Model 2.0 | https://www.w3.org/TR/vc-data-model-2.0/ | W3C | — | 증명서 포맷 |
| vc-data-model 저장소 | https://github.com/w3c/vc-data-model | W3C | 2026-12-02, ★377 | 명세 추적 |
| DID v1.1 CR | https://www.w3.org/TR/2026/CR-did-1.1-20260305 | W3C | 2026-03 | DID 포맷 |
| DID v1.1 구현 요청 | https://w3.org/news/2026/w3c-invites-implementations-of-decentralized-identifiers-dids-v1-1/ | W3C | 2026 | 상태 확인 |
| Veramo | https://github.com/decentralized-identity/veramo | Apache-2.0 | 2026-12-03, ★546 | TS로 DID/VC 발급·검증 |
| did-jwt | https://github.com/decentralized-identity/did-jwt | Apache-2.0 | 2026-12-03, ★372 | JWT 기반 VC 서명 |
| Credo (구 AFJ) | https://github.com/openwallet-foundation/credo-ts | Apache-2.0 | 2026-12-02, ★362 | 지갑·에이전트 |
| ACA-Py | https://github.com/openwallet-foundation/acapy | Apache-2.0 | 2026-12-02, ★494 | Python 에이전트(Aries) |
| walt.id identity | https://github.com/walt-id/waltid-identity | Apache-2.0 | 2026-12-03, ★331 | 발급·지갑·검증 스택 |
| SpruceID ssi | https://github.com/spruceid/ssi | Apache-2.0 | 2026-11-10, ★266 | Rust 구현(게이트웨이용) |
| digitalbazaar vc | https://github.com/digitalbazaar/vc | BSD-3-Clause | 2026-02, ★216 | Data Integrity JS 구현 |
| Hyperledger Indy node | https://github.com/hyperledger-indy/indy-node | Apache-2.0 | 2026-05, ★704 | 참고만(전용 원장, 채택 비추천) |

### 2.3 Ethereum Attestation Service (EAS)

- 스키마 등록(`SchemaRegistry`) + 증명(`EAS`) 두 컨트랙트. EIP-712 위임 증명, 오프체인 증명, 리졸버(검증 훅) 지원 — 저장소에 `eip712`, `eip1271`, `resolver` 디렉터리 확인.
- Besu 사설망에 그대로 배포 가능(MIT). "문서 원본 확인", "견적 v3 승인", "장치 등록" 등을 스키마로 정의하면 공통 조회·검증 도구를 공유한다.

| 이름 | 링크 | 라이선스 | 최근 활동/별 수 | 이 프로젝트에서 쓰는 곳 |
|---|---|---|---|---|
| EAS contracts | https://github.com/ethereum-attestation-service/eas-contracts | MIT | 2026-07-16, ★324 | 증명 레이어 핵심 |
| EAS SDK | https://github.com/ethereum-attestation-service/eas-sdk | MIT | 2026-08-27, ★146 | TS 클라이언트 |
| ethereum.org EAS 소개 | https://ethereum.org/developers/tools/ethereum-attestation-service-eas/ | — | — | 개념 |
| EAS npm README | https://cdn.jsdelivr.net/npm/@ethereum-attestation-service/eas-contracts@1.9.0/README.md | — | — | 배포 주소·사용법 |
| Optimism EAS 문서 | https://community.optimism.io/identity/contracts-eas | — | — | OP 계열 L2 사전 배포 정보 |

### 2.4 C2PA (콘텐츠 출처)

- 사진·영상·PDF 등에 서명된 매니페스트를 내장. "원본 검증"에서 미디어 파일의 편집 이력을 보여줄 때 쓴다. 매니페스트 해시를 머클 앵커링에 함께 넣으면 "언제 존재했는지"까지 증명된다.

| 이름 | 링크 | 라이선스 | 최근 활동/별 수 | 이 프로젝트에서 쓰는 곳 |
|---|---|---|---|---|
| c2pa-rs | https://github.com/contentauth/c2pa-rs | MIT 또는 Apache-2.0 | 2026-12-03, ★462 | 미디어 매니페스트 생성·검증, C FFI 있음 |
| c2pa 크레이트 문서 | https://docs.rs/crate/c2pa/latest | — | 0.9x대 | v2 claim 기본, CAWG 신원 assertion 일부 지원 |

### 2.5 오프체인 저장소 (IPFS/Filecoin/Arweave)

- **원칙:** 개인정보·계약서 원문은 공개 IPFS/Arweave에 올리지 않는다(삭제 불가). 쓰려면 **암호화 후** 올리고 키 파기로 "파기"를 구현한다. Arweave는 영구 저장이 목적이라 개인정보에는 부적합.
- 실무 추천: 1차 저장은 S3 호환 객체 저장소(MinIO 등, 미확인 조사 대상), 공개해도 되는 산출물(공개 보고서, 보안 모듈 바이너리 해시 목록)만 IPFS.

| 이름 | 링크 | 라이선스 | 최근 활동/별 수 | 이 프로젝트에서 쓰는 곳 |
|---|---|---|---|---|
| Kubo (IPFS) | https://github.com/ipfs/kubo | MIT/Apache-2.0 | 2026-12-01, ★17,194 | 공개 산출물 저장 |
| Helia | https://github.com/ipfs/helia | Apache-2.0 | 2026-12-01, ★1,364 | TS IPFS |
| Lotus (Filecoin) | https://github.com/filecoin-project/lotus | MIT/Apache-2.0 | 2026-12-03, ★2,997 | 장기 보관 계약(선택) |
| Arweave | https://github.com/ArweaveTeam/arweave | GPL-2.0 | 2026-12-02, ★1,085 | 영구 공개 기록(개인정보 금지) |
| Storacha upload-service | https://github.com/storacha/upload-service | (미확인) | 2026-05, ★37 | 참고만 |

### 2.6 개인정보 — PIPA 파기 의무 vs 불변성

- **개인정보보호위원회 「블록체인 서비스 개인정보 보호 가이드라인」(2026-06-25 발표, 07-09 설명회)** 보도 요지:
  - 온체인에 이름·생년월일 등 개인정보를 저장하지 않는 것이 원칙.
  - 파기는 오프체인 개인정보와 **온체인 값 생성에 쓴 솔트 등 추가 정보까지 삭제**해야 이행된 것으로 본다.
  - 난수(솔트) 재사용 금지.
  - 법적 구속력 없는 지침. 원문은 KDI 경제정보센터 첨부로 공개된다고 보도됨(원문 미열람).
  - https://www.blockmedia.co.kr/archives/1117558
  - https://eiec.kdi.re.kr/policy/materialView.do?num=283250
  - https://www.fnnews.com/news/202606251407435835
- **설계 규칙(이 프로젝트):**
  1. 온체인에는 `H(salt_i ‖ 데이터)` 또는 머클 루트만. 솔트는 레코드마다 새로 생성해 오프체인 DB에 저장.
  2. 삭제 요청 시: 원본 + 솔트 + 복호화 키 삭제 → 온체인 해시는 대응 정보 없는 무의미한 값이 된다.
  3. 고객 ID는 체인에서 가명 ID(랜덤)로만 참조, 매핑 테이블은 오프체인.
  4. 장치 ID(MAC, IMEI 등)도 개인정보로 간주해 동일 처리.
- 학술: GDPR 측면 체계적 문헌 검토(arXiv:2210.04541), 카멜레온 해시 기반 수정 가능한 블록체인(arXiv:2103.10756). 카멜레온 해시는 오래된 사본까지 지우진 못한다는 한계 지적(옥스퍼드 법대 블로그: https://blogs.law.ox.ac.uk/business-law-blog/blog/2018/04/law-and-autonomous-systems-series-blockchains-and-right-be-forgotten). → **채택하지 않고 "오프체인+솔트 파기" 방식을 쓴다.**

---

## 3. 계약·견적 시스템 (전자서명)

### 3.1 기술 구성

- **문서 모델:** 견적서/계약서 = 정규화된 JSON(또는 PDF) + 버전. `docHash_v(n) = H(문서 ‖ docHash_v(n-1))`로 개정 이력을 해시 체인으로 묶는다.
- **서명:** EIP-712 `eth_signTypedData_v4`로 `{docHash, version, parties, validUntil, chainId, contract}`에 서명. 도메인 분리자가 다른 앱·체인으로의 재사용을 막는다. 사람이 읽을 수 있는 필드가 지갑에 표시된다.
- **비지갑 사용자:** OpenZeppelin에 `P256.sol`, `WebAuthn.sol`, `RSA.sol`, `SignatureChecker.sol`(ERC-1271)이 있다(API로 파일 존재 확인). → 패스키(WebAuthn, P-256)로 서명하고 스마트 계정(ERC-4337)이 검증하는 흐름이 가능. RSA 검증기가 있으므로 국내 공동인증서(RSA) 서명 결과를 온체인에서 검증하는 실험도 가능(가스비·인증서 체인 검증 범위는 미확인).
- **기록:** 체결 시 EAS attestation(`schema: ContractSigned{docHash, signers[], sigs[]}`) 발행 또는 전용 `AgreementRegistry` 컨트랙트.
- **견적 상태기계:** Draft → Issued(v1..vn) → Accepted / Expired / Superseded. 각 전이를 이벤트로 남기고 금액·품목은 해시만 온체인.

| 이름 | 링크 | 라이선스 | 최근 활동/별 수 | 이 프로젝트에서 쓰는 곳 |
|---|---|---|---|---|
| EIP-712 | https://eips.ethereum.org/EIPS/eip-712 | CC0 | Final | 계약·견적·사용량 영수증 서명 포맷 |
| eth_signTypedData_v4 (MetaMask) | https://docs.metamask.io/wallet/reference/eth_signTypedData_v4/ | — | — | 지갑 서명 API |
| OpenZeppelin Contracts | https://github.com/OpenZeppelin/openzeppelin-contracts | MIT | 2026-12-02, ★27,373, 최신 v5.7.0 (2026-07-29) | EIP712, ECDSA, SignatureChecker, P256, WebAuthn, RSA, MerkleProof, AccessControl, Account(ERC-4337) |
| OZ Contracts Upgradeable | https://github.com/OpenZeppelin/openzeppelin-contracts-upgradeable | MIT | 2026-12-02, ★1,176 | 업그레이드 가능한 레지스트리 |
| OZ Community Contracts | https://github.com/OpenZeppelin/openzeppelin-community-contracts | MIT | 2026-12-02, ★95 | 실험적 계정·검증기 |
| Safe Smart Account | https://github.com/safe-fndn/safe-smart-account | LGPL-3.0 | 2026-10-30, ★2,195 | 법인 다중서명(회사 대표+담당자) |

### 3.2 법적 효력 (한국)

- **전자서명법 전부개정(2020)**: 공인전자서명의 우월한 효력을 폐지. 개정 제3조는 "전자적 형태라는 이유만으로 효력을 부인하지 않고", **법령 또는 당사자 간 약정에 따른 전자서명은 서명·기명날인으로서의 효력**을 갖도록 정리됨(보도 기준, 현행 조문은 국가법령정보센터 확인 필요).
  - https://www.lawtimes.co.kr/news/articleView.html?idxno=161695
  - https://byline.network/?p=58615
- **전자문서법 제4조**: 전자적 형태라는 이유만으로 문서 효력 부정 안 함. **공인전자문서센터**에 보관된 전자문서는 보관 기간 동안 위변조되지 않은 것으로 추정(보도·해설 기준). 블록체인 자체가 법정 요건은 아님.
  - https://ko.wikisource.org/wiki/%EC%A0%84%EC%9E%90%EB%AC%B8%EC%84%9C_%EB%B0%8F_%EC%A0%84%EC%9E%90%EA%B1%B0%EB%9E%98_%EA%B8%B0%EB%B3%B8%EB%B2%95 (구판 포함, 현행 여부 미확인)
  - https://m.boannews.com/html/detail.html?idx=116759 (KB신용정보 공인전자문서센터 지정, 블록체인+양자내성암호 서비스 계획)
- **실무 결론:**
  1. 이용약관에 "본 서비스의 EIP-712/패스키 서명을 당사자 간 약정된 전자서명으로 한다"를 명시 → 제3조 효력 근거.
  2. 고액·분쟁 위험 계약은 본인확인(PASS 등 민간 인증서) 결과를 서명 메타데이터에 묶는다(개인정보는 오프체인).
  3. 법정 보관 의무가 있는 문서는 공인전자문서센터 연계를 별도 검토(블록체인 앵커링은 보조 증거).
  4. 법률 자문 필요(열린 질문 참조).

---

## 4. IoT 고객관리

### 4.1 구성 원칙

- 장치는 체인 노드가 아니다. **장치 → (TLS/mTLS) MQTT 브로커 → 게이트웨이(서명 검증·배치·앵커링) → Besu**.
- 장치 신원: 제조/등록 시 키쌍 생성(가능하면 보안요소, P-256/Ed25519) → `did:key`(공개키 자체가 DID) 형태 → 게이트웨이가 "장치 등록 VC" 또는 EAS 증명 발급 → 온체인 `DeviceRegistry`에는 `deviceDID 해시, 소유 고객 가명 ID, 상태(활성/분실/폐기)`만.
- 데이터 무결성: 장치가 메시지에 서명 → 게이트웨이가 N분 단위 머클 루트 앵커링(HIAS 에이전트·콜드체인 논문과 같은 패턴). 원시 데이터는 시계열 DB.
- 고객관리(CRM)는 일반 DB. 체인은 "장치 소유권 이전, A/S 이력, 펌웨어 버전 해시, 보증 기간" 같은 **분쟁 가능 이벤트**만 기록.
- 경량 DID 연구들은 공통적으로 "기존 DID 메서드는 제약 네트워크용으로 설계되지 않았다", "SD-JWT가 가볍다", "AnonCreds는 MCU에 무겁다"고 지적 → 장치에는 did:key + JWT/COSE 서명만, 무거운 VC 처리는 게이트웨이.

| 이름 | 링크 | 라이선스 | 최근 활동/별 수 | 이 프로젝트에서 쓰는 곳 |
|---|---|---|---|---|
| Eclipse Mosquitto | https://github.com/eclipse-mosquitto/mosquitto | EPL-2.0 또는 BSD-3-Clause | 2026-11-19, ★11,526 | MQTT 브로커(추천) |
| EMQX | https://github.com/emqx/emqx | **BSL 1.1** | 2026-12-03, ★16,977 | 대규모 브로커 후보, 라이선스 제약 주의 |
| Eclipse Paho Python | https://github.com/eclipse-paho/paho.mqtt.python | EPL/EDL(미확인 세부) | 2026-11-04, ★2,437 | 게이트웨이 MQTT 클라이언트 |
| HIAS MQTT Blockchain Agent | https://github.com/leukaemiamedtech/hiasbch-mqtt-blockchain-agent | MIT | 2021-09 이후 정체, ★4 | MQTT→해시 저장 패턴 참고만 |
| IOTA Identity | https://github.com/iotaledger/identity (구 identity.rs) | Apache-2.0 | 2026-09-30, ★344 | IoT DID 설계 참고. IOTA Rebased용은 알파(문서 기준) |
| IOTA DID 메서드 명세 | https://docs.iota.org/developer/iota-identity/references/iota-did-method-spec | — | — | 참고 |
| Helium Program Library | https://github.com/helium/helium-program-library | Apache-2.0 | 2026-11-23, ★163 | DePIN 보상·장치 NFT 참고(Solana) |
| Helium 기술 사례 | https://solana.com/news/case-study-helium-technical-guide | — | 2025-07 | Proof of Coverage(약 6시간 비콘, 약 12개 증인), 장치=압축 NFT |
| Eclipse Tractus-X DT Registry | https://github.com/eclipse-tractusx/sldt-digital-twin-registry | Apache-2.0 | 2026-09, ★19 | 디지털 트윈 레지스트리 설계 참고 |

> Helium은 2023-04 자체 L1에서 Solana로 이전했다. 교훈: 소규모 팀이 자체 L1을 유지하는 비용이 크다.

---

## 5. 보안 블록 및 사용량 기반 과금

### 5.1 "보안 블록" 해석과 설계안

intro.md의 "보안 시스템 보안 블록"을 다음 세 가지로 해석했다(사용자 확인 필요).

1. **보안 이벤트 원장:** 보안 장비·에이전트의 탐지/차단 로그 해시를 앵커링 → 사후 감사·포렌식에서 로그 무결성 증명. (Rekor·Trillian과 같은 투명성 로그 패턴)
2. **보안 모듈 공급망 기록:** 마켓플레이스(4번)에서 파는 보안 도구·모듈의 빌드 해시·서명·버전을 등록 → 설치 전 검증. Sigstore/Rekor 모델 참조.
3. **라이선스·사용권 토큰:** 보안 기능 사용권을 온체인 권한(만료 시각, 호출 한도)으로 표현 → 과금과 연결.

### 5.2 과금 패턴 비교

| 패턴 | 설명 | 장점 | 단점 | 추천 |
|---|---|---|---|---|
| 호출마다 온체인 | 사용 1회=거래 1건 | 단순 | 비용·지연·프라이버시 문제 | ✗ |
| **서명 영수증 + 배치 정산** | 제공자가 EIP-712 사용량 영수증 발급, 고객 측 에이전트가 서명, 주기마다 머클 루트+합계 정산 | 싸고 빠름, 분쟁 시 증명 | 정산 주기 사이 신용 위험 | **1순위** |
| 페이먼트 채널 | 선예치 후 오프체인 누적 서명, 종료 시 정산 | 신뢰 최소화 | 채널 관리 복잡 | 고객·제공자 상호 불신 시 |
| 스트리밍 결제(Superfluid) | 초당 흐름 | 구독형 단순 | 토큰 필요, 라이선스 확인 필요 | 참고 |
| 구독 권한(ERC-4337 + ERC-7715 계열) | 스마트 계정이 범위·기간 제한 세션 키로 정기 인출 허용 | 매번 서명 불필요 | 표준 성숙도 낮음(7715 원문 미확인) | 2단계 |

- **원화 결제 연결:** 실제 돈은 2번 항목(카드 직접 결제)이나 은행 이체로 받고, 체인에는 "선불 크레딧 잔액·차감"만 기록하는 방식이 규제상 가장 단순하다. 체인 위 토큰을 돈처럼 쓰면 가상자산·전자금융 규제 검토가 필요(미확인, 법률 검토 대상).
- **가스 숨김:** Besu 사설망은 가스 가격 0 설정이 가능(미확인, 설정 확인 필요). 공개 L2에서는 ERC-4337 페이마스터로 서비스가 가스를 대납.

| 이름 | 링크 | 라이선스 | 최근 활동/별 수 | 이 프로젝트에서 쓰는 곳 |
|---|---|---|---|---|
| ERC-4337 | https://eips.ethereum.org/EIPS/eip-4337 , https://ercs.ethereum.org/ERCS/erc-4337 | CC0 | EntryPoint 2023-03 메인넷 | 스마트 계정·페이마스터 |
| eth-infinitism account-abstraction | https://github.com/eth-infinitism/account-abstraction | GPL-3.0 | 2026-01, ★1,943 | EntryPoint 참조 구현 (GPL 주의) |
| eth-infinitism bundler | https://github.com/eth-infinitism/bundler | GPL-3.0 | 2025-06, ★400 | 사설망 번들러 |
| permissionless.js | https://github.com/pimlicolabs/permissionless.js | MIT | 2026-10, ★258 | viem 기반 4337 클라이언트 |
| ERC-7579 참조 구현 | https://github.com/erc7579/erc7579-implementation | MIT | 2026-02, ★149 | 모듈형 계정(세션 키 모듈) |
| ZeroDev Kernel | https://github.com/zerodevapp/kernel | (미확인) | 2026-10, ★261 | ERC-7715 지원 계정(2차 출처) |
| Superfluid protocol-monorepo | https://github.com/superfluid-org/protocol-monorepo | 자체 라이선스 파일(EVM 패키지 AGPLv3로 보도, 미확인) | 2026-11-19, ★903 | 스트리밍 결제 참고 |
| Superfluid 개념 문서 | https://docs.superfluid.org/docs/concepts/superfluid | — | — | 참고 |
| Tempo 마이크로트랜잭션 | https://docs.tempo.xyz/learn/use-cases/microtransactions | — | — | 사용량 측정·자동 충전 사례 |
| Gasless Streaming Micropayment Metering (Zenodo) | https://zenodo.org/records/20523131 | — | 2026-06 | 배치 정산 계량 설계 참고(비심사) |
| SuperPaymaster (arXiv) | https://arxiv.org/pdf/2605.05774 | — | 2026 | 페이마스터 중앙 서명자 제거 |

---

## 6. 개발 도구

| 이름 | 링크 | 라이선스 | 최근 활동/별 수 | 이 프로젝트에서 쓰는 곳 |
|---|---|---|---|---|
| Foundry | https://github.com/foundry-rs/foundry | Apache-2.0(+MIT, 미확인) | 2026-12-03, ★10,797, v1.10.1 (2026-11-26) | 컨트랙트 빌드·퍼즈·불변식 테스트, anvil 로컬 체인 |
| Hardhat | https://github.com/NomicFoundation/hardhat | 패키지별 라이선스(루트 LICENSE 기준) | 2026-12-02, ★8,529 | TS 플러그인·배포 스크립트 보조 |
| viem | https://github.com/wevm/viem | MIT | 2026-12-03, ★3,636 | TS 클라이언트(추천) |
| ethers.js | https://github.com/ethers-io/ethers.js | MIT | 2026-06, ★8,728 | 대안 클라이언트 |
| web3j | https://github.com/LFDT-web3j/web3j | (미확인, Apache-2.0 추정) | 2026-12-01, ★5,399 | Java/Kotlin 백엔드 연동 시 |
| The Graph graph-node | https://github.com/graphprotocol/graph-node | Apache-2.0 | 2026-12-02, ★3,169 | 사설망 이벤트 인덱싱(자체 호스팅) |
| Web3Signer | https://github.com/Consensys-Incorporated/web3signer | Apache-2.0 | 2026-12-03, ★271 | 서버 키 원격 서명(HSM/Vault 연동) |
| quorum-dev-quickstart | https://github.com/Consensys-inc-archive/quorum-dev-quickstart | Apache-2.0 | **보관됨** (2026-03) | Besu 로컬 네트워크 예제 참고만 |
| SP1 zkVM | https://github.com/succinctlabs/sp1 | Apache-2.0 | 2026-12-03, ★1,775 | 향후 프라이버시 증명(선택) |

보안 테스트·감사용 데이터(Hugging Face):

| 이름 | 링크 | 라이선스 | 최근 활동/별 수 | 이 프로젝트에서 쓰는 곳 |
|---|---|---|---|---|
| solidity-defi-vulnerabilities | https://huggingface.co/datasets/seyyedaliayati/solidity-defi-vulnerabilities | CC BY-NC 4.0 | (미확인) | 약 270개 Foundry 테스트 케이스, 회귀 테스트 아이디어 |
| solidity_vulnerability_audit_dataset | https://huggingface.co/datasets/GitmateAI/solidity_vulnerability_audit_dataset | (미확인) | (미확인) | LLM 기반 감사 보조 실험 |
| andstor/smart_contracts | https://huggingface.co:443/datasets/andstor/smart_contracts | (미확인) | (미확인) | 검증된 컨트랙트 코퍼스 |

---

## 7. 논문·보고서 목록

| 제목 | 연도 | 링크 | 메모 |
|---|---|---|---|
| Hyperledger Fabric: A Distributed Operating System for Permissioned Blockchains | 2018 | https://arxiv.org/pdf/1801.10228 | Fabric 구조 원전 |
| An In-Depth Investigation of the Performance Characteristics of Hyperledger Fabric | 2021 | https://arxiv.org/pdf/2102.07731 | 1,500+ 구성 성능 측정 |
| Comparative analysis of permissioned blockchain frameworks for industrial applications (Capocasale, Gotta, Perboli) | 2023 | https://doaj.org/article/54ef93234d5d4ccc950bdff72b4f15d6 | Fabric·Sawtooth·Quorum(GoQuorum/Besu 클라이언트) 비교 |
| Permissioned Blockchains: A Comparative Study (Groningen 학위논문) | (미확인) | https://fse.studenttheses.ub.rug.nl/25270/1/Final%20Submission.pdf | Fabric vs Besu 구조 비교 |
| Two-tier Blockchain Timestamped Notarization with Incremental Security | 2019 | https://arxiv.org/pdf/1902.03136 | 머클 배치 공증 |
| Stampery Blockchain Timestamping Architecture (BTA) | 2017 | https://ar5iv.labs.arxiv.org/html/1711.04709 | 앵커링·머클 증명 |
| Enabling the Long-Term Archival of Signed Documents through Time Stamping | 2001 | https://arxiv.org/pdf/cs/0106058 | 장기 보관 서명 문서 |
| A Systematic Literature Review of the Tension between the GDPR and Public Blockchain Systems | 2022 | https://arxiv.org/pdf/2210.04541 | 삭제권 vs 불변성 |
| Rafati Niya, Willems, Stiller — 카멜레온 해시 기반 수정 가능 블록체인 | 2021 | https://arxiv.org/pdf/2103.10756.pdf | 제목 원문 미확인 |
| Blockchain-based Smart Contracts: Applications and Challenges | 2018 | https://arxiv.org/pdf/1810.04699 | 법적 측면 포함 서베이 |
| Smart contracts that are smart and can function as legal contracts | 2018 | https://www.arxiv.org/abs/1805.01279 | 법적 계약으로서 스마트컨트랙트 |
| 스마트컨트랙트 구축·실행 서베이 (Hu et al.) | 2020 | https://arxiv.org/abs/2008.13413v2 | 제목 원문 미확인 |
| A Survey on the Applications of Blockchains in Security of IoT Systems | 2021 | https://arxiv.org/pdf/2112.09296 | 공개키+IMEI+펌웨어 해시 장치 신원 |
| 제약 네트워크용 저부하 SSI/DID 통신 | 2021 | https://arxiv.org/abs/2107.10232 | 제목 원문 미확인 |
| DAXiot: A Decentralized Authentication and Authorization Scheme for Dynamic IoT Networks | 2023 | https://arxiv.org/pdf/2307.06919 | SD-JWT·did:key 경량성 |
| did:self 관련 논문 | 2025 | https://arxiv.org/html/2504.20767v1 | 제목 원문 미확인 |
| Compact and Selective Disclosure for Verifiable Credentials | 2025 | https://arxiv.org/pdf/2506.00262 | IoT·하드웨어 지갑용 경량 VC |
| Lazzaro et al., MQTT + 블록체인 + IPFS (Future Internet 16(7):246) | 2024 | https://mdpi.com/1999-5903/16/7/246 | 해시만 온체인 |
| MQTT-I (Buccafurri et al., IEEE TDSC) | 2024 | https://iris.unirc.it/retrieve/4886410f-f55e-4e1e-8105-b96b48b4331c/Buccafurri_2024_TDSC_MQTT-I_Post.pdf | 머클 트리 기반 MQTT 데이터 흐름 무결성 |
| Auditable Real Time Cold Chain Monitoring (IJACSA 16(10)) | 2025 | https://thesai.org/Downloads/Volume16No10/Paper_103-Auditable_Real_Time_Cold_Chain_Monitoring.pdf | 시간별 요약 앵커링 |
| Blockchain 기반 IoT 보안 리뷰 (Frontiers in Computer Science) | 2025 | https://www.frontiersin.org/articles/10.3389/fcomp.2025.1670473 | 온체인/오프체인 통제 구분 |
| Blockchain IoT 서베이 (Applied Sciences 15(8):4562) | 2025 | https://www.mdpi.com/2076-3417/15/8/4562/html | 보안·자동화·확장성 |
| Blockchain IoT 분산 신원·신뢰 리뷰 (Telecom/IoT 6(4):65) | 2025 | https://mdpi.com/2624-831X/6/4/65 | DID·신뢰 메커니즘 |
| Identity Management Systems for the Internet of Things: A Survey Towards Blockchain Solutions | 2018 | https://www.ncbi.nlm.nih.gov/pmc/articles/PMC6308926/ | IoT IdM 기초 |
| Transferable payment channels 마이크로구매 프로토콜 (Int. J. Inf. Security) | 2024 | https://link.springer.com/article/10.1007/s10207-024-00929-6 | 채널 기반 과금 |
| Shelby: Decentralized Storage Designed to Serve | 2025 | https://arxiv.org/pdf/2506.19233 | 마이크로페이먼트 채널 기본 탑재 |
| SuperPaymaster | 2026 | https://arxiv.org/pdf/2605.05774 | 4337 페이마스터 탈중앙화 |
| The Nubo Virtual Services Marketplace | 2019 | https://arxiv.org/pdf/1909.04934 | 이더리움 과금 서비스 실험 |
| 블록체인 기록관리 시스템 (기록관리학회지 20(4)) | (미확인) | https://www.accesson.kr/jksarm/assets/pdf/4502/journal-20-4-81.pdf | 국내 공공 Fabric 사례 |

---

## 8. 추천 아키텍처 초안

```
 [웹/모바일 앱]  [IoT 장치(did:key, 서명)]   [보안 에이전트/장비]
       │ EIP-712/패스키 서명      │ MQTT over TLS        │ 이벤트·사용량
       ▼                          ▼                      ▼
 ┌──────────────────────── API 게이트웨이 / 백엔드 ────────────────────────┐
 │ 문서서비스  계약·견적서비스  장치레지스트리  사용량계량(영수증)  VC발급(Veramo 등) │
 │      │            │             │              │                         │
 │  암호화 객체저장소   RDB(고객·견적·CRM, 솔트/매핑 — 파기 가능)   시계열DB  │
 │      └──────┬─────┴─────────────┴──────────────┘                         │
 │        Anchor 서비스: 해시 수집 → 머클 배치(1~10분) → 영수증 발급         │
 └──────────────┬───────────────────────────────────────┬──────────────────┘
                ▼                                       ▼
   Besu QBFT 컨소시엄(4+ 검증자)                공개 체크포인트(일 1회~시간 1회)
   - AnchorRegistry (루트, 시각)                 - OpenTimestamps → Bitcoin
   - EAS (SchemaRegistry/EAS)                    - 선택: Base/Arbitrum/Kaia에 루트 기록
   - AgreementRegistry / QuoteRegistry
   - DeviceRegistry (가명 ID, 상태)
   - CreditLedger (선불 크레딧·정산 루트)
   - ERC-4337 EntryPoint + Paymaster(선택)
                ▼
   인덱서(graph-node 또는 자체) → 검증 포털(파일 드롭 → 영수증 검증, 서버 없이도 가능)
```

**컨트랙트 최소 세트(1단계)**

| 컨트랙트 | 핵심 함수/이벤트 | 비고 |
|---|---|---|
| `AnchorRegistry` | `anchor(bytes32 root, uint64 count)`, `Anchored(root, ts, batchId)` | 권한: 앵커 서비스 키만 |
| EAS 배포 + 스키마 | `DocumentOriginal`, `QuoteIssued`, `QuoteAccepted`, `ContractSigned`, `DeviceRegistered`, `UsageSettled` | 스키마에 개인정보 필드 금지 |
| `AgreementRegistry` | `sign(docHash, version, sig)` EIP-712 + ERC-1271 검증 | 다자 서명 완료 시 이벤트 |
| `DeviceRegistry` | `register(didHash, ownerPid)`, `transfer`, `revoke` | ownerPid=랜덤 가명 |
| `CreditLedger` | `deposit(pid, amount, offchainPaymentRef)`, `settle(pid, usageRoot, total)` | 원화 결제는 오프체인 |

**단계별 로드맵(제안)**

1. **M0 (2~4주):** Foundry+anvil에서 `AnchorRegistry`+EAS+머클 배치 서비스+OpenTimestamps 연동, 검증 CLI. 서버 없이 영수증만으로 검증되는지 시험.
2. **M1:** Besu QBFT 4노드(docker) 구성, 계약·견적 EIP-712 서명 흐름, 패스키 서명 시험(OZ WebAuthn/P256).
3. **M2:** IoT 게이트웨이(Mosquitto + 서명 검증 + 배치 앵커링), DeviceRegistry, VC 발급.
4. **M3:** 사용량 영수증·정산(CreditLedger), 보안 이벤트 원장 시범, ERC-4337 페이마스터(선택).
5. **M4:** 공개 L2/Kaia 체크포인트, 외부 검증 포털 공개, 보안 감사.

---

## 9. 위험 · 열린 질문

### 위험

| 위험 | 내용 | 완화 |
|---|---|---|
| 사설 체인 신뢰 | 운영자가 검증자 다수를 쥐면 이력 재작성 가능 | 공개 체인 체크포인트, 검증자 분산(파트너사), 투명성 로그 병행 |
| 개인정보 | 해시라도 추측 가능(전화번호 등 작은 공간) → 개인정보로 볼 수 있음 | 레코드별 랜덤 솔트, 솔트 파기로 삭제, 체인엔 가명 ID만 |
| 법적 효력 | 블록체인 기록 자체가 법정 원본·진본 요건은 아님 | 약관상 전자서명 약정, 필요 시 공인전자문서센터 연계, 법률 자문 |
| 라이선스 | EMQX·Arbitrum Nitro는 BSL, eth-infinitism은 GPL-3.0, Superfluid는 자체/AGPL(미확인) | 핵심 의존성은 Apache/MIT/LGPL 위주, 프로젝트 라이선스 결정 시 호환성 점검 |
| 규제 | 토큰을 결제수단으로 쓰면 가상자산·전자금융 규제 대상 가능 | 1단계는 비양도 크레딧 원장만, 토큰화는 법률 검토 후 |
| 스마트컨트랙트 버그 | 업그레이드·권한 실수 | OZ 사용, Foundry 퍼즈·불변식 테스트, 외부 감사, 업그레이드 타임락 |
| 키 관리 | 앵커 서비스·검증자 키 유출 | Web3Signer+HSM/Vault, 키 순환, 다중서명(Safe) |
| 표준 변동 | DID 1.1·ERC-7715 등 미확정 | DID 1.0·VC 2.0·EIP-712·ERC-4337 등 확정 표준만 1단계에 사용 |
| 프로젝트 정체 | Chainpoint·javascript-opentimestamps·HIAS 에이전트는 사실상 정체 | 프로토콜만 참고, 구현은 활성 저장소 사용 |

### 열린 질문 (사용자 확인 필요)

1. "보안 블록"의 정확한 의미: 보안 이벤트 원장인가, 보안 모듈 공급망 기록인가, 사용권 토큰인가? (5.1의 세 해석 중 선택)
2. 검증자(노드)를 누가 운영하는가: 단독 운영인가, 파트너사·고객사 컨소시엄인가? 단독이면 블록체인 대신 투명성 로그+공개 앵커만으로 충분할 수 있다.
3. 공공기관 납품 계획이 있는가? 있다면 Fabric 요구 여부를 먼저 확인.
4. 과금 통화: 원화(카드·이체) 선불 크레딧인가, 스테이블코인/토큰인가? (2번 카드 결제, 3번 크라우드펀딩 조사와 연결)
5. 계약 서명자 본인확인 수준: 지갑/패스키만으로 충분한가, PASS 등 민간 인증서 연동이 필요한가?
6. IoT 장치 사양: 보안요소(SE/TPM) 탑재 여부, MCU급인지 리눅스급인지 → 장치 측 서명 방식 결정.
7. 오픈소스 라이선스: Apache-2.0으로 할지, LGPL/AGPL로 할지 → 의존성 선택 제약.
8. 확인이 필요한 사실: 개인정보위 가이드라인 원문, 전자서명법 현행 제3조 문구, Besu 사설망 가스 가격 0 설정, DID v1.1 최종 상태, ERC-7715 원문, Besu 저장소 이전(besu-eth) 배경.
