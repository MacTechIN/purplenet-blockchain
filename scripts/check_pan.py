#!/usr/bin/env python3
"""저장소에 카드번호(PAN)로 보이는 값이 들어갔는지 검사한다 (docs/adr/0002, research/02 §8 0단계).

- 대상: git이 추적하는 파일(서브모듈 제외). 인자로 파일 경로를 주면 그 파일만 검사한다.
- 판정: 구분자(공백·하이픈)를 뺀 13~19자리 숫자이면서, 첫 자리가 2~6이고 Luhn 검사를 통과하는 값.
- 제외: URL 안의 숫자(기사 번호 등).
- 예외: scripts/pan-allowlist.txt에 적힌 공개 테스트 카드번호(숫자만, 한 줄에 하나).
발견하면 위치만 출력하고(번호 자체는 가린다) 종료 코드 1로 끝낸다.
"""
from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ALLOWLIST = ROOT / "scripts" / "pan-allowlist.txt"
URL = re.compile(r"[a-zA-Z][a-zA-Z0-9+.-]*://\S+")  # 링크 안의 글 번호 등은 제외
CANDIDATE = re.compile(r"(?<![0-9A-Za-z])(?:\d[ -]?){12,18}\d(?![0-9A-Za-z])")


def luhn_ok(digits: str) -> bool:
    total = 0
    for i, ch in enumerate(reversed(digits)):
        d = int(ch)
        if i % 2 == 1:
            d *= 2
            if d > 9:
                d -= 9
        total += d
    return total % 10 == 0


def load_allowlist() -> set[str]:
    if not ALLOWLIST.exists():
        return set()
    out = set()
    for line in ALLOWLIST.read_text(encoding="utf-8").splitlines():
        line = line.split("#", 1)[0].strip()
        if line:
            out.add(re.sub(r"\D", "", line))
    return out


def tracked_files() -> list[Path]:
    res = subprocess.run(
        ["git", "-C", str(ROOT), "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
        capture_output=True,
        check=True,
    )
    return [ROOT / p for p in res.stdout.decode().split("\0") if p]


def scan(path: Path, allow: set[str]) -> list[tuple[int, str]]:
    try:
        data = path.read_bytes()
    except (IsADirectoryError, FileNotFoundError, PermissionError):
        return []
    if b"\0" in data[:8192]:  # 바이너리
        return []
    hits = []
    text = data.decode("utf-8", errors="replace")
    for lineno, line in enumerate(text.splitlines(), 1):
        for m in CANDIDATE.finditer(URL.sub(" ", line)):
            digits = re.sub(r"\D", "", m.group())
            if 13 <= len(digits) <= 19 and digits[0] in "23456" and luhn_ok(digits) and digits not in allow:
                hits.append((lineno, f"{digits[:2]}{'*' * (len(digits) - 6)}{digits[-4:]}"))
    return hits


def main(argv: list[str]) -> int:
    allow = load_allowlist()
    files = [Path(a).resolve() for a in argv] if argv else tracked_files()
    found = 0
    for f in files:
        if f == ALLOWLIST:
            continue
        for lineno, masked in scan(f, allow):
            found += 1
            shown = f.relative_to(ROOT) if f.is_relative_to(ROOT) else f
            print(f"{shown}:{lineno}: 카드번호로 보이는 값 {masked}")
    if found:
        print(f"\n{found}건 발견. 실제 카드번호는 저장소에 넣지 않는다. 공개 테스트 번호라면 scripts/pan-allowlist.txt에 추가한다.")
        return 1
    print("카드번호로 보이는 값 없음")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
