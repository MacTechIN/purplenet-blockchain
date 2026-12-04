# 03. 블록체인 기반 크라우드펀딩(자금조달) 조사

- 대상: `docs/intro.md` 3번 항목 "클라우드 펀딩 시스템 자금조달 방법에 사용" (크라우드펀딩을 뜻함)
- 작성일: 2026-12-03 (계획 단계, 코드 없음)
- 표기 규칙: 링크는 조사 중 실제로 열었거나 검색 결과에서 확인한 것만 적었다. 내용을 직접 확인하지 못한 항목은 **(미확인)**, 법률 전문가 검토가 필요한 항목은 **[법률검토]** 로 표시했다.
- 이 문서는 법률 자문이 아니다. 한국 법 관련 내용은 모두 출시 전에 변호사 검토를 받아야 한다.

---

## 1. 요약 (추천안)

1. **1단계는 "증권이 아닌" 후원형(기부·리워드형)만 만든다.** 수익 배분, 지분, 이자, 거래 가능한 토큰을 약속하는 모델은 자본시장법상 증권(특히 투자계약증권)이 될 수 있다. 증권형은 인가·등록 사업자만 중개할 수 있으므로, 오픈소스 기초 개발 단계에서는 빼는 것이 안전하다. [법률검토]
2. **핵심 컨트랙트는 "목표 미달 시 전액 환불(All-or-Nothing) 에스크로 + 마일스톤별 분할 지급"** 으로 한다. 후원자 보호와 사기(먹튀) 방지에 가장 효과가 크고 구현도 단순하다.
3. **후원 증표는 양도 불가 토큰(영수증 NFT 또는 내부 기록)** 으로 발행한다. 거래 가능한 토큰을 주면 2차 시장 기대가 생기고 증권성·가상자산 해당성 판단이 복잡해진다. [법률검토]
4. **공공재(오픈소스 보안 모듈, 재능기부 등) 지원에는 Quadratic Funding(QF)을 2단계 옵션**으로 붙인다. QF는 Sybil(가짜 계정) 공격에 매우 약하므로 KYC 또는 Human Passport류 점수와 함께 써야 한다.
5. **기반 코드는 OpenZeppelin Contracts(MIT)** 를 쓰고, 자금 보관·집행은 **Safe 멀티시그(LGPL-3.0)** 와 타임락을 쓴다. Juicebox(MIT)는 설계 참고와 일부 재사용 후보, Allo v2(AGPL-3.0)와 Grants Stack(AGPL-3.0)은 Gitcoin이 2025년 운영을 종료했으므로 구조 참고로만 쓴다.
6. **결제 수단**: 후원자는 원화로 내는 경우가 대부분일 것이다. 원화 결제는 intro.md 2번(카드 결제) 조사 결과와 연결하고, 온체인에는 "약정·상태·지급 기록"을 남기는 구조(하이브리드)를 1안으로 둔다. 가상자산이나 스테이블코인으로 직접 받는 방식은 특금법·가상자산이용자보호법·디지털자산기본법(미통과) 영향이 커서 2안으로 미룬다. [법률검토]
7. **증권형(STO)은 2027년 1월(잠정) 토큰증권 제도 시행 후** 인가 증권사·온라인소액투자중개업자와 연동하는 방식으로 검토한다. 직접 중개하지 않는다.
8. **기부형으로 불특정 다수에게 1천만원 이상을 모으면 기부금품법 등록 대상**이 될 수 있다. 플랫폼이 모집자 대신 등록하는지, 모집자에게 등록을 요구하는지를 정해야 한다. [법률검토]

---

## 2. 펀딩 모델 비교표

