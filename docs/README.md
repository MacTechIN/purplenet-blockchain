# docs 목차

블록체인 기반 원본 검증·계약·결제·펀딩·마켓플레이스 오픈소스 프로젝트의 기획과 조사 문서다. 작성일은 2026-12-03이다.

## 읽는 순서

1. [`intro.md`](intro.md): 프로젝트 설명(원문)
2. [`architecture.md`](architecture.md): 통합 아키텍처 초안, 설계 원칙, intro 항목별 매핑, 저장소 구조
3. [`roadmap.md`](roadmap.md): 단계(M0~M6, 연구·법률 트랙)와 오케스트레이션(의존 관계, 병렬화, 에이전트 역할)
4. [`decisions-and-open-questions.md`](decisions-and-open-questions.md): 착수 전에 정할 것, 변호사 확인 목록, 미확인 사항
5. [`purplenet-context.md`](purplenet-context.md): 운영사 (주)퍼플넷의 서비스와 이 프로젝트의 연결
6. [`adr/`](adr/): 결정 기록(0001 단독 운영, 0002 원화 과금, 0003 보안 블록 보류, 0004 Apache-2.0)

## 조사 문서 (`research/`)

| 파일 | intro 항목 | 핵심 결론 |
|---|---|---|
| [`01-core-platform.md`](research/01-core-platform.md) | 1. 원본 검증·계약·견적·IoT·보안 블록 과금 | 오프체인 원본과 머클 앵커링. Besu(퍼플넷 단독 운영)와 OpenTimestamps 체크포인트(필수). EAS·VC 2.0·EIP-712 |
| [`02-direct-card-payment.md`](research/02-direct-card-payment.md) | 2. PG 없는 카드 결제 | 합법 경로는 판매자 직가맹+VAN뿐이다. 플랫폼이 대금을 다루면 PG가 된다. PAN은 다루지 않고 결제 어댑터와 체인 증빙으로 간다 |
| [`03-crowdfunding.md`](research/03-crowdfunding.md) | 3. 크라우드 펀딩 | 비증권 후원형, All-or-Nothing 에스크로와 마일스톤. 증권형은 2027 토큰증권 제도 이후 |
| [`04-marketplace.md`](research/04-marketplace.md) | 4. 마켓플레이스 | 하이브리드(커머스 백엔드와 온체인 정산). 주문별 Safe 2-of-3 에스크로. 보안 도구 검증 레인 |
| [`05-p2p-nat-routing.md`](research/05-p2p-nat-routing.md) | 5. 로컬 IP 노드의 라우팅 | 발견과 NAT 통과가 핵심이다. libp2p hole punching 성공률 70%, 병목은 릴레이 공급. 실험 계획 E0~E7 |
| [`07-nat-friendly-chains.md`](research/07-nat-friendly-chains.md) | 5. 보충: NAT 친화 체인 | 공인 노드가 전혀 필요 없는 체인은 없다. libp2p 체인 대부분이 hole punching을 끈다. 추천은 Besu + 오버레이(Nebula/Headscale, VPS 1~2대) |
| [`08-overlay-test-results.md`](research/08-overlay-test-results.md) | 5. 보충: A·B안 시험 결과 | 두 안 모두 NAT 뒤 4대로 합의 성공(E-1). B는 실제 기기(외부망 포함)로 54분 검증. 시뮬레이션 Linux NAT에서는 둘 다 중계 경유 → A는 릴레이 VPS 2대가 필수. A 실제 시험은 VPS 준비 후 |
| [`06-security-ai-tooling.md`](research/06-security-ai-tooling.md) | 공통 | Foundry·Slither·Medusa·Halmos, HF 데이터셋, LLM 감사 논문, 키 관리, 라이선스·CI |

## 자료를 읽을 때 주의할 점

- 각 문서는 웹·GitHub·Hugging Face·논문 검색으로 만들었다. 저장소의 라이선스, 별 수, 최근 활동은 2026-12-03에 GitHub와 HF API로 조회한 값이다.
- **"(미확인)"** 은 출처를 직접 확인하지 못한 항목이다. 법령 해석은 법률 자문이 아니며, **[변호사 확인] / [법률검토]** 표시 항목은 실서비스 전에 반드시 검토받는다.
- 법령, 규제, 오픈소스 상태는 빠르게 바뀐다(예: 2026-12-17 개정 전자금융거래법 시행, 2027-01 토큰증권 제도 시행 예정). 구현 직전에 다시 확인한다.
