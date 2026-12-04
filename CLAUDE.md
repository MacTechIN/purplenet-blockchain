# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 현재 상태와 명령

M0(기반)을 진행하고 있다(`docs/roadmap.md`). 코드는 Foundry 프로젝트 `contracts/` 하나다. OpenZeppelin v5.4.0과 forge-std는 루트 저장소의 git 서브모듈이다. 첫 컨트랙트는 `AnchorRegistry`다.

```bash
git submodule update --init --recursive      # 처음 받았을 때
cd contracts
forge build && forge test                    # 단위 + 퍼즈
forge test --match-test <테스트이름> -vvv     # 테스트 하나만
FOUNDRY_PROFILE=ci forge test                # CI 설정(퍼즈 횟수 증가)
forge fmt --check
slither . --config-file slither.config.json  # CI는 --fail-low
cd .. && python3 -I scripts/check_pan.py     # 카드번호 유입 검사(CI security.yml)
docker compose -f infra/docker-compose.yml up -d   # anvil 8545, postgres 5432
```

- 컴파일 설정은 solc 0.8.28, `evm_version = "cancun"`이다(Besu 운영망과 맞출 것).
- `AnchorRegistry`의 잎 형식은 `keccak256(bytes.concat(keccak256(abi.encode(contentHash, salt))))`다. contentHash는 원본의 SHA-256, salt는 레코드별 랜덤값이다(OZ StandardMerkleTree 호환). 오프체인 배치 서비스도 같은 형식을 써야 한다.
- CI 워크플로는 `.github/workflows/`에 있다(contracts, security, scorecard). checkout 외 Action은 아직 태그로만 지정되어 있다. 원격 저장소를 만들면 SHA로 고정한다.

## 프로젝트 목표 (`docs/intro.md` 요약)

블록체인 기술을 기반으로 한 기초 개발을 오픈소스로 진행한다. 범위:

1. **기반 시스템**: 원본 검증, 계약, 견적, IoT 고객관리 시스템. 이후 보안 분야로 확장(보안 시스템의 보안 블록, 과금 체계에 도입).
2. **직접 카드 결제**: PG사를 거치지 않는 카드 결제 구성을 시도.
3. **크라우드 펀딩**: 자금 조달 수단으로 사용.
4. **마켓플레이스**: 보안 도구·보안 모듈, 퍼플넷 내부 아이템, 광고, 재능기부, 서비스·실물 판매, 중고 직거래 등 거래 가능한 모든 것.
5. **네트워크 조사**: 개인의 로컬 IP 주소(NAT 뒤 등)에서 블록체인 노드가 다른 사용자에게 어떻게 라우팅·연결되는지 깊이 조사하고, 이를 응용한 기술을 고안.

원문이 짧은 메모 형태이므로, 세부 요구사항은 `docs/intro.md`와 `history.md`(대화 기록)를 함께 참고한다.

## 확정된 결정 (2026-12-03, `docs/adr/`)

- 운영 주체는 (주)퍼플넷(www.purplenet.kr)이다. 퍼플넷은 B2B SaaS 회사로 워크그래피, 딜톡스, 보안링스를 운영한다(`docs/purplenet-context.md`).
- 체인은 퍼플넷이 단독 운영하는 Besu(EVM)다. 공개 체인 체크포인트(OpenTimestamps)는 필수다(ADR 0001).
- 과금·정산은 원화로 한다. 가상자산 결제는 범위에서 뺀다(ADR 0002).
- "보안 블록"은 보류한다(ADR 0003).
- 퍼플넷 서비스 안에는 아이템·포인트 기능이 있다. 블록체인 기록은 양도 불가, 현금화 없음으로 한다.
- 라이선스는 Apache-2.0이다(ADR 0004). AGPL/GPL 코드는 복사하지 않는다.

## 문서 지도

- `docs/README.md`: 목차. `docs/architecture.md`: 통합 아키텍처 초안. `docs/roadmap.md`: 단계 M0~M6와 오케스트레이션 계획. `docs/decisions-and-open-questions.md`: 미결정 사항과 법률 검토 목록.
- `docs/research/01~06`: 항목별 조사(2026-12-03). 기능을 설계·구현하기 전에 해당 문서를 먼저 읽는다.
- 조사에서 정한 기본 원칙은 다음과 같다.
  - 체인에는 해시·서명·상태만 기록하고 개인정보·카드정보는 올리지 않는다.
  - 카드번호(PAN)를 저장·처리하는 코드를 넣지 않는다. 결제는 `PaymentProvider` 어댑터로 추상화하고, 시험은 모의 결제와 PG 샌드박스로만 한다.
  - 양도 가능한 토큰은 법률 검토 전에는 만들지 않는다.
  - AGPL/GPL 코드는 복사하지 않는다.