| 모델 | 작동 방식 | 장점 | 단점·위험 | 블록체인 구현 난이도 | 한국 법 성격(예비 판단) |
|---|---|---|---|---|---|
| 기부형(Donation) | 대가 없이 후원 | 단순, 증권성 낮음 | 사용처 불투명 문제 | 낮음 | 기부금품법(1천만원 이상 모집 시 등록) [법률검토] |
| 리워드형(Reward) | 후원 대가로 제품·서비스 제공 | 국내 시장 익숙(와디즈 등) | 배송 지연·미이행, 기성품 판매 논란 | 낮음 | 전자상거래법·약관법, 공정위 시정 사례 있음 [법률검토] |
| All-or-Nothing 에스크로 | 목표액 달성 시에만 집행, 미달 시 전액 환불 | 후원자 보호, 신뢰 확보 | 목표 설정 실패 시 아무것도 못 받음 | 낮음 | 모델 자체는 중립, 상위 모델(기부/리워드)에 따름 |
| Keep-it-All | 목표 미달이어도 모금액 지급 | 창작자 유리 | 후원자 위험 큼 | 낮음 | 상위 모델에 따름 |
| 마일스톤 분할 지급 | 단계 달성 확인 후 단계별 지급, 실패 시 잔액 환불 | 먹튀 방지 | 달성 판정 주체·분쟁 처리 필요 | 중간 | 상위 모델에 따름. 후원자 투표 구조가 "공동사업"으로 해석될 여지 [법률검토] |
| Quadratic Funding | 매칭 풀을 기여자 수에 가중해 분배 (기여금 제곱근 합의 제곱) | 다수 소액 후원 우대, 공공재에 적합 | Sybil·담합에 취약, 매칭 풀 필요 | 높음 (신원 검증, 프라이버시) | 매칭 풀 출연은 기부 성격 [법률검토] |
| Retroactive Funding | 이미 만든 결과물의 효과를 평가해 사후 지급 | "무엇이 유용했는지"는 사후에 합의하기 쉽다 | 평가 기준·평가자 신뢰 문제, 초기 자금 문제 해결 못 함 | 중간 | 포상·상금 성격 [법률검토] |
| DAO 트레저리 | 토큰·NFT 보유자 투표로 공동 자금 집행 | 투명한 집행 | 거버넌스 공격, 법적 주체 불명확 | 중간 | 거버넌스 토큰이 수익 기대와 묶이면 증권성 문제 [법률검토] |
| Bonding Curve 발행 | 공식에 따라 토큰 가격이 모금액과 함께 오르고, 상환(cash out) 가능 | 즉시 유동성, 자동 가격 결정 | 투기, 초기 참여자 이익 → 증권·가상자산 판단 위험 큼 | 중간 | 한국에서는 사실상 ICO로 볼 수 있음, 피해야 함 [법률검토] |
| 증권형(지분·채권, 크라우드펀딩) | 비상장 중소기업 주식·채권 발행 | 투자 수익 제공, 큰 금액 | 인가·등록·공시·투자한도 | 높음 (규제 준수) | 자본시장법 온라인소액투자중개업 |
| 토큰증권(STO) | 분산원장에 증권 권리 기록 | 소액 분할, 유통 가능(투자계약증권 포함) | 2027년 1월(잠정) 시행 전, 세부 요건 미정 | 높음 | 개정 전자증권법·자본시장법 |
| ICO/코인 판매 | 새 토큰을 팔아 자금 조달 | 전 세계 모금 가능 | 사기 사례 다수, 한국 정부 2017년 금지 방침 | 낮음 | 금지 방침 + 증권이면 자본시장법 위반 |

> 정리: 이 프로젝트의 1단계 범위는 "기부형/리워드형 + All-or-Nothing + 마일스톤"이다. QF와 회고형 지원은 공공재(오픈소스 보안 도구)용 2단계 옵션, 증권형·토큰증권은 제도 시행 후 별도 검토다.

---

## 3. 오픈소스 구현체

GitHub API로 2026-12-03에 라이선스, 최근 push 날짜, archived 여부를 확인했다(스타 수는 참고용).

| 이름 | 링크 | 라이선스 | 활동 (2026-12-03 기준) | 재사용 포인트 |
|---|---|---|---|---|
| OpenZeppelin Contracts | https://github.com/OpenZeppelin/openzeppelin-contracts | MIT | 최신 릴리스 v5.7.0 (2026-07-29), 2026-12-02 push, 스타 2.7만 | `ReentrancyGuard`, `SafeERC20`, `AccessControl`, `Pausable`, `finance/VestingWallet.sol`·`VestingWalletCliff.sol`(마일스톤·시간 지급), Governor(투표). **주의: `Escrow`/`ConditionalEscrow`/`RefundEscrow`는 v5.0.0에서 삭제됨** → 4.x 코드를 참고해 자체 구현 |
| Juicebox v4 (nana-core) | https://github.com/Bananapus/nana-core | MIT | 마지막 push 2026-03-05 | 프로젝트 단위 모금, Ruleset(주기별 규칙), Payout limit(지급 한도), Surplus(초과분), Cash out(본딩 커브식 상환) 구조 참고 |
| Juicebox v6 (nana-core-v6 등) | https://github.com/Bananapus/nana-core-v6 | MIT | 2026-12-02 push, 활발 | v6 저장소에 INVARIANTS.md, RISKS.md, AUDIT_INSTRUCTIONS.md가 있어 설계 불변식 참고에 유용 (내용 일부만 검색으로 확인) |
| Juicebox v3 | https://github.com/jbx-protocol/juice-contracts-v3 | GitHub에 표기 없음 (미확인) | 2024-02 이후 push 없음 | 구버전, 참고만 |
| Allo Protocol v2 | https://github.com/allo-protocol/allo-v2 | AGPL-3.0 | 마지막 push 2025-04-08 | 자금 풀(Pool) + 배분 전략(Strategy) 분리 구조, QF·직접 지급 전략 예시. Gitcoin이 Allo 종료를 계획했다는 보도 있음 → 코드 재사용보다 구조 참고 |
| Gitcoin Grants Stack | https://github.com/gitcoinco/grants-stack | AGPL-3.0 (LICENSE 파일 확인, GitHub 표기는 NOASSERTION) | 2025-05 이후 push 없음, 2025년 5월 운영 종료 | 라운드 운영 UI·QF 라운드 흐름 참고 |
| clr.fund | https://github.com/clrfund/monorepo | GPL-3.0 | 마지막 push 2024-08-01 | MACI 기반 프라이버시·담합 방지 QF. 장기 운영 사례 |
| MACI | https://github.com/privacy-ethereum/maci | MIT | **archived** (마지막 push 2026-07-23) | 영지식 기반 담합 방지 투표. archived라서 직접 의존은 위험, 설계 참고 |
| Giveth | https://github.com/giveth/ | 저장소 대부분 GPL-3.0 (예: giv-token-contracts, DeVouch) | 2026-12 push 있음, 활발 | 기부 플랫폼 운영 구조, DeVouch(프로젝트 검증·보증) 아이디어 참고 |
| Human Passport (구 Gitcoin Passport) | https://github.com/passportxyz/passport | AGPL-3.0 (LICENSE 파일 확인) | 2026-12-01 push | Sybil 점수(0~100), 스탬프 방식. API 연동만 하고 코드 포함은 피하는 것이 라이선스상 안전 |
| Safe Smart Account | https://github.com/safe-fndn/safe-smart-account (구 safe-global) | LGPL-3.0 | 2026-10-30 push, 스타 2,195 | 모금액 보관 멀티시그. 운영자 1인이 단독 인출 못 하게 함 |
| Snapshot | https://github.com/snapshot-labs/snapshot-v1 (구 snapshot) | MIT | 2026-11-11 push | 오프체인 서명 투표. 마일스톤 승인 투표 UI 참고 (오프체인이라 결과 집행은 별도) |
| Aragon OSx | https://github.com/aragon/osx | AGPL-3.0 | 2026-11-11 push | 플러그인형 DAO 권한 관리. AGPL이라 서버 형태 배포 시 소스 공개 의무 유의 |
| Optimism (Retro Funding 운영) | https://github.com/ethereum-optimism/optimism | MIT | 활발 | 회고형 지원은 코드보다 운영 방식 참고: https://community.optimism.io/citizens-house/how-retro-funding-works |
| Hypercerts | https://github.com/hypercerts-org/hypercerts | NOASSERTION | **archived** | 성과 증명서 아이디어만 참고 |

