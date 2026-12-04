# 퍼플넷 블록체인 기반 시스템 (오픈소스)

원본 검증, 계약·견적, IoT 고객관리, 원화 과금, 크라우드 펀딩, 마켓플레이스를 위한 블록체인 기초 개발 저장소다. 운영 주체는 (주)퍼플넷이다. 기획과 조사는 [`docs/README.md`](docs/README.md)에서 시작한다.

## 현재 상태
M0(기반)을 진행하고 있다. 첫 컨트랙트 `AnchorRegistry`는 원본 해시 배치의 머클 루트를 기록하고 검증한다.

## 개발
```bash
git clone --recurse-submodules <repo>        # 이미 받았다면: git submodule update --init --recursive
cd contracts
forge build
forge test                                   # 단위 + 퍼즈
forge test --match-test test_anchor_recordsBatch -vvv   # 테스트 하나만
FOUNDRY_PROFILE=ci forge test                # CI와 같은 퍼즈 횟수
forge fmt --check
slither . --config-file slither.config.json
cd .. && python3 -I scripts/check_pan.py     # 카드번호 유입 검사
docker compose -f infra/docker-compose.yml up -d   # anvil(8545), postgres(5432)
```

## 원칙
- 체인에는 해시·서명·상태만 기록한다. 개인정보·카드정보는 기록하지 않는다.
- 카드번호를 다루는 코드를 넣지 않는다. 결제는 PG 리다이렉트와 원화를 쓴다(ADR 0002).

## 라이선스
[Apache-2.0](LICENSE) (ADR 0004)
