# 04. 마켓플레이스 조사 — 보안 도구·모듈, 퍼플넷 아이템, 광고, 재능기부, 서비스·실물, 당근형 중고거래

- 대상: `docs/intro.md` 4번 항목 ("마켓플레이스 - 보안 도구, 보안 모듈, 기타 모든 거래 가능한 (퍼플넷 내부에 아이탬 거래), 광고, 재능기부, 서비스 판매, 실물 판매, 당근 거래 등등")
- 조사일: 2026-12-03
- 조사 방법: 웹 검색(GitHub, Hugging Face, Google, arXiv 등)과 GitHub API(`gh api repos/...`)로 라이선스·최근 push 시각·archived 여부 확인
- 표기 규칙: 링크는 이번 조사에서 실제로 검색 결과나 페이지에서 본 것만 적었다. 원문을 직접 열지 못하고 검색 요약으로만 본 내용, 출처가 하나뿐인 내용은 "(미확인)"으로 표시했다. 법률 내용은 법률 자문이 아니며, 조문과 시행일은 국가법령정보센터 원문으로 다시 확인해야 한다.

---

## 1. 요약(추천안)

1. **"완전 탈중앙"이 아니라 "오프체인 커머스 + 온체인 정산·증명"의 하이브리드로 간다.** OpenBazaar는 P2P 노드 설치 요구, 검색 불편, 사용자 부족, 운영 자금 부족으로 문을 닫았다(2020년 9월 경고, 2021년 1월 서버 종료 발표). 같은 길을 피하려면 웹으로 바로 접속하고, 목록·검색·채팅·주문은 일반 커머스 백엔드(Medusa(MIT, 일부 Enterprise 제외) 또는 Saleor(BSD-3-Clause))에 두고, 블록체인은 **에스크로 정산, 라이선스 토큰, 평판 증명(attestation), 원본 해시 기록**에만 쓴다.
2. **에스크로 기본형은 "주문별 2-of-3 멀티시그(구매자·판매자·중재자)"로 한다.** Mobazha(OpenBazaar 코드 일부를 이어받은 프로젝트)가 Safe v1.4.1 계약을 그대로 써서 주문마다 2-of-3 Safe를 만드는 방식을 쓴다. 직접 만든 에스크로 계약을 감사하는 부담이 줄어든다. 분쟁 2심은 Kleros(arbitrable 표준) 또는 UMA Optimistic Oracle을 붙일 수 있게 인터페이스만 열어 둔다.
3. **국내 서비스라면 법정 통화 결제 + 구매안전서비스(결제대금예치)를 먼저 두고, 온체인 토큰은 "퍼플넷 내부 포인트/아이템"으로 좁게 시작한다.** 자체 토큰을 현금처럼 쓰면 선불전자지급수단(전자금융거래법), 가상자산(가상자산이용자보호법), 게임 아이템 환전 금지(게임산업법 제32조 1항 7호)에 걸릴 수 있다.
4. **보안 도구·모듈 판매는 별도 "검증 레인"을 둔다.** 판매자 신원 확인 + Sigstore(cosign/Rekor) 서명 + in-toto/SLSA 출처 증명(provenance) + 자동 정적·동적 검사 + 이중 용도(dual-use) 정책. 정보통신망법 제48조 2항은 악성프로그램을 "전달·유포"하는 행위만으로 범죄가 성립한다고 본 판례(대법원 2017도16520)가 있다. 그래서 플랫폼이 유포 경로가 되지 않도록 사전 심사가 꼭 필요하다.
5. **디지털 라이선스는 ERC-1155(종류별 수량형) + 만료형(ERC-4907은 Final, ERC-5643은 Stagnant)을 검토하고, 실제 다운로드는 서명된 단기 URL로 내준다.** 토큰은 "권리 증명"이고 파일은 오프체인 저장소에서 내려준다. Unlock Protocol(MIT, 활발)은 구독형 멤버십 NFT로 참고할 만하다.
6. **평판은 양도할 수 없는 증명(EAS attestation 또는 ERC-5192 soulbound)으로 "거래 완료 건에만" 쓰게 한다.** Sybil 공격 방어는 "거래 완료 + 에스크로 금액 가중 + 신원 확인 등급"을 조합한다. 일반성·Sybil 저항·무신뢰성을 동시에 만족할 수 없다는 trilemma 논문(arXiv 2207.09950)을 설계 전제로 삼는다.
7. **광고는 Brave 모델(기기 안에서 매칭, 사용자에게 수익 일부 배분, Privacy Pass(RFC 9578)로 노출을 익명으로 확인)을 참고**해 퍼플넷 내부 광고로 시작한다. 광고 보상을 토큰으로 줄 때는 3번의 규제를 같이 본다.
8. **당근형 중고거래는 위치를 흐리게 공개(geo-indistinguishability/planar Laplace)하고, 대면 거래도 "안전결제(에스크로) + 수령 확인 QR"로 정산한다.** 2025-12-30 국회를 통과한 전자상거래법 개정으로 C2C 중개 플랫폼에 개인판매자 신원정보 확인 의무가 생겼다. 시행령 개정안은 확인 항목을 전화번호·이메일로 줄였다(최종 조문은 확인 필요).

---

## 2. 거래 유형별 요구사항 표