**라이선스 메모**
- 프로젝트 자체 라이선스를 MIT/Apache-2.0으로 정할 경우, AGPL-3.0(Allo, Grants Stack, Passport, Aragon OSx)·GPL-3.0(clr.fund, Giveth) 코드를 복사해 넣으면 전체 라이선스가 바뀐다. 이 코드들은 "구조 참고"로만 쓰고 직접 복사하지 않는다.
- LGPL-3.0(Safe)은 배포된 컨트랙트를 호출하거나 그대로 배포해 쓰는 것은 문제가 적다. 수정 배포 시 조건은 [법률검토](오픈소스 라이선스 검토).

---

## 4. 스마트컨트랙트 설계 초안

### 4.1 구성 요소

```
CampaignFactory        캠페인 생성, 수수료·허용 토큰 목록 관리
 └─ Campaign           캠페인 1건 (상태 머신, 에스크로, 마일스톤)
     ├─ 후원 기록       backer => amount (pull 방식 환불용)
     ├─ Milestones[]   금액 비율, 마감일, 증빙 해시(IPFS 등), 상태
     └─ BackerReceipt  양도 불가 영수증 (ERC-721 비양도 또는 내부 매핑)
Treasury (Safe)        플랫폼 수수료·분쟁 예치금 보관, 멀티시그
Arbiter (선택)         분쟁 판정 (멀티시그 또는 후원자 투표 + 타임락)
```

### 4.2 상태 흐름

```
 Draft ──publish──▶ Funding ──(deadline, raised ≥ goal)──▶ Succeeded
   │                  │                                      │
   │ cancel           │ (deadline, raised < goal)            │ 첫 마일스톤 지급
   ▼                  ▼                                      ▼
 Cancelled         Failed ──▶ 후원자가 refund() 호출     InProgress
                                                     │  ├─ 마일스톤 i 증빙 제출 → 이의 기간
                                                     │  ├─ 승인(또는 이의 없음) → 지급 i
                                                     │  └─ 거절/마감 초과 → Disputed
                                                     ▼
                                     Completed ◀── 마지막 마일스톤 지급
                                     Disputed ──판정──▶ InProgress 또는 Refunding
                                     Refunding ──▶ 미지급 잔액을 기여 비율대로 환불
```

### 4.3 핵심 규칙

1. **목표·마감은 생성 후 변경 불가.** 변경이 필요하면 새 캠페인을 만든다.
2. **환불은 pull 방식.** 컨트랙트가 후원자에게 일괄 송금하지 않고, 각자 `refund()`를 호출한다. 재진입 공격과 가스 한도 문제를 피한다(OpenZeppelin 4.x `RefundEscrow`와 같은 방식).
3. **마일스톤 지급 비율 합계는 100%** 이고, 첫 지급 비율에 상한(예: 30%)을 둔다. 상한 값은 정책으로 정한다.
4. **마일스톤 승인 방식(택 1, 설정값)**
   - (a) 낙관적 승인: 증빙 제출 후 N일 이의 기간 동안 후원 금액 기준 X% 이상이 반대하지 않으면 자동 지급.
   - (b) 명시적 투표: 후원 금액 가중 과반 찬성 시 지급. Snapshot(오프체인) + 집행자(멀티시그) 또는 Governor(온체인).
   - (c) 중재자 판정: 플랫폼/제3자 멀티시그가 판정. 가장 단순하지만 중앙화.
   - 후원자 투표가 "투자자 간 공동사업"처럼 보이지 않도록 문구·구조를 정해야 한다. [법률검토]
