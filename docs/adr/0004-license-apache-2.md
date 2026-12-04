# ADR 0004: 라이선스는 Apache-2.0

- 상태: 채택 (2026-12-03, 프로젝트 소유자가 권장안 승인)

## 결정
- 저장소 전체를 Apache-2.0으로 배포한다. Solidity 파일 헤더는 `// SPDX-License-Identifier: Apache-2.0`이다.
- 의존성은 Apache-2.0, MIT, BSD, LGPL 위주로 고른다. LGPL은 수정해서 배포할 때 조건을 확인한다.
- AGPL/GPL 코드는 복사하거나 함께 묶지 않는다. Allo, UMA, Particl, Certora 소스, NetBird 서버 등이 해당한다. Slither·Echidna·Medusa·Halmos 같은 AGPL 도구를 CI에서 **실행만** 하는 것은 괜찮다(`research/06` §7).

## 이유
특허 허여 조항이 있어 기업(퍼플넷)과 외부 기여자 모두에게 안전하다. 또 OpenZeppelin(MIT), Foundry(Apache-2.0/MIT), Besu(Apache-2.0)와 호환된다.