| 거래 유형 | 대상 예 | 정산 방식(권장) | 인도/완료 판정 | 분쟁 해결 | 핵심 위험 | 국내 법 이슈 |
|---|---|---|---|---|---|---|
| 보안 도구(소프트웨어) | 스캐너, 탐지 룰, 플러그인 | 법정통화 PG/에스크로, 또는 스테이블코인 에스크로 | 서명된 다운로드 + 해시 일치 + N일 검수 기간 | 기술 중재자(전문가 패널) → 2심(Kleros 등) | 악성코드 섞임, 공격 도구 남용, 위장 PoC | 정보통신망법 48조, 전자상거래법(디지털 콘텐츠 청약철회) |
| 보안 모듈(라이브러리/SDK/하드웨어 모듈) | 암호 모듈, HSM 연동 SDK | 위와 같음 + 라이선스 토큰 | 라이선스 토큰 발급 = 인도 | 위와 같음 | 공급망 공격, 라이선스 무단 재배포 | 위와 같음, 수출통제(미확인, 별도 조사 필요) |
| 퍼플넷 내부 아이템 | 스킨, 권한, 크레딧 | 내부 포인트(온체인 ERC-1155 또는 오프체인 원장) | 토큰 이전 즉시 | 자동(원자적 교환) | 현금화 → 사행성, 해킹 아이템 세탁 | 게임산업법 32조(게임에 해당할 경우), 전자금융거래법(선불), 가상자산이용자보호법 |
| 광고 | 배너, 추천 슬롯 | 광고주 선불 → 노출·클릭 증명 후 정산 | 익명 노출 증명(Privacy Pass류) | 자동 + 부정 클릭 감사 | 광고 사기(봇), 개인정보 | 정보통신망법(광고성 정보), 개인정보보호법 |
| 재능기부 | 무료 멘토링, 오픈소스 기여 | 금전 없음, 평판·배지만 부여 | 수혜자 확인 서명 | 커뮤니티 신고 | 평판 조작(Sybil) | 거의 없음(유상 전환 시 서비스 판매로 바뀜) |
| 서비스 판매 | 모의해킹, 컨설팅, 개발 외주 | 마일스톤별 에스크로 | 마일스톤 산출물 승인 / 기한 지나면 자동 승인 | 중재자 → 2심 | 범위 분쟁, 불법 의뢰(무단 침투) | 전자상거래법, 정보통신망법 48조 1항(무단 침입) |
| 실물 판매(B2C) | 보안 장비, 굿즈 | PG + 구매안전서비스 | 운송장 추적 + 수령 확인 / 자동 확정 | 플랫폼 CS → 중재 | 미배송, 가품 | 전자상거래법 통신판매(중개)업, 결제대금예치 |
| 당근형 중고(C2C) | 동네 직거래 | 안전결제(에스크로) 선택형 | 대면 QR 스캔 또는 택배 수령 확인 | 중재 + 신원정보 제공 | 선입금 사기, 위치 노출 | 개정 전자상거래법(C2C 중개자 의무) |

공통 요구사항:
- 신원 단계: (0) 지갑만 → (1) 휴대폰·이메일 확인 → (2) 본인인증 → (3) 사업자 확인. 보안 도구 판매자는 (2) 이상을 요구한다.
- 모든 거래에 `order_id ↔ 온체인 tx/attestation` 매핑을 남긴다. 이 원본 검증 기록은 intro 1번 항목과 공유한다.
- 수수료·환불·청약철회 규칙을 주문 생성 시점에 해시로 고정해 둔다. 나중에 분쟁이 나면 이 해시를 증거로 쓴다.

---

## 3. 오픈소스 표

활동은 2026-12-03 기준 GitHub API의 `pushed_at`, `archived`, 별 수다.

| 이름 | 링크 | 라이선스 | 활동 | 재사용 포인트 |
|---|---|---|---|---|
| OpenBazaar (openbazaar-go) | https://github.com/OpenBazaar/openbazaar-go | MIT | **archived**, 마지막 push 2021-03, 별 989 | P2P 상점, 중재자(moderator) 기반 2-of-3 멀티시그 에스크로 개념. 실패 사례로 참고 |
| Haven (OB1 모바일 앱) | https://github.com/OpenBazaar/haven | MIT | 마지막 push 2020-08, 별 50 | 모바일 P2P 커머스 UI. 2019년 출시 후 OpenBazaar와 함께 지원 중단 |
| Mobazha | https://github.com/mobazha/mobazha | MPL-2.0 (OpenBazaar 유래 부분은 MIT) | 마지막 push 2026-09, 별 약 172, v0.3.0-rc.1, 안정판 서명 바이너리 없음 | **주문별 2-of-3 Safe(v1.4.1) 에스크로**, UTXO+EVM 결제, 호스팅/셀프호스팅/혼합. 설계 참고 1순위 |
| Particl Marketplace | https://github.com/particl/particl-market | GPL-3.0 | 마지막 push 2023-01, 별 67 | 프라이버시 지향 마켓. GPL이라 코드 재사용 시 라이선스 전염에 주의 |
| Origin Protocol (monorepo, Dshop 포함) | https://github.com/OriginProtocol/origin | MIT | **archived**, 마지막 push 2023-09 | Ethereum 기반 마켓/Dshop 구조 참고만 |
| Seaport (OpenSea) | https://github.com/ProjectOpenSea/seaport | MIT | 활발(2026-11 push), 별 2,266 | 오퍼/주문 서명(EIP-712), 조건부 교환. 퍼플넷 아이템(ERC-1155) 거래 주문서로 재사용 가능 |
| Reservoir | (공개 저장소 확인 못 함 — `reservoirprotocol` 조직에 관련 저장소가 보이지 않음) | (미확인) | NFT API·관련 서비스를 2025-10 종료한다고 2025-04 발표. 브리지(Relay)로 사업 전환 | 외부 NFT 인프라에 기대면 위험하다는 사례. **의존 비추천** |
| Medusa | https://github.com/medusajs/medusa | MIT (단, `ENTERPRISE-LICENSE.md`에 적힌 Enterprise Edition 자료는 제외) | 매우 활발(2026-12-03 push), 별 약 37.6k | 상품·주문·결제 모듈, 플러그인 구조. 온체인 결제 provider를 직접 만들어 붙이는 방식 |
| Saleor | https://github.com/saleor/saleor | BSD-3-Clause | 매우 활발(2026-12-03 push), 별 약 23.6k | GraphQL 헤드리스 커머스, 앱/웹훅 확장. 정산 서비스를 외부 앱으로 분리하기 좋음 |
| Safe Smart Account | https://github.com/safe-global (패키지 `@safe-global/safe-smart-account`) | LGPL-3.0 | 활발 | 2-of-3 멀티시그 에스크로의 실행 계층 |
| OpenZeppelin Contracts | https://github.com/OpenZeppelin/openzeppelin-contracts | MIT | 매우 활발, 별 약 27.4k | ERC-1155/721, AccessControl, 결제 분할 등 기본 부품 |
| Kleros v2 | https://github.com/kleros/kleros-v2 | MIT | 활발(2026-12-02 push) | 탈중앙 배심 중재(arbitrator) |
| Kleros Escrow v2 | https://github.com/kleros/escrow-v2 | 라이선스 표기 없음(API 결과 null) | 2026-10 push, 별 5 | Kleros 연동 에스크로 예제. 라이선스가 없어 **코드 재사용 불가, 참고만** |
| UMA protocol | https://github.com/UMAprotocol/protocol | AGPL-3.0 | 활발 | Optimistic Oracle V3(주장 → 이의 기간 → 확정). 계약을 그대로 가져오면 AGPL 의무가 생기므로 배포된 계약을 호출만 하는 방식을 권장 |
| Ethereum Attestation Service | https://github.com/ethereum-attestation-service/eas-contracts | MIT | 2026-07 push, 별 324 | 리뷰·거래 완료·신원 등급을 스키마 기반 attestation으로 기록 |
| Unlock Protocol | https://github.com/unlock-protocol/unlock | MIT | 매우 활발(2026-12-03 push) | 기간제 멤버십 NFT, 토큰 게이팅. 구독형 라이선스에 활용 |
| Tokenbound (ERC-6551 구현) | https://github.com/tokenbound/contracts | 표기 없음 | 마지막 push 2024-03 | NFT가 지갑을 갖는 구조(아이템이 하위 아이템을 소유). 라이선스가 없어 참고만 |
| Sigstore cosign | https://github.com/sigstore/cosign | Apache-2.0 | 매우 활발 | 판매 바이너리·컨테이너 서명, keyless 서명 |
| Sigstore Rekor | https://github.com/sigstore/rekor | Apache-2.0 | 매우 활발 | 투명성 로그. 서명 이력 공개 검증 |
| in-toto | https://github.com/in-toto/in-toto , https://github.com/in-toto/attestation | GitHub API가 판별 못 함(NOASSERTION) — LICENSE 파일 직접 확인 필요 | 활발 | 공급망 단계별 증명 형식 |
| SLSA | https://github.com/slsa-framework/slsa | NOASSERTION(직접 확인 필요) | 활발 | 빌드 출처(provenance) 수준 기준 |
| slsa-github-generator | https://github.com/slsa-framework/slsa-github-generator | Apache-2.0 | **archived** | GitHub Actions용 provenance 생성기. 보관 처리됐으므로 대체 수단(예: GitHub artifact attestations — 미확인) 검토 |
| Brave (brave-core) | https://github.com/brave/brave-core | MPL-2.0 | 매우 활발 | 기기 내 광고 매칭, Brave Rewards 구조 참고 |