5. **환불 금액 계산**: `refund_i = 미지급잔액 × (기여_i / 총기여)`. 이미 지급된 마일스톤 금액은 돌려받을 수 없다는 점을 후원 전에 고지한다.
6. **수수료**는 성공 시 지급분에서만 떼고, 실패·환불 시에는 떼지 않는다(정책 결정 필요).
7. **긴급 정지(Pausable)** 는 새 후원만 막고 환불은 막지 않는다. 운영자가 자금을 묶어둘 수 없게 한다.
8. **업그레이드 불가(Immutable) 캠페인 컨트랙트**를 기본으로 한다. 업그레이드 가능 프록시는 운영자가 로직을 바꿔 자금을 가져갈 수 있다는 신뢰 문제가 있다.
9. **결제 토큰**: 하이브리드(원화 결제 → 온체인 기록) 1안에서는 컨트랙트가 실제 자금을 보관하지 않고 "약정 원장"만 기록하고, 실제 자금은 에스크로 계좌(은행·PG)에 둔다. 온체인 자금 보관(2안)은 허용 토큰을 화이트리스트로 제한한다. [법률검토]

### 4.4 인터페이스 스케치 (의사 코드)

```solidity
// 개념 스케치. 실제 구현 전 설계 검토·감사 필요.
interface ICampaign {
    enum State { Draft, Funding, Succeeded, InProgress, Disputed, Refunding, Completed, Failed, Cancelled }

    function contribute(uint256 amount) external;           // Funding 상태에서만
    function finalize() external;                            // 마감 후 누구나 호출 → Succeeded/Failed
    function submitMilestone(uint256 i, bytes32 evidenceHash) external; // 창작자
    function objectMilestone(uint256 i) external;            // 후원자 (금액 가중)
    function releaseMilestone(uint256 i) external;           // 이의 기간 종료 후 누구나 호출
    function openDispute(uint256 i) external;
    function resolveDispute(uint256 i, bool approve) external; // Arbiter만
    function refund() external;                              // Failed/Refunding/Cancelled 상태에서 pull 환불
    function state() external view returns (State);
}
```

### 4.5 QF 확장 (2단계)

- 매칭 금액: 프로젝트 p의 이상적 매칭 = (Σ√c_i)² − Σc_i. 매칭 풀이 모자라면 비율로 줄인다 (Buterin·Hitzig·Weyl 2019).
- 계산은 오프체인에서 하고, 결과 머클 루트와 계산 스크립트 해시를 온체인에 올려 누구나 검증하게 한다(일반적인 방식).
- 담합 완화: Gitcoin이 GG23에서 쓴 Connection-Oriented Cluster Matching(COCM)처럼 밀접하게 연결된 후원자 집단의 매칭을 줄이는 방식을 검토한다(Miller·Weyl·Kanich 2025).
- 참가 자격: KYC 완료 계정 또는 Human Passport 점수 기준 이상.

---

## 5. 한국 법·규제

