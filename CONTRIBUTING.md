# 기여 안내

- 라이선스는 Apache-2.0이다. 기여한 코드도 같은 라이선스로 배포된다. AGPL/GPL 코드를 복사해 넣지 않는다.
- 새 Solidity 파일에는 `// SPDX-License-Identifier: Apache-2.0` 헤더를 단다.
- PR 전에 `forge fmt`, `forge test`, `slither`, `python3 -I scripts/check_pan.py`를 통과시킨다.
- 설계를 바꾸는 결정은 `docs/adr/`에 ADR로 남긴다.