---

## 4. 에스크로 / 분쟁 / 평판 설계

### 4.1 에스크로 방식 비교

| 방식 | 구조 | 장점 | 단점 | 퍼플넷 적용 |
|---|---|---|---|---|
| 중앙 PG 구매안전서비스 | 은행·PG가 대금 예치 | 국내 법 요건 충족, 사용자 친숙 | 탈중앙성 없음 | **실물·C2C의 기본값** |
| 2-of-3 멀티시그(구매자·판매자·중재자) | 주문별 Safe, 두 명이 서명하면 출금 | 검증된 계약 재사용(Mobazha 방식), 중재자 혼자 돈을 빼낼 수 없음 | 중재자 신뢰 필요, 가스비 | **온체인 정산의 기본값** |
| 이중 보증금(dual-deposit) | 양쪽이 보증금을 걸고, 분쟁이 나면 둘 다 잃음 | 제3자 불필요 | 디지털 재화 전용(해시로 검증), 실물에 쓰면 갈취(extortion) 공격 가능(arXiv 2110.09857) | 소액 디지털 재화에서만 실험 |
| 낙관적 확정(UMA OOv3) | 판매자가 "인도 완료"를 주장하고 보증금을 걸면, 이의 기간(기본 2시간) 안에 이의가 없을 때 확정 | 대부분 자동 확정, 이의가 있을 때만 비용 발생 | 이의 처리는 UMA DVM 투표, 최소 보증금이 있음 | 서비스 마일스톤 확정 |
| 탈중앙 배심(Kleros) | 무작위로 뽑힌 배심원이 Schelling point로 판결, 항소 가능 | 중재자 독점 해소 | 느림, 비용, "판단이 아니라 추측"이라는 비판(2026 Oxford 블로그 논쟁) | 고액·전문 분쟁의 2심 |

### 4.2 권장 상태 기계(주문 단위)

```
CREATED → FUNDED(에스크로 입금) → DELIVERED(판매자 인도 주장 + 증거 해시)
   → [검수 기간 T] → RELEASED(구매자 확인 또는 T 만료 자동 확정)
   → 또는 DISPUTED → MEDIATED(1심: 플랫폼 중재자, 2-of-3의 세 번째 키)
        → APPEALED(2심: Kleros 또는 UMA, 선택) → RESOLVED(분할 지급 비율)
CANCELLED / REFUNDED (FUNDED 전 취소, 판매자 미인도 타임아웃)
```

- 검수 기간 T: 디지털 7일, 실물은 배송 완료 후 3~7일, 서비스는 마일스톤마다 따로 정한다(값은 정책 결정 사항).
- 증거 저장: 원본은 오프체인 저장소에 두고 해시만 온체인에 기록한다(intro 1번 원본 검증 시스템과 공유).
- 판결 결과: 0~100% 분할 지급(전부 승/패만 두지 않는다).
- 중재자 키는 HSM에 두고, 중재 결정마다 사유 해시를 attestation으로 남긴다.

### 4.3 실물 인도 확인

- 택배: 운송장 번호를 주문에 묶고, 배송 완료 이벤트는 오라클(플랫폼 서버 서명)이 기록한다. 배송 완료 후 T일이 지나면 자동 확정.
- 대면(당근형): 구매자 앱이 1회용 QR(주문ID + nonce + 만료시각에 판매자 서명)을 스캔하면 RELEASED. 오프라인일 때는 나중에 동기화한다.
- 실물은 암호학으로 검증할 수 없다(arXiv 1806.08379도 디지털 재화로 한정). 결국 사람 중재가 남는다는 점을 설계 전제로 둔다.

### 4.4 평판