> 아래는 공개 자료를 정리한 것이다. 금액·요건은 바뀔 수 있으므로 국가법령정보센터(https://www.law.go.kr) 현행 조문으로 다시 확인해야 한다. 모든 항목이 [법률검토] 대상이다.

### 5.1 자본시장법: 증권형 크라우드펀딩 (온라인소액투자중개업)

- 증권형 크라우드펀딩은 자본시장법상 **온라인소액투자중개업자**를 통해서만 중개할 수 있다(2016년 도입).
- 2020-06-16 금융위원회 「크라우드펀딩 발전방안 간담회」 보도자료: https://www.fsc.go.kr/no010101/74385
  - 발행기업 범위: 비상장 창업·벤처기업 → **비상장 중소기업**으로 확대
  - 발행한도: 주식 **연 15억원 → 30억원**, 채권은 연 15억원 유지(상환액만큼 한도 복원)
  - 투자한도: 연간 총 투자한도를 약 2배로(일반투자자 **연 2,000만원**, 적격투자자 **연 4,000만원**), **기업당 한도는 유지**
- 기업당 한도의 현재 금액(일반투자자 기업당 500만원으로 적은 자료가 있음)은 확정하지 못했다 **(미확인)**. 시행령·금융투자업규정 확인 필요.
- 시사점: 이 프로젝트가 지분·채권·수익배분형 펀딩을 직접 중개하면 무인가(무등록) 영업이 된다. 증권형은 등록된 중개업자와 연동(API·제휴)하는 방식만 검토한다.

### 5.2 토큰증권(STO) 제도화 상황

- 2023-02-06 금융위원회 「토큰 증권(Security Token) 발행·유통 규율체계 정비방안」: https://fsc.go.kr/no010101/79386
  - 증권 여부는 **이름이나 기술이 아니라 권리의 실질**로 판단한다. 판단 책임은 발행인·유통업자에게 있다.
  - 해외에서 발행해도 국내 투자자에게 팔면 자본시장법이 적용된다.
  - 증권일 가능성이 높은 예: 사업 성과에 따른 수익 분배 권리. 낮은 예: 발행인이 없는 자산, 상환을 약속하지 않는 지급 수단 등.
  - 투자계약증권의 "공동사업" 요건은 투자자 간(수평적) 또는 투자자-발행인 간(수직적) 수익 연관성으로 판단한다(관련 해설 기사: https://www.etoday.co.kr/news/view/2218702).
  - 발행인 계좌관리기관, 장외거래중개업 신설 방향 제시. 증권이 아닌 디지털자산은 별도 법(디지털자산기본법)으로 규율 예정.
- 2026-01-15 금융위원회 보도자료 「토큰증권 도입 및 투자계약증권 유통을 위한 전자증권법·자본시장법 개정안 국회 본회의 통과」: https://www.fsc.go.kr/no010101/86064?curPage=55
  - 전자증권법: 분산원장을 증권 계좌부로 쓸 수 있게 하여 토큰증권 발행 허용. 분산원장 정의 신설.
  - 자본시장법: 그동안 증권사 유통이 금지됐던 **투자계약증권의 유통(증권사 중개) 허용**.
  - 토큰증권도 증권이므로 무인가 중개 금지, 공모 시 증권신고서 제출 등 기존 규제가 그대로 적용된다.
  - **시행: 공포 1년 후, 2027년 1월(잠정).** 2026년 2월 「토큰증권 협의체」(금융위·금감원·예탁결제원·금투협 등) 킥오프 예정이라고 밝힘.
  - 공포일, 시행령·감독규정 세부안(발행인 계좌관리기관 요건 등)의 현재 진행 상황은 확인하지 못했다 **(미확인)**.

### 5.3 가상자산 관련

- **가상자산 이용자 보호 등에 관한 법률**: 2023-07-18 제정, **2024-07-19 시행**. 이용자 자산 보호, 시세조종 등 불공정거래 규율, 금감원 검사·금융위 제재가 핵심(금융위 안내: https://fsc.go.kr/edu/news/82690?curPage=5 , 보도자료: https://www.fsc.go.kr/po010105/82682). 불공정거래 형사처벌·과징금 수준은 보도자료 요약 기준이므로 조문 확인 필요.
- **디지털자산기본법(이른바 2단계법)**: 발행·유통·공시·스테이블코인 규율을 담을 예정이나, 2026년 9월 보도 기준 **국회 미통과**(연내 처리 목표라는 여당 입장). https://www.newsis.com/view/NISX20260917_0003793358 , https://news.mtn.co.kr/news-detail/2026032516390855040 . 2026-12 현재 처리 여부는 **(미확인)**.
- **ICO 금지 방침**: 2017-09-29 「가상통화 관계기관 합동TF」 보도참고자료에서 "기술 용어 등에 관계없이 모든 형태의 ICO를 금지할 방침"을 밝혔다(증권형·코인형 모두). 증권발행 형식의 가상통화 자금조달은 자본시장법 위반으로 처벌한다는 9월 1일 방침도 재확인. https://fsc.go.kr/no010101/72848
  - 이 금지는 법률 조항이 아닌 정부 방침이며, 현재까지 어떤 법적 효력·집행 근거로 남아 있는지는 [법률검토].
- **특정금융정보법(가상자산사업자 신고)**: 플랫폼이 후원금으로 가상자산을 받아 보관·이전하면 가상자산사업자 신고 대상이 될 수 있다. 이번 조사에서 공식 출처를 확인하지 못했다 **(미확인)**. [법률검토]
- **유사수신행위법**: 원금·수익 보장을 약속하고 자금을 모으면 해당될 수 있다는 점이 2017년 TF 자료에 언급됨. 세부 조문 미확인. [법률검토]

### 5.4 기부형: 기부금품법

- 불특정 다수에게 **1천만원 이상** 기부금품을 모집하려면 모집·사용계획서를 작성해 행정안전부장관 또는 시·도지사에게 **등록**해야 한다(서울시 안내: https://news.seoul.go.kr/gov/archives/111984).
- **모집비용**은 모집금액 규모에 따라 **100분의 15 이내에서 대통령령이 정한 비율**까지만 충당할 수 있다(대법원 판결 자료에서 조문 인용 확인: https://scourt.go.kr/sjudge/1676272314141_161154.pdf). 규모별 실제 비율은 시행령 확인 필요 **(미확인)**.
- 법 명칭이 「기부금품의 모집ㆍ사용 및 기부문화 활성화에 관한 법률」로 바뀐 것으로 보이는 자료가 있다 **(미확인, 법령정보센터 확인 필요)**.
- 열린 질문 [법률검토]
  - 플랫폼(중개자)과 모집자(캠페인 개설자) 중 누가 등록 의무자인가?
  - 가상자산·토큰으로 받은 후원이 "기부금품"에 포함되는지, 금액 산정은 어떻게 하는지?
  - 플랫폼 수수료가 "모집비용"에 들어가는지?

### 5.5 리워드형: 전자상거래법·약관

- 공정거래위원회 2021-07-05 보도자료 「이제 와디즈 펀딩기간 끝나도 펀딩 취소 가능합니다!」: https://www.korea.kr/briefing/pressReleaseView.do?newsId=156460149
  - 해외유통상품(기성품)은 "펀딩"이 아니라 "유통"으로 보고 **수령 후 7일 내 청약철회** 등 전자상거래법상 권리 적용.
  - 하자 제품 펀딩금 반환 신청 기간을 **수령일부터 14일**로 연장, 기간이 지나도 판매자 책임 면제 안 됨.
  - 중개 플랫폼도 자신의 고의·과실이 있으면 책임을 지도록 약관 시정.
- 시사점: 리워드형에서는 "신제품 개발 후원"과 "기성품 판매"를 구분하고, 기성품이면 일반 통신판매로 처리해야 한다. 스마트컨트랙트의 "환불 불가" 규칙이 전자상거래법상 청약철회 권리와 충돌할 수 있다. [법률검토]
- 리워드형 펀딩 일반에 대한 전자상거래법 적용 기준을 정한 공식 지침은 이번 조사에서 찾지 못했다 **(미확인)**.

### 5.6 토큰 판매가 "증권"이 되는 경우 (실무 체크리스트)

금융위 2023 가이드라인의 "권리의 실질" 원칙을 기준으로, 아래 중 하나라도 해당하면 증권일 가능성이 높으므로 1단계 범위에서 뺀다. [법률검토]

- 프로젝트 수익·매출·이익을 토큰 보유자에게 나눠 준다.
- 토큰 가치 상승을 홍보하거나, 거래소 상장·바이백을 약속한다.
- 원금 상환 또는 이자를 약속한다(채무증권·유사수신 가능성).
- 후원자들이 공동으로 사업 성과를 기대하며, 그 성과가 발행인의 노력에 달려 있다(투자계약증권).
- 본딩 커브 등으로 "먼저 사면 싸다"는 구조를 둔다.
- 반대로, 양도 불가 영수증, 제품·서비스 제공권(리워드), 순수 기부 기록은 증권일 가능성이 낮다(단 최종 판단은 개별 사안별).

---

## 6. 보안·사기 방지

### 6.1 위협 모델

| 위협 | 설명 | 대응 |
|---|---|---|
| 먹튀(Rug pull) | 모금 후 창작자가 자금을 들고 사라짐 | 마일스톤 분할 지급, 첫 지급 상한, 미지급 잔액 환불, 신원 확인(KYC) |
| 운영자 권한 남용 | 관리자 키로 자금 인출, 업그레이드로 로직 변경 | 업그레이드 불가 캠페인, 관리자는 Safe 멀티시그 + 타임락, 관리자가 후원금에 접근하는 함수 자체를 두지 않음 |
| 재진입·회계 오류 | 환불·지급 시 재진입 | Checks-Effects-Interactions, `ReentrancyGuard`, pull 환불, 불변식 테스트(퍼징) |
| 악성 토큰 | 수수료형·리베이스 토큰으로 회계 깨짐 | 허용 토큰 화이트리스트, 실제 입금액 기준 회계 |
| Sybil 공격 | 가짜 계정으로 QF 매칭·투표 조작 | KYC, Human Passport 점수, 계정당 한도, COCM 같은 담합 보정 |
| 담합·자전 후원 | 프로젝트끼리 서로 후원해 매칭 부풀리기 | 클러스터 매칭, 사후 감사, 매칭 지급 지연 후 이의 기간 |
| 거버넌스 공격 | 대량 후원 후 마일스톤 투표 장악 | 투표 기준 시점 스냅샷, 1인 상한, 이의 기간 |
| 피싱·가짜 캠페인 | 유명 프로젝트 사칭 | 개설자 검증 배지, 도메인·계정 연결 증명 |
| 개인정보 | KYC 정보 온체인 노출 | KYC 원본은 오프체인 보관, 온체인에는 "검증됨" 여부나 해시만 |

### 6.2 Sybil 방지와 KYC

- **Human Passport (구 Gitcoin Passport)**: 2024년 12월 Passport XYZ에서 Human Passport로 이름 변경(https://crypto-fundraising.info/projects/human-passport-ex-gitcoin-passport/ 기준, 2차 자료). GG23(2025-04)에서는 스탬프 수집 대신 **주소의 온체인 이력을 분석하는 모델 기반 탐지**로 0~100 점수를 매기고, Gitcoin의 COCM과 함께 겹겹이 방어했다고 설명한다: https://human.tech/blog/human-passport-x-gitcoin-grants-defending-gg23-with-model-based-sybil-detection
  - 한계: 모델이 비공개(proprietary)라 판정 근거를 설명하기 어렵다. 한국 사용자는 온체인 이력이 적어 점수가 낮게 나올 가능성 **(미확인)**.
- **국내 KYC**: 본인확인(휴대폰·실명계좌 등)이 Sybil 방지에는 가장 확실하다. 증권형·가상자산 연동 시에는 법적 의무가 될 수 있다. 개인정보보호법 준수 설계 필요. [법률검토]
- Douceur(2002)는 "논리적으로 중앙화된 인증 기관 없이는 Sybil 공격을 사실상 막을 수 없다"고 보였다. 완전 익명 QF는 현실적으로 어렵다는 근거로 쓸 수 있다.

### 6.3 사기 탐지 데이터·모델 (Hugging Face 등)

| 이름 | 링크 | 내용 | 비고 |
|---|---|---|---|
| Forta Malicious Smart Contract Dataset | https://huggingface.co/datasets/forta/malicious-smart-contract-dataset | 이더리움 악성/정상 컨트랙트 7만 행, `malicious` 라벨, 바이트코드·디컴파일 opcode 포함 | MIT. 캠페인이 연동하는 외부 컨트랙트 위험 점수에 활용 가능 |
| FuseChain Multimodal Ethereum Fraud Dataset | https://huggingface.co/datasets/Nileshka/fusechain-data | 주소 단위 사기/정상 라벨 + SNS 신호, 약 3.5만 주소 | 검색 결과로만 확인 **(미확인)** |
| semiotic/erc20-token-labels | https://huggingface.co/datasets/semiotic/erc20-token-labels | ERC-20 토큰 라벨 | 내용 **(미확인)** |
| TM-RugPull | https://arxiv.org/abs/2602.21529 | 5개 체인, 1,028개 토큰 프로젝트, 시간 누수 방지 러그풀 데이터셋 | 논문 |
| RPHunter | https://arxiv.org/html/2506.18398v3 | 코드+트랜잭션 결합 러그풀 탐지, 645건 수동 분석 | 논문 |

- 이 프로젝트에서는 토큰 발행을 하지 않으므로 러그풀 탐지 모델의 직접 필요성은 낮다. 대신 "캠페인 개설자 지갑 위험도", "후원 주소 Sybil 의심도" 같은 보조 지표로만 쓰는 것이 현실적이다.

---

## 7. 논문·자료 목록

### 7.1 펀딩 메커니즘

1. Vitalik Buterin, Zoë Hitzig, E. Glen Weyl, "A Flexible Design for Funding Public Goods", *Management Science* 65(11), 2019, pp. 5171–5187. DOI 10.1287/mnsc.2019.3337. https://arxiv.org/abs/1809.06421 — QF 원 논문.
2. Joel Miller, E. Glen Weyl, Chris Kanich, "Fair Decisions through Plurality: Results from a Crowdfunding Platform", EAAMO '25, arXiv 2025-09. https://arxiv.org/abs/2509.18343 — 연결 기반 QF(CO-QF), 플랫폼 채택률 89%, 400만 달러 이상 분배 보고.
3. "Quadratic Funding and Matching Funds Requirements", arXiv 2010.01193. https://arxiv.org/pdf/2010.01193 — 담합·신원 사기 분석, Gitcoin 데이터에서 상호 후원 관찰. (저자명은 검색 요약에서만 확인 **(미확인)**)
4. Gitcoin·BlockScience, "How to Attack and Defend Quadratic Funding" (블로그, 비심사). https://gitcoin.co/blog/how-to-attack-and-defend-quadratic-funding/
5. clr.fund, "Trust-minimized quadratic matching" (ethresear.ch). https://ethresear.ch/t/trust-minimized-quadratic-matching-clr-fund/7352
6. "On the (im)possibility of privacy-preserving quadratic funding" (ethresear.ch). https://ethresear.ch/t/on-the-im-possibility-of-privacy-preserving-quadratic-funding/9039
7. Optimism Retro Funding 운영 문서: https://community.optimism.io/citizens-house/how-retro-funding-works , 2025 회고: https://www.optimism.io/blog/retro-funding-2025
8. Juicebox v4 문서(Surplus, Cash out tax rate = 본딩 커브식 상환): https://juice-docs.vercel.app/v4/learn/glossary/surplus , https://juice-docs.vercel.app/v4/learn/glossary/cash-out-tax-rate

### 7.2 ICO·블록체인 크라우드펀딩 실증

9. Sabrina T. Howell, Marina Niessner, David Yermack, "Initial Coin Offerings: Financing Growth with Cryptocurrency Token Sales", *Review of Financial Studies* 33(9), 2020, pp. 3925–3974. NBER WP 24774: https://www.nber.org/papers/w24774 — ICO 1,500건 이상 분석, 공시·약속 신뢰성·거래소 상장이 성과와 관련.
10. Saman Adhami, Giancarlo Giudici, Stefano Martinazzi, "Why do businesses go crypto? An empirical analysis of initial coin offerings", *Journal of Economics and Business* 100, 2018, pp. 64–75. https://ideas.repec.org/a/eee/jebusi/v100y2018icp64-75.html — ICO 253건 성공 요인.
11. "Blockchain-based Decentralized Co-governance: Innovations and Solutions for Sustainable Crowdfunding", arXiv 2306.00869. https://arxiv.org/pdf/2306.00869 — 크라우드펀딩 공동 거버넌스, 자금 사용 계획 온체인화. (본문 미열람 **(미확인)**)
12. "Capitalizing on Blockchain Technology for Efficient Crowdfunding: An Exploration of Ethereum's Smart Contracts" (IIETA). https://iieta.org/node/15375 — 마일스톤 미달 시 환불 구조 제안. (본문 미열람 **(미확인)**)
13. "A Comprehensive Survey on Smart Contract Construction and Execution", arXiv 2008.13413. https://arxiv.org/pdf/2008.13413v1.pdf — 2016 The DAO(크라우드펀딩형 DAO) 해킹 사례 포함.

### 7.3 Sybil·사기

14. John R. Douceur, "The Sybil Attack", IPTPS 2002, LNCS 2429, pp. 251–260. https://www.microsoft.com/en-us/research/publication/the-sybil-attack/
15. "New Online Communities: Graph Deep Learning on Anonymous Voting Networks to Identify Sybils in Polycentric Governance", arXiv 2311.17929. https://arxiv.org/pdf/2311.17929
16. Dianxiang Sun, Wei Ma, Liming Nie, Yang Liu, "SoK: Comprehensive Analysis of Rug Pull Causes, Datasets, and Detection Tools in DeFi", arXiv 2403.16082 (2024). https://arxiv.org/abs/2403.16082 — 러그풀 원인 34개 분류, 기존 탐지 도구가 9개 원인 미탐지.
17. "RPHunter: Unveiling Rug Pull Schemes in Crypto Token via Code-and-Transaction Fusion Analysis", arXiv 2506.18398. https://arxiv.org/html/2506.18398v3
18. "TM-RugPull: A Temporally Sound, Multimodal Dataset for Early Detection of Rug Pulls Across the Tokenized Ecosystem", arXiv 2602.21529. https://arxiv.org/html/2602.21529v1
19. "A Deep Dive into NFT Rug Pulls", arXiv 2305.06108. https://arxiv.org/pdf/2305.06108

### 7.4 생태계 현황 자료

20. Gitcoin, "Focusing Gitcoin's Future: Sunsetting Grants Stack [EoL May 2025]": https://gov.gitcoin.co/t/focusing-gitcoins-future-sunsetting-grants-stack-eol-may-2025/20333
21. The Block, Gitcoin 소프트웨어 부문 축소 보도(2025-04-25): https://www.theblock.co/news/markets/2025-04-25-ethereum-public-goods-funding-protocol-gitcoin-winding-down-its-software-division-352055 — Allo Protocol 종료 계획 포함(검색 요약 기준).
22. OpenZeppelin Contracts v5.0.0 릴리스 노트(Escrow 계열 삭제): https://www.github.com/OpenZeppelin/openzeppelin-contracts-upgradeable/releases/tag/v5.0.0

---

## 8. 위험·열린 질문

### 8.1 법률 검토가 반드시 필요한 항목 [법률검토]

1. 후원자 투표로 마일스톤을 승인하는 구조가 투자계약증권의 "공동사업" 요소로 해석될 여지가 있는가?
2. 양도 불가 영수증 NFT가 가상자산(가상자산이용자보호법·특금법) 또는 증권에 해당하지 않는가?
3. 플랫폼이 원화 후원금을 보관하는 경우 전자금융거래법상 선불·에스크로 관련 등록이 필요한가? (이번 조사 범위 밖, **(미확인)**)
4. 가상자산·스테이블코인으로 후원을 받을 때 특금법 가상자산사업자 신고 대상이 되는가? 디지털자산기본법 통과 시 달라지는 점은?
5. 기부형 캠페인에서 기부금품법상 등록 의무자는 누구인가? 플랫폼 수수료는 모집비용(15% 이내 상한)에 포함되는가?
6. 리워드형에서 스마트컨트랙트의 "목표 달성 후 환불 불가" 규칙과 전자상거래법상 청약철회 권리가 충돌할 때 처리 방법.
7. 2017년 ICO 금지 방침이 현재 어떤 법적 근거로 집행되는지, 그리고 비증권형 토큰 배포(리워드 포인트 등)에 영향이 있는지.
8. 증권형 연동 시 온라인소액투자중개업자와의 역할 분담(이 프로젝트가 "광고·중개"로 보이지 않게 하는 범위).
9. 오픈소스 라이선스: AGPL/GPL 코드 참고 범위, LGPL Safe 수정 배포 조건.
10. KYC 정보 처리: 개인정보보호법, 온체인 해시 저장이 개인정보인지.

### 8.2 기술·운영 위험

- **스마트컨트랙트 버그는 되돌릴 수 없다.** 외부 감사 비용이 필요하다. OpenZeppelin `RefundEscrow`가 v5에서 빠졌으므로 환불 로직은 직접 구현·검증해야 한다.
- **참고 프로젝트의 지속성**: Gitcoin Grants Stack(2025-05 종료), Allo(종료 계획 보도), MACI(archived), Hypercerts(archived), clr.fund(2024-08 이후 정체). 외부 프로토콜에 런타임 의존하지 말고 필요한 부분은 자체 구현한다.
- **마일스톤 판정의 주관성**: "완료"를 누가 어떻게 판단할지가 분쟁의 핵심이다. 증빙 형식(산출물 해시, 저장소 커밋, 배송 추적 번호 등)을 캠페인 생성 시 고정하게 한다.
- **QF 매칭 풀 확보**: 매칭 풀을 누가 낼지 정해지지 않으면 QF는 의미가 없다.
- **사용자 경험**: 일반 국내 사용자에게 지갑·가스비를 요구하면 이탈이 크다. 하이브리드 구조(원화 결제, 서버가 대신 기록)와 완전 온체인 구조의 신뢰 차이를 사용자에게 어떻게 설명할지 정해야 한다.
- **체인 선택**: 퍼블릭 체인(이더리움 L2 등) vs 프로젝트 자체 체인(intro.md 1번 기반 시스템과 공유). 원본 검증·계약 시스템과 같은 원장을 쓸지 결정 필요.

### 8.3 다음 단계 제안

1. 변호사 자문으로 8.1의 1~6번을 먼저 정리한다(특히 기부금품법, 전자상거래법, 가상자산 수취 여부).
2. 4장 상태 머신을 기준으로 테스트넷 PoC를 만든다(OpenZeppelin v5 + Foundry 또는 Hardhat, 불변식 테스트 포함). 증권성 위험을 줄이기 위해 토큰 발행 기능은 넣지 않는다.
3. 마일스톤 승인 방식(a/b/c) 중 1개를 정한다. 초기에는 (a) 낙관적 승인 + (c) 중재자 판정 조합을 추천한다.
4. intro.md 2번(카드 결제)·4번(마켓플레이스) 조사와 결제·정산 계층을 공유하도록 맞춘다.
5. 2027년 1월(잠정) 토큰증권 제도 시행 시점에 시행령·감독규정을 다시 조사해 증권형 확장 여부를 판단한다.