- 기록 단위: "완료된 주문"에만 리뷰 attestation을 허용한다(EAS 스키마 예: `orderId, role, rating, escrowAmountBucket, reviewHash`).
- 양도 불가: 판매자 등급 배지는 ERC-5192(Minimal Soulbound, Final) 또는 EAS의 revocable attestation으로 만든다. 개념 배경은 Weyl·Ohlhaver·Buterin의 "Decentralized Society: Finding Web3's Soul"(SSRN 4105763).
- Sybil 저항: (1) 리뷰 가중치 = f(에스크로 금액, 상대방 신원 단계, 상대방 계정 나이), (2) 같은 쌍끼리 반복 거래하면 가중치를 감쇠(MeritRank의 decay 아이디어, arXiv 2207.09950), (3) 신원 단계 2 이상만 공개 랭킹에 포함한다.
- 프라이버시: 온체인에는 해시와 버킷 금액만 올리고, 리뷰 본문은 오프체인에 둔다(개인정보 삭제 요구에 대응하기 위해서).
- 리뷰 스팸 탐지: 6장의 모델을 오프체인 필터로 쓰고, 탐지되면 attestation을 철회(revoke)한다.

---

## 5. 보안 도구 판매 특화 사항(서명·공급망·악용 방지)

### 5.1 서명과 공급망 무결성 파이프라인

1. 판매자는 소스 또는 빌드 산출물을 업로드한다. 가능하면 공개 CI에서 빌드하게 한다.
2. **in-toto attestation(statement + predicate)** 으로 빌드 단계를 기록한다. SLSA는 provenance 내용을 정의하고 in-toto 형식을 권장한다(필수는 아님).
3. **cosign**으로 서명한다(OIDC 기반 keyless 서명은 Fulcio 인증서 사용). 서명 기록은 **Rekor** 투명성 로그에 올라간다.
4. 플랫폼은 검증(`cosign verify-attestation`)을 통과해야만 판매 목록에 올린다. 검증 결과 요약 해시를 온체인 attestation으로 기록해 구매자가 직접 다시 검증할 수 있게 한다.
5. 업데이트할 때마다 1~4를 반복한다. 서명 주체가 바뀌면 구매자에게 경고를 띄운다.
6. SBOM을 첨부하게 하고, 알려진 취약 의존성을 검사한다.

### 5.2 라이선스 토큰과 다운로드

- 라이선스 = ERC-1155의 `id`(상품×에디션)이고, 수량은 좌석(seat) 수다. 기간제가 필요하면 ERC-4907(Final, user + expires) 패턴이나 Unlock Protocol의 기간제 키를 쓴다. ERC-5643은 Stagnant라서 표준으로 의존하지 않는다.
- 양도 정책: 기업 라이선스는 양도 불가(soulbound)를 기본으로 하고, 재판매를 허용하는 상품만 Seaport 주문으로 2차 거래를 열어 준다.
- 다운로드: 지갑 서명으로 토큰 보유를 증명하면, 서버가 짧게 유효한 서명 URL을 발급한다. Lit Protocol 같은 탈중앙 키 관리는 SDK 세대(V1/Naga → Chipotle)가 바뀌는 중이라 API가 불안정하다. 초기에는 서버 발급 방식을 권장한다.
- 워터마크: 구매자별로 바이너리 메타데이터에 라이선스 ID를 넣어 유출 경로를 추적한다.

### 5.3 악용·악성코드 위험과 심사

- 실제 위협 사례: GitHub CVE PoC 47,285개 저장소 중 899개가 악성이었다(arXiv 2210.08374, "Beyond the Surface"). 가짜 PoC 의존성으로 악성코드를 퍼뜨린 캠페인(ChocoPoC, MUT-1244 — 검색 요약 기준, 1차 출처 미확인)도 있다. **보안 연구자를 노리는 트로이 목마형 도구**가 이 마켓의 주된 위협이다.
- 정책 기준선: GitHub Acceptable Use Policy는 이중 용도(dual-use) 연구 콘텐츠를 허용하되, 진행 중인 불법 공격·악성코드 캠페인에 직접 쓰이는 "활성 악성코드"는 금지한다(https://docs.github.com/en/site-policy/acceptable-use-policies/github-active-malware-or-exploits). 퍼플넷 정책도 이 구분을 따른다.
- 심사 단계:
  1. 판매자 신원 단계 2 이상, 공격성 도구는 단계 3(사업자)과 이용 목적 서약을 요구한다.
  2. 자동 검사: 다중 백신 엔진, YARA, 정적 분석(EMBER 특징 기반 분류기는 6장 참고), 샌드박스 동적 실행. 네트워크 비콘·자격증명 탈취 행위를 검출한다.
  3. 카테고리 분리: 방어 도구 / 탐지 룰 / 점검·진단 도구 / 공격 시뮬레이션(제한 판매: 구매자도 신원 확인 + 사용 범위 서약).
  4. 사후 대응: 신고되면 판매를 즉시 중지하고, 해당 해시를 차단 목록 attestation으로 공개하며, 구매자에게 통지한다. 에스크로 미정산분은 동결한다.
- 법적 위험: 정보통신망법 제48조 2항(정당한 사유 없는 악성프로그램 전달·유포 금지, 제70조의2에 따라 7년 이하 징역 또는 7천만 원 이하 벌금). 판례는 실제 피해가 없어도 전달·유포만으로 범죄가 성립한다고 보고(대법원 2017도16520), 하급심은 "유통" 행위도 유포에 포함된다고 봤다(의정부지법 2017노309). 플랫폼이 공범이나 방조범으로 엮이지 않으려면 심사 기록을 남기는 것이 핵심이다. "정당한 사유"의 범위(보안 연구·진단 목적)를 판단한 기준은 이번 조사에서 찾지 못했다 → 법률 자문 필요.

---

## 6. Hugging Face 모델·데이터셋

아래는 검색 결과나 HF 페이지에서 실제로 본 ID만 적었다. 성능 수치는 모두 작성자 자체 보고이고, 라이선스는 각 카드에서 다시 확인해야 한다.

| 용도 | ID | 종류 | 메모 |
|---|---|---|---|
| 사기/기만 텍스트 분류 | `difraud/difraud` (미러 `redasers/difraud`) | 데이터셋 | 7개 도메인 이진 기만 탐지, 가짜 채용공고·피싱 포함, 약 9.6만 샘플 |
| 사기 유형 다중분류 | `Shade63/scam-classification-multiclass` | 데이터셋 | 약 1.4만 건, 인도 맥락 SMS/이메일, 5개 범주 |
| 스캠/스팸 | `FredZhang7/all-scam-spam` | 데이터셋 | 라벨 체계 미확인 |
| 한국어 스미싱 범주 | `kimps005/sms-category-model` | 모델 | klue/bert-base 기반 7개 범주, 실제 탐지율은 검증되지 않았다고 카드에 명시 |
| 한국어 도박 스팸 | `yomilimi/gamblingspam-koRoberta2` | 모델 | klue/roberta-base 기반(config로 확인) |
| 한국어 SMS 스팸 | `blockenters/sms-spam-classifier` | 모델 | 구조 미확인 |
| 한국어 프롬프트 인젝션 | `kor-prompt-injection-detection/KLUE_roBERTa_based_model` | 모델 | 상품 설명에 숨긴 LLM 공격을 거를 때 참고 |
| 가짜 리뷰(영문) | `omkarwaikar/cad-reviews` | 모델 | RoBERTa-base, Ott 호텔 리뷰 코퍼스, 카드에 "운영용 부적합" 명시 |
| 가짜 리뷰(영문) | `Sarwar242/autotrain-fake-reviews-labelling-37433101195` | 모델 | DeBERTa-v2 AutoTrain, 지표 없음 |
| 리뷰·상품 메타 | `McAuley-Lab/Amazon-Reviews-2023` | 데이터셋 | 5.7억 리뷰 + 상품 메타. 범주 분류·추천 사전학습용. 스크립트 로딩 방식이 최신 `datasets`에서 실패할 수 있음 |
| 악성 PE 분류 | `dev9269/ember-malware-rf`, `dev9269/malware-detector-rf` | 모델 | EMBER 특징 벡터 기반 RandomForest(원시 바이트 아님) |
| 악성 PE 분류 | `petarpepi/MalwareNet` | 모델 | EMBER2024(2,568차원) 특징 기반, 패킹·난독화에 약하다고 명시 |
| 한국어 검색 임베딩 | `nlpai-lab/KURE-v1`, `nlpai-lab/KoE5` | 모델 | 상품 검색·유사 매물 추천 후보. 상품 검색 벤치마크는 아님 |
| 한국어 검색 임베딩 | `upskyy/e5-base-korean`, `upskyy/e5-large-korean` | 모델 | multilingual-e5를 KorSTS/KorNLI로 튜닝 |
| 한국어 검색 임베딩 | `dragonkue/multilingual-e5-small-ko-v2` | 모델 | 소형, 검색 쌍으로 튜닝(검색 요약 기준, 페이지 미확인) |

적용 제안:
- 매물 분류·금지품 탐지: KURE/KoE5 임베딩 + 소량 라벨로 분류기 학습. 금지 카테고리(무기, 개인정보, 악성코드 판매 등)는 규칙과 모델을 병행한다.
- 사기 매물·채팅 탐지: `klue/roberta-base`를 퍼플넷 자체 데이터로 미세조정한다. 공개 한국어 스미싱 데이터셋은 NAACL 2025 산업 트랙 논문 기준 "요청 시 제공"이라 바로 받을 수 없다.
- 리뷰 스팸: 공개 모델은 영어·호텔 도메인이라 그대로 쓰기 어렵다. 거래 그래프 특징(같은 쌍 반복, 계정 나이)이 더 유효할 가능성이 크다.
- 보안 도구 업로드 검사: EMBER 기반 모델은 보조 신호로만 쓰고, 판정은 다중 엔진과 샌드박스로 한다.

---

## 7. 한국 법·규제(출처)

> 법률 자문이 아님. 조문 번호와 시행일은 국가법령정보센터(law.go.kr) 원문으로 다시 확인할 것.

### 7.1 전자상거래법 — 통신판매중개자 의무, C2C

- 2025-12-30 국회 본회의 통과: 해외사업자 국내대리인 지정 의무화, 동의의결 제도 도입, C2C 중개 통신판매중개업자의 의무·책임 조항 신설(개인판매자 신원정보 확인). 시행은 공포 후 6개월(국내대리인 조항은 1년)로 보도됨.
  - 출처: 서울시 경제분야 누리집 https://news.seoul.go.kr/economy/archives/571466 , 법률신문 https://www.lawtimes.co.kr/news/articleView.html?idxno=214698
- 시행령·시행규칙 개정안 입법예고(2026-03-11 ~ 04-20): 개인판매자 신원정보 확인 범위를 **전화번호·이메일**로 축소. 반복 위반 시 과징금 가중(1회 반복 50% ~ 4회 반복 100%).
  - 출처: 김·장 뉴스레터 https://shinkim.com/kor/media/newsletter/3276 , 아시아경제 https://view.asiae.co.kr/article/2026071410365463000 (시행령 통과 보도 — 최종 조문 미확인)
- C2C 개정 배경: https://v.daum.net/v/20250829050237471 , https://www.etoday.co.kr/news/view/2500701
- KISA 자료: 2025년 전자거래 분쟁 중 개인 간 거래 비중 62.4%(https://byline.network/2026/06/29-529/ , 검색 요약 기준).
- **퍼플넷 영향**: 플랫폼은 통신판매중개자로서 (1) 개인판매자 신원정보 확인·보관, (2) 분쟁조정기구 요청 시 정보 제공, (3) "중개자이며 당사자가 아님" 고지 의무를 진다. 탈중앙 구조라도 운영 주체가 있으면 이 의무를 피할 수 없다.

### 7.2 결제대금예치(구매안전서비스)

- 선지급식 통신판매에서는 소비자가 결제대금예치, 소비자피해보상보험, 채무지급보증, 공제조합 중 하나를 고를 수 있게 해야 한다(제24조 관련 안내). 신용카드 결제와 온라인 전송 재화 등은 예외로 소개됨(비공식 정리 — 원문 확인 필요).
  - 출처: 찾기쉬운 생활법령 https://www.easylaw.go.kr/CSA/template/hwp/csm/659/7-1-1-7/parsed/content.view.html , 실무 정리 https://thecheck.co.kr/online-store-escrow-consumer-protection/
  - 개정법(제21312호, 시행 2026-07-21)이 있다고 위키문헌에 나와 조문 번호가 바뀌었을 수 있다: https://ko.wikisource.org/wiki/%EC%A0%84%EC%9E%90%EC%83%81%EA%B1%B0%EB%9E%98_%EB%93%B1%EC%97%90%EC%84%9C%EC%9D%98_%EC%86%8C%EB%B9%84%EC%9E%90%EB%B3%B4%ED%98%B8%EC%97%90_%EA%B4%80%ED%95%9C_%EB%B2%95%EB%A5%A0_(%EC%A0%9C21312%ED%98%B8)
- **열린 질문**: 스마트계약 에스크로가 법이 말하는 "결제대금예치"(은행 등 제3자 예치)로 인정되는가? 인정되지 않는다고 보고 PG·은행 에스크로를 함께 두는 것이 안전하다.

### 7.3 전자금융거래법 — 선불전자지급수단

- 개정 전자금융거래법(2023-09-14 공포, 2024-09-15 시행): 선불업 등록 면제 기준이 "발행잔액 30억 원 이하"에서 "발행잔액 **및** 연간 총발행액이 일정 금액 미만"으로 바뀜. 입법예고안은 발행잔액 30억 원, 연간 총발행액 500억 원.
  - 출처: 금융위원회 보도자료 https://www.fsc.go.kr/no010101/82339
- **퍼플넷 영향**: 현금으로 충전해서 여러 판매자의 상품을 살 수 있는 내부 포인트나 토큰은 선불전자지급수단에 해당할 수 있다. 쓸 수 있는 범위가 "플랫폼 자체 서비스"로 한정되는지, 아니면 제3자 판매자 상품까지인지가 쟁점이다(마켓은 후자이므로 위험이 높다). 결제·정산 대행 자체도 전자지급결제대행(PG)업 등록 문제가 생긴다 → intro 2번(PG 없는 직접 카드결제) 조사와 같이 검토.

### 7.4 가상자산이용자보호법

- 가상자산 = 경제적 가치가 있고 전자적으로 거래·이전되는 전자적 증표. **제외 대상**: 게임산업법상 게임머니·게임아이템, 전자금융거래법상 선불전자지급수단·전자화폐, 전자등록주식, CBDC, 그리고 시행령에서 추가된 예금토큰과 NFT.
  - 출처: 뉴시스 https://www.newsis.com/view/NISX20231208_0002551985 , 금융위 https://www.fsc.go.kr/no010101/82530
- NFT 가이드라인(2024-06): 수집·권리 증명 목적의 NFT는 가상자산이 아닐 가능성이 높다. 하지만 **대량 발행되어 서로 대체 가능한 경우, 분할 거래가 가능한 경우, 재화·서비스의 지급수단으로 쓰이는 경우, 시세차익 목적으로 주로 거래되는 경우**에는 가상자산에 해당할 수 있다. 검토 순서는 자본시장법상 증권 → 가상자산.
  - 출처: 찾기쉬운 생활법령 https://www.easylaw.go.kr/CSP/CsmMain.laf?csmSeq=3020
- **퍼플넷 영향**: ERC-1155로 같은 아이템을 대량 발행하고 외부 거래소에서 사고팔게 하면 가상자산으로 볼 여지가 있다. 라이선스 토큰은 "권리 증명용" + 양도 제한으로 설계하고, 내부 화폐 토큰은 외부 유통을 막는다.

### 7.5 정보통신망법 — 악성프로그램

- 제48조 2항: 정당한 사유 없이 정보통신시스템, 데이터, 프로그램 등을 훼손·멸실·변경·위조하거나 운용을 방해할 수 있는 프로그램의 전달·유포를 금지한다. 처벌은 제70조의2(7년 이하 징역 또는 7천만 원 이하 벌금).
  - 출처: 판례 https://law.go.kr/LSW/precInfoP.do?precSeq=225803 , 법률신문 https://www.lawtimes.co.kr/news/articleView.html?idxno=157994 , 하급심 정리 https://www.nepla.ai/case/의정부지법/2017노309
- 광고 SDK가 악성프로그램인지 다툰 사례도 있다. 광고 모듈을 배포할 때도 같은 위험이 있다(5.3, 8장 참고).

### 7.6 게임산업법 — 아이템 환전

- 제32조 1항 7호: 게임머니 등 게임으로 얻은 유·무형 결과물의 환전, 환전 알선, 재매입을 업으로 하는 행위를 금지한다(5년 이하 징역 또는 5천만 원 이하 벌금). 헌법재판소는 2022년 전원일치로 합헌 결정했다. P2E 게임 등급분류 거부 처분은 2023-01 서울행정법원에서 적법하다고 판결됐다(NFT 보상 = 사행성 경품).
  - 출처: 법률신문 https://www.lawtimes.co.kr/news/articleView.html?idxno=184601 , 경향신문 https://www.khan.co.kr/article/202202281317001 , ZDNet https://zdnet.co.kr/view/?no=20230116112449
- **퍼플넷 영향**: 퍼플넷이 "게임물"로 분류될 여지가 있는 기능(점수, 경쟁, 보상 획득 등)을 갖고 그 결과물을 현금화할 수 있게 하면 직접 위험이 생긴다. 내부 아이템 거래는 (a) 게임성 요소와 분리하거나, (b) 현금화 경로를 차단해야 한다(관련 기사가 2021~2023년이라 이후 법 개정 여부는 미확인).

---

## 8. 광고(BAT 모델·광고 사기)

- Brave 모델: 기기 안에서 관심사를 추론하고 매칭한다(모델은 오프라인에서 학습해 브라우저로 배포). 광고주와 퍼블리셔는 개인정보를 받지 않는다. 사용자는 광고 수익의 최대 70%를 BAT로 받는다.
  - 출처: https://brave.com/blog/intro-to-brave-ads/ , https://basicattentiontoken.org/token/
- 노출 확인: Privacy Pass(RFC 9578, 2024-06, Brave가 공저자로 참여). VOPRF 방식(비공개 검증)과 blind RSA 방식(공개 검증) 두 가지가 있다. Brave Rewards가 이를 사용한다는 연구 글과, 후속 연구인 Boomerang 프로토콜이 있다.
  - 출처: https://datatracker.ietf.org/doc/rfc9578/ , https://brave.com/blog/boomerang-protocol/
- 퍼플넷 적용안:
  1. 광고 슬롯은 퍼플넷 앱/웹 내부로 한정하고, 관심사 매칭은 클라이언트 쪽에서 한다.
  2. 노출·클릭이 일어나면 클라이언트가 익명 토큰(Privacy Pass)을 서버에 제출해 집계한다. 개별 사용자를 추적하지 않는다.
  3. 광고 사기 방어: 토큰 발급에 신원 단계·기기 증명(attestation)을 연동하고, 계정당 시간당 상한을 둔다. 이상치 탐지(같은 IP 대역·같은 기기에서 오는 비정상 클릭) 결과로 정산을 보류한다.
  4. 정산: 광고주 선불 → 주기 정산 → 퍼블리셔(판매자)와 사용자에게 분배. 보상을 토큰으로 주면 7.3, 7.4 검토가 필요하다. 초기에는 플랫폼 포인트(사용처 제한) 또는 거래 수수료 할인으로 주는 것을 권장한다.
  5. 광고 SDK는 최소 권한으로 만들고 동작을 공개한다(7.5의 광고 SDK 판례 위험).

---

## 9. 퍼플넷 아이템(ERC-1155, ERC-6551)

- ERC-1155: 한 계약에서 대체·비대체 아이템을 함께 관리하고 일괄 전송할 수 있다(OpenZeppelin 구현). 아이템 종류 ID 체계는 `카테고리(8bit) | 시리즈 | 에디션`처럼 정한다.
- ERC-6551(Token Bound Accounts): NFT마다 계정을 붙인다(create2로 주소가 결정되고, ERC-1271 서명 검증 필요). 공식 EIP 페이지 상태는 Review. 예: "보안 장비 키트" NFT가 하위 모듈 라이선스를 소유하게 만들 수 있다. 다만 구현(tokenbound/contracts)이 2024년 이후 정체돼 있고 라이선스가 표기되지 않았다 → **초기 범위에서는 제외**.
  - 출처: https://eips.ethereum.org/EIPS/eip-6551
- 거래: Seaport 주문(EIP-712 서명)을 오프체인 주문서에 보관하고, 체결만 온체인에서 한다. 로열티·수수료는 consideration 항목으로 넣는다.
- 경제 설계 원칙: (1) 아이템 발행량과 소각처(sink)를 공개한다, (2) 외부 거래소 유통을 막기 위해 transfer hook에 화이트리스트를 둘지 검토한다, (3) 현금 환전 경로는 7.6 결론이 나기 전까지 열지 않는다.

---

## 10. 당근형 중고거래 — 위치 프라이버시·안전거래

- 동네 인증: GPS 원좌표는 서버에 저장하지 않는다. 행정동 수준의 셀(H3 같은 격자 — 미확인, 별도 검토)만 저장하고 인증 시각을 함께 기록한다.
- 매물 위치 공개: geo-indistinguishability(Andrés 등, arXiv 1212.1984)의 planar Laplace 노이즈로 위치를 흐린다. 인구 밀도가 낮은 지역은 노이즈 반경을 키운다(arXiv 1503.00756의 elastic metric이 지적한 "균일 보호의 한계").
- 만날 장소: 약속 장소 추천은 공공장소 목록(지구대·주민센터 근처 등)에서만 고른다.
- 안전결제: 선택형 에스크로(PG 구매안전 또는 2-of-3 온체인) → 대면 QR 수령 확인 → 즉시 정산. 선입금을 요구하는 외부 링크·계좌번호는 채팅에서 자동 경고한다(6장 모델).
- 신원정보: 개정 전자상거래법에 맞춰 개인판매자의 전화번호와 이메일을 확인·보관하고, 분쟁조정기구가 요청하면 제공한다. 온체인에는 신원정보를 절대 올리지 않는다.

---

## 11. 논문·참고 문헌

| 주제 | 문헌 | 링크 | 핵심 |
|---|---|---|---|
| 탈중앙 마켓 실패 분석 | Arps & Christin, "Open Market or Ghost Town? The Curious Case of OpenBazaar", FC 2020 | https://www.andrew.cmu.edu/user/nicolasc/publications/Arps-FC20.pdf | 14개월 관측 결과 거래가 미미했음. 별도 소프트웨어 설치 요구와 검색 불편이 원인 |
| 탈중앙 마켓 과제 | van IJzendoorn, "The challenge of decentralized marketplaces" | https://arxiv.org/abs/1703.05713 | 대부분의 평판 시스템이 Sybil 공격에 무방비 |
| 디지털 재화 에스크로 | Asgaonkar & Krishnamachari, 이중 보증금 에스크로 | https://arxiv.org/abs/1806.08379 | 정직이 유일한 SPE. 해시로 검증되는 디지털 재화에만 적용 |
| 실물 에스크로 | "An Incentive-Compatible Smart Contract for Decentralized Commerce" | https://arxiv.org/pdf/2008.10326 | 중재자가 정직한 쪽으로 편향돼야 정직 전략이 유지됨 |
| 에스크로 비판 | Goharshady, "Irrationality, Extortion, or Trusted Third-parties" | https://arxiv.org/abs/2110.09857 | 제3자 없는 에스크로는 갈취 공격에 취약함 |
| 탈중앙 중재 | Lesaege, Ast, George, Kleros 백서(장문) | https://kleros.io/whitepaper_long_en.pdf | 무작위 배심 + Schelling point + 항소 |
| 탈중앙 사법 리뷰 | Frontiers in Blockchain 2023 | https://www.frontiersin.org/journals/blockchain/articles/10.3389/fbloc.2023.1204090/pdf | 비판과 반론 정리 |
| 평판 trilemma | Nasrulin, Ishmaev, Pouwelse, MeritRank | https://arxiv.org/html/2207.09950 | 일반성·Sybil 저항·무신뢰성은 동시에 만족할 수 없음 |
| 프라이버시 평판 서베이 | Hasan & Brunie, ACM CSUR | https://perso.liris.cnrs.fr/omar.hasan/publications/hasan_2023_acm.pdf | 44개 시스템 분석 |
| 신뢰관리 SoK | arXiv 2602.07572 (2026-02) | https://www.arxiv.org/pdf/2602.07572 | 자격증명 기반 신뢰관리 체계화(내용 미확인) |
| SBT | Weyl, Ohlhaver, Buterin, "Decentralized Society" | https://papers.ssrn.com/abstract=4105763 | 양도 불가 토큰으로 평판·자격 표현 |
| 위치 프라이버시 | Andrés 외, Geo-Indistinguishability | https://arxiv.org/abs/1212.1984v1 | planar Laplace 메커니즘 |
| 위치 프라이버시 확장 | Chatzikokolakis 외, elastic metrics | https://arxiv.org/pdf/1503.00756 | 밀도에 따른 보호 수준 조정 |
| 악성 PoC 측정 | "Beyond the Surface" | https://arxiv.org/pdf/2210.08374v2.pdf | PoC 저장소 4.7만 개 중 899개 악성 |
| 악성 PE 벤치마크 | EMBER | https://arxiv.org/abs/1804.04637v2 | 정적 특징 기반 PE 악성 분류 |
| 사기 탐지 벤치 | DetoxBench | https://arxiv.org/pdf/2409.06072 | LLM 기반 다중 사기·남용 탐지 |
| 한국어 피싱 데이터 | NAACL 2025 Industry | https://preview.aclanthology.org/vol-to-evt/2025.naacl-industry.18.pdf | 대규모 한국어 피싱 데이터셋(요청 시 제공) |
| 익명 토큰 | RFC 9578 Privacy Pass Issuance | https://datatracker.ietf.org/doc/rfc9578/ | 광고 노출 익명 증명 |

기타 참고(표준·문서):
- UMA OOv3 보증금·이의 기간: https://docs.uma.xyz/developers/setting-custom-bond-and-liveness-parameters , https://docs.uma.xyz/developers/optimistic-oracle-v3
- ERC-5192 https://eips.ethereum.org/EIPS/eip-5192 , ERC-4907 https://eips.ethereum.org/EIPS/eip-4907 , ERC-5643 https://eips.ethereum.org/EIPS/eip-5643
- Sigstore 개요 https://docs.sigstore.dev/about/ , SLSA·in-toto 관계 https://blogs.eclipse.org/post/mika%C3%ABl-barbero/understanding-software-provenance-attestation-roles-slsa-and-toto
- EAS https://ethereum.org/developers/tools/ethereum-attestation-service-eas/
- OpenBazaar 종료: https://decrypt.co/43028/decentralized-marketplace-openbazaar-to-close-unless-community-donates , https://en.wikipedia.org/wiki/OpenBazaar , OB1 공지 https://medium.com/@therealopenbazaar/openbazaar-needs-your-support-75fe7e117ad1 , 공동창업자 인터뷰(CoinDesk, 검색 결과로만 확인하고 본문은 못 열었음) https://www.coindesk.com/openbazaar-co-founder-explains-why-web-3s-answer-to-ebay-folded-its-tents
  - Wikipedia 검색 요약에 "2026-11-24 OpenBazaar 복귀 및 Rust 포크 발표"라는 문구가 있었으나 다른 출처로 확인하지 못함 (미확인)
- Reservoir 종료: https://crypto.news/reservoir-infra-provider-for-coinbase-and-metamask-shuts-down-nft-services/ (종료일 10/15와 10/8로 보도가 엇갈림)
- Haven: https://medium.com/openbazaarproject/haven-has-landed-download-now-for-ios-and-android-33ba548430b8
- Kleros 제품 문서: https://docs.kleros.io/products

---

## 12. 위험·열린 질문

### 위험

1. **규제 중첩**: 한 토큰이 동시에 선불전자지급수단, 가상자산, 게임 아이템으로 해석될 수 있다. 토큰을 설계하기 전에 법률 검토를 받는 것이 선행 조건이다.
2. **플랫폼 책임**: 보안 도구 마켓은 악성프로그램 "유포 경로"가 될 위험이 있다(정보통신망법 48조 2항, 결과가 없어도 성립). 심사를 소홀히 하면 형사 위험으로 이어진다.
3. **트로이 목마 도구**: 구매자(보안 실무자)를 노리는 공급망 공격. 서명·출처 증명이 없으면 플랫폼 신뢰가 한 번에 무너진다.
4. **수요 부족(OpenBazaar의 교훈)**: 탈중앙 자체는 사용자에게 가치가 아니다. 설치 없이 웹으로 쓸 수 있어야 하고, 검색과 결제가 편해야 한다.
5. **외부 인프라 의존**: Reservoir 사례처럼 NFT 인프라 제공자가 갑자기 서비스를 종료할 수 있다. 핵심 경로는 자체 호스팅하거나 표준 계약(Safe, OZ)만 사용한다.
6. **라이선스 전염**: Particl(GPL-3.0), UMA protocol(AGPL-3.0)의 코드를 직접 포함하면 오픈소스 라이선스 정책과 충돌할 수 있다. 표에 라이선스 표기가 없는 저장소(kleros/escrow-v2, tokenbound/contracts)는 재사용할 수 없다.
7. **중재 비용과 속도**: Kleros나 UMA 2심은 소액 C2C에 비해 비싸고 느리다. 소액 분쟁은 플랫폼 1심으로 끝내는 구조가 현실적이다.
8. **개인정보와 불변성**: 리뷰나 신원 정보를 온체인에 올리면 삭제 요구에 대응할 수 없다. 해시와 철회 가능한 attestation만 사용한다.
9. **slsa-github-generator 보관 처리**: 빌드 provenance 도구의 대안을 확정해야 한다.

### 열린 질문(결정 필요)

1. 퍼플넷이 게임물에 해당할 여지가 있는가? 내부 아이템을 현금이나 토큰으로 바꾸는 것을 허용할 것인가?
2. 정산 통화: 원화(PG/은행 에스크로)만 쓸 것인가, 원화 스테이블코인이나 자체 포인트를 병행할 것인가? 어느 체인(퍼블릭 L2 vs 허가형)에서 할 것인가? → intro 1·2번 조사와 정합성 맞추기.
3. 스마트계약 에스크로를 전자상거래법상 구매안전서비스로 인정받을 수 있는가(규제 샌드박스 신청 여부)?
4. 보안 도구 "공격 시뮬레이션" 카테고리를 열 것인가? 연다면 구매자 자격(사업자, 자격증 등)과 사용 범위 서약을 어떻게 강제할 것인가? 정보통신망법상 "정당한 사유" 범위는 법률 자문이 필요하다.
5. 수출통제 대상 암호·침투 도구 판매 여부(이번 조사 범위 밖, 미확인).
6. 1심 중재자는 누가 맡는가(플랫폼 직원 / 인증된 커뮤니티 중재인 풀)? 중재 수수료는 어떻게 할 것인가?
7. 평판의 이식성: 퍼플넷 평판 attestation을 외부에서도 읽을 수 있게 공개 스키마로 할 것인가?
8. 광고 보상의 형태(포인트, 수수료 할인, 토큰) 결정.
9. 위치 셀 해상도와 노이즈 파라미터(ε) 결정, 지역 밀도에 따른 적응형 적용 여부.
10. 한국어 사기·스팸 학습 데이터 확보 방안(자체 신고 데이터 라벨링, 공개 데이터 요청).
