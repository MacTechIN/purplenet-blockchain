# 05. 개인 로컬 IP(사설망·NAT 뒤) 블록체인 노드의 발견과 라우팅 — 조사와 응용 기술

> 대상: `docs/intro.md` 5번 항목 — "블록체인 기술이 개인의 local ip address에서 같이 사용하는 다른 사용자들에게 어떻게 라우팅 되는지 심도있게 조사하고 관련 자료를 모두 조사하여 응용 기술을 고안"
> 작성일: 2026-12-03 · 상태: 조사 초안(코드 없음, 기획 단계)
> 표기 규칙: 링크는 조사 중 실제로 열어 보거나 검색 결과에서 확인한 것만 넣었다. 수치는 출처가 있을 때만 적었다. 확인하지 못한 내용은 **(미확인)** 으로 표시했다.

---

## 1. 요약

1. **블록체인에는 "라우팅"을 따로 하는 계층이 없다.** 노드는 IP 라우팅(인터넷) 위에서 *다른 노드의 주소(IP:포트 또는 공개키)를 알아내고(발견)*, *그 주소로 직접 TCP/UDP 연결을 맺고(연결)*, *연결된 이웃에게 블록·트랜잭션을 퍼뜨린다(가십)*. 그래서 이 주제의 핵심은 "주소를 어떻게 알아내나"와 "NAT 뒤에서 들어오는 연결을 어떻게 받나" 두 가지다.
2. **집·모바일의 노드는 대부분 "나가는 연결만 가능한" 상태다.** Bitcoin은 도달 불가(unreachable) 노드가 도달 가능 노드의 몇 배로 추정되고(2020년 말 약 31,000개/일, Grundmann 외), IPFS(libp2p)에서는 분류된 피어의 약 91%가 NAT 뒤에 있었다(ProbeLab, 2026).
3. **Bitcoin·Ethereum 실행 계층은 NAT 통과를 거의 하지 않는다.** NAT 뒤 노드는 공인 노드에 *나가는 연결*만 맺어 동기화한다. 들어오는 연결을 받으려면 포트포워딩·UPnP·NAT-PMP/PCP를 쓴다(Bitcoin Core 29.0은 UPnP를 빼고 PCP/NAT-PMP만 남겼다). Tor/I2P/CJDNS 오버레이도 대안이다.
4. **libp2p(IPFS, Ethereum 합의 계층, Filecoin 등)는 NAT 통과를 표준으로 갖고 있다.** AutoNAT(도달 가능 여부 판정) → Circuit Relay v2(릴레이 예약) → DCUtR(릴레이로 시점을 맞춘 hole punching) 순서다. 대규모 측정에서 hole punching 단계의 조건부 성공률은 **70% ± 7.1%** 였고 TCP와 QUIC의 차이가 통계적으로 없었다(Trautwein 외, IMC '26).
5. **상용 메시 VPN은 직결 성공률을 90% 이상으로 보고한다.** Tailscale은 "well north of 90%", iroh는 "roughly 9 out of 10"이라고 밝힌다(둘 다 자사 지표). 나머지는 릴레이(DERP, iroh relay, TURN)로 보낸다. **"양쪽 모두 symmetric NAT/CGNAT"는 사실상 릴레이가 필요하다.**
6. **보안 면에서 P2P 계층은 공격면이다.** 이클립스(Heilman 2015, Marcus 2018, Henningsen 2019), BGP 하이재킹(Apostolaki 2017), IP 기반 트랜잭션 출처 추적(Biryukov 2014)이 대표적이다. NAT 통과용 릴레이·부트스트랩 서버는 새 중앙화 지점이자 공격 대상이 된다.
7. **한국 상황:** 한국의 IPv6 이용률은 2026년 10월 기준 29.0%로 세계 평균 43.7%보다 낮다(머니투데이, APNIC 데이터 인용). IPv6가 퍼지면 NAT는 사라지지만 **방화벽(기본 차단)** 은 남는다. 국내 이통 3사의 CGNAT 운용 방식은 공개 자료를 찾지 못했다 **(미확인)**.
8. **응용 기술 제안:** (A) NAT 인지형 부트스트랩·랑데부 서비스, (B) 릴레이 사용량을 영수증으로 남겨 토큰으로 정산하는 과금 구조(본 프로젝트의 "보안 블록 과금"과 연결), (C) 컨소시엄용 사설 오버레이, (D) P2P 계층 보안 모니터링(이클립스 징후 탐지), (E) IoT 로컬 탐색(mDNS) + 게이트웨이 기록. 첫 실험은 **두 NAT 라우터 컨테이너 뒤의 libp2p 노드 hole punching 재현**으로 한다(libp2p/test-plans의 hole-punch-interop 구성을 참고).

---

## 2. 개념 설명

### 2.1 노드가 다른 노드와 이어지기까지 4단계

| 단계 | 질문 | 예 |
|---|---|---|
| ① 부트스트랩 | 처음 아무도 모를 때 누구에게 물어보나? | Bitcoin DNS seed, 하드코딩 seed, Ethereum bootnode·ENR 목록, libp2p bootstrap peer |
| ② 발견 | 더 많은 노드 주소를 어떻게 모으나? | Bitcoin `addr`/`addrv2` 가십, Ethereum discv4/discv5(Kademlia 변형), libp2p Kademlia DHT·mDNS·rendezvous |
| ③ 도달성 판단 | 내 주소가 밖에서 보이나? 무엇을 광고하나? | STUN, libp2p identify(관찰 주소)·AutoNAT, discv5 PONG의 관찰 주소 |
| ④ 연결 | NAT/방화벽을 넘어 실제 연결을 맺나? | 포트포워딩, UPnP/NAT-PMP/PCP, hole punching, 릴레이(TURN/Circuit Relay/DERP), 오버레이(Tor/I2P/VPN) |

여기서 "라우팅"은 ④의 결과다. 패킷 경로 자체는 인터넷(BGP)이 정하고, 블록체인 소프트웨어는 "누구와 연결할지"만 정한다. 단, Tor/I2P/CJDNS/메시 VPN을 쓰면 오버레이가 자체 라우팅을 한다.

### 2.2 왜 집에 있는 노드에는 연결이 안 되나

```
  [노드 A 192.168.0.10:8333]                      [노드 B 공인 203.0.113.5:8333]
            │  (1) A→B 나가는 SYN                             ▲
            ▼                                                 │
  ┌──────────────────────┐  NAT 테이블에 매핑 생성             │
  │ 집 공유기(NAT)       │  192.168.0.10:8333 ↔ 198.51.100.7:40001
  │ 공인 198.51.100.7    │──────────────────────────────────────┘ (2) 응답은 매핑을 따라 A로 돌아옴
  └──────────────────────┘
            ▲
            ✕  (3) 노드 C가 198.51.100.7:8333 으로 먼저 연결 시도
               → 해당 포트에 매핑이 없음 → 공유기가 버림
```

- NAT는 **안에서 밖으로 먼저 보낸 트래픽에 대해서만** 매핑을 만든다. 밖에서 먼저 오는 연결은 어느 내부 호스트로 보낼지 모르므로 버린다.
- 상태 기반 방화벽도 같다: "패킷이 먼저 나가야 들어올 수 있다"(Tailscale 글). UDP 상태는 보통 약 30초 뒤 만료되므로 keepalive가 필요하다(같은 글).
- 그래서 NAT 뒤 노드끼리는 **둘 다 "받는 쪽"이 될 수 없어** 교착 상태가 된다. 해결책은 (a) 문을 미리 열거나(포트 매핑), (b) 동시에 보내서 서로의 NAT에 매핑을 만들거나(hole punching), (c) 둘 다 연결할 수 있는 제3자를 거치는 것(릴레이)이다.

### 2.3 NAT의 종류 (RFC 4787 기준)

RFC 4787은 옛 "cone/symmetric" 이름 대신 **매핑 방식**과 **필터링 방식**을 따로 정의한다.

| 축 | 값 | 의미 | hole punching 관점 |
|---|---|---|---|
| 매핑(Mapping) | Endpoint-Independent (EIM) | 내부 IP:포트가 목적지와 상관없이 같은 외부 IP:포트로 바뀜 | STUN으로 알아낸 주소를 다른 피어도 쓸 수 있음 → 쉬움 |
| | Address-Dependent / Address-and-Port-Dependent (EDM) | 목적지마다 다른 외부 포트 | STUN 주소가 쓸모 없음 → 어려움(흔히 "symmetric NAT") |
| 필터링(Filtering) | Endpoint-Independent | 매핑이 있으면 누구 패킷이든 통과 | 가장 쉬움(옛 "full cone") |
| | Address-Dependent | 보낸 적 있는 IP에서만 통과 | 동시 송신하면 통과(옛 "restricted cone") |
| | Address-and-Port-Dependent | 보낸 적 있는 IP:포트에서만 통과 | 동시 송신하면 통과(옛 "port-restricted cone") |

Tailscale 글은 실무에서 중요한 구분을 "Symmetric(EDM)인가 아닌가" 하나로 줄여 **easy NAT / hard NAT** 라고 부른다.

```mermaid
flowchart LR
  subgraph 쉬움
    A[EIM 매핑 + 아무 필터링] -->|STUN 주소 공유 후 동시 송신| OK1((직결 성공))
  end
  subgraph 한쪽만_어려움
    B[EIM ↔ EDM] -->|포트 추측: 생일 역설로 다수 프로브| OK2((대체로 성공))
  end
  subgraph 둘다_어려움
    C[EDM ↔ EDM / 이중 CGNAT] -->|추측 확률 극히 낮음| R((릴레이 필요))
  end
```

생일 역설 수치(Tailscale 글, 한쪽만 hard NAT, hard 쪽이 256개 포트를 열 때): 174번 프로브 50%, 256번 64%, 1,024번 98%, 2,048번 99.9%. 양쪽이 모두 hard NAT이면 초당 100패킷으로 20초 뒤 성공 확률 약 0.01%, 99.9%에 도달하려면 한쪽당 약 170,000번(약 28분)이 필요하다고 했다.

### 2.4 CGNAT, 이중 NAT, IPv6

- **CGNAT(Carrier-Grade NAT):** 통신사가 가입자들에게 `100.64.0.0/10`(RFC 6598 공유 주소 공간) 같은 사설 주소를 주고 통신사 장비에서 한 번 더 NAT를 한다. 집 공유기까지 있으면 **NAT가 두 겹**이다.
  - UPnP/NAT-PMP/PCP는 가장 가까운 NAT(집 공유기)만 열기 때문에 CGNAT 뒤에서는 소용이 없다(Tailscale 글). PCP는 원래 CGN에도 요청할 수 있게 설계됐지만 통신사가 열어 주는지는 별개다 **(국내 미확인)**.
  - 같은 CGNAT 뒤의 두 단말이 서로의 외부 주소로 보내려면 **hairpinning**이 필요한데 지원하지 않는 장비가 많다(Tailscale 글).
  - Tailscale의 2025년 글은 CGNAT이 대체로 짧은 포트 타임아웃과 symmetric 매핑을 쓰며, 서로 다른 이동통신망의 두 휴대폰은 릴레이(DERP)로 떨어지는 경우가 많다고 썼다.
- **IPv6:** 주소가 충분하므로 NAT가 필요 없다. 그러나 가정용 라우터는 들어오는 연결을 기본 차단하는 상태 기반 방화벽을 권고받는다(RFC 6092). 그래서 **IPv6에서도 "동시 송신" 방식의 hole punching이나 PCP 핀홀(pinhole)이 여전히 필요**하다. Bitcoin Core 29.0의 PCP 구현은 IPv6 핀홀링도 지원한다.
- **NAT64:** IPv6 전용망에서 IPv4로 나가는 변환. `ipv4only.arpa` 질의로 감지할 수 있다(Tailscale 글, RFC 6146).

### 2.5 NAT 통과 흐름 한눈에 보기 (ICE / libp2p 공통 골격)

```mermaid
sequenceDiagram
  participant A as 노드 A (NAT 뒤)
  participant S as 공인 서버 (STUN/AutoNAT/릴레이)
  participant B as 노드 B (NAT 뒤)
  A->>S: 내 외부 주소가 뭐야? (STUN / identify)
  S-->>A: 198.51.100.7:40001
  B->>S: 릴레이 슬롯 예약 (Circuit Relay v2 RESERVE)
  A->>S: B에게 릴레이로 연결
  S->>B: A의 연결 전달 (릴레이 경유 연결 성립)
  A->>B: [릴레이 경유] 내 후보 주소들 (ICE 후보 / DCUtR Connect)
  B->>A: [릴레이 경유] 내 후보 주소들 + Sync
  par 동시 송신
    A->>B: 직접 패킷 (B의 외부 주소로)
    B->>A: 직접 패킷 (A의 외부 주소로)
  end
  Note over A,B: 성공 → 직결로 옮기고 릴레이 종료 / 실패 → 릴레이 계속 사용
```

---

## 3. 체인·스택별 노드 발견과 연결 방식 비교

| 항목 | Bitcoin Core | Ethereum 실행 계층(geth 등) | Ethereum 합의 계층 | libp2p 일반(IPFS 등) |
|---|---|---|---|---|
| 부트스트랩 | DNS seed(운영 정책 `doc/dnsseed-policy.md`), 실패 시 하드코딩 seed(`contrib/seeds/nodes_main.txt`) | 하드코딩 bootnode, DNS 노드 목록(EIP-1459, 현재 Stagnant) | 하드코딩 bootnode ENR | 설정된 bootstrap peer |
| 발견 | `addr`/`addrv2` 가십, 주소 관리자(addrman) | discv4 + discv5 (geth 둘 다 기본 켜짐) | discv5 | Kademlia DHT, mDNS(LAN), rendezvous |
| 주소 표현 | IPv4/IPv6/TorV3/I2P/CJDNS (BIP155 addrv2) | ENR(EIP-778, 서명된 키-값 레코드), enode URL | ENR | multiaddr + PeerId(공개키 해시) |
| 전송 | TCP, v2 암호화 전송(BIP324) | RLPx(TCP, 암호화) | libp2p TCP/QUIC | TCP, QUIC, WebSocket, WebTransport, WebRTC |
| 도달성 판단 | 자기 주소 광고 + 들어오는 연결 여부 | discv5 PONG의 관찰 주소, `--nat` 설정 | discv5/identify | identify 관찰 주소, AutoNAT v1/v2 |
| NAT 대응 | 포트포워딩, `-natpmp`(PCP/NAT-PMP, 29.0부터 UPnP 제거), Tor/I2P/CJDNS | `--nat any/none/upnp/pmp/extip/stun` (geth 문서) | 클라이언트별. discv5 hole punching 초안 있으나 libp2p 쪽 확장은 미래 과제(Lighthouse 이슈 #8262) | Circuit Relay v2 + DCUtR hole punching |
| NAT 뒤 노드의 실제 모습 | 나가는 연결만으로 정상 동기화, 남에게 연결은 못 받음 | 동일 | 동일(+ 들어오는 피어 부족 시 가십 품질 저하 가능 **(미확인)**) | 릴레이 주소를 광고해 들어오는 연결도 받음 |
| 이웃 구성 특징 | 아웃바운드 full-relay 8 + block-relay-only 2 + feeler, 재시작 시 anchors로 이클립스 완화 | Kademlia 버킷 기반 피어 선택, 기본 `--maxpeers` 50 | 서브넷(attestation) 단위 피어 탐색 | DHT 버킷 + 연결 관리자 |

보충 설명:

- **Bitcoin addrman:** 주소를 IP 그룹(/16 또는 asmap 사용 시 AS 단위)별 버킷에 넣어 한 운영자가 이웃을 독점하기 어렵게 한다. block-relay-only 연결은 PR #15759(2019)로 추가돼 망 분할 저항성을 높였다. 세부 버킷 해시 규칙은 소스 확인이 필요하다 **(미확인)**.
- **Ethereum discv5:** "Kademlia에서 느슨하게 영감을 받았지만 임의 키-값을 저장하지 않고 서명된 노드 레코드(ENR)만 저장·전달"하는 노드 DB다(spec `discv5/discv5.md`, 프로토콜 버전 v5.1, "작업 중이며 호환되지 않게 바뀔 수 있음"). 2023년 NAT hole punching용 `RELAYINIT`/`RELAYMSG` 메시지 초안이 논의됐고(devp2p PR #225/#227/#228), symmetric NAT에서는 동작하지 않는다고 적혀 있다. 현재 master의 `discv5-wire.md`는 v5.1이고 이 메시지가 없다(2026-12-03 확인).
- **libp2p:** PeerId로 상대를 찾고(DHT), 주소가 바뀌어도 같은 PeerId로 다시 연결한다. "IP가 아니라 공개키로 부른다"는 점이 iroh, Tailscale, Yggdrasil과 같은 방향이다.

---

## 4. NAT 통과 기법 비교

| 기법 | 원리 | 표준/스펙 | 장점 | 한계 | 성공률(출처 있는 것만) |
|---|---|---|---|---|---|
| 수동 포트포워딩 | 공유기에 고정 규칙 | — | 확실함 | 사용자가 설정해야 함, CGNAT에선 불가 | — |
| UPnP IGD | 공유기에 자동 포트 매핑 요청 | UPnP Forum IGD (링크 미확인) | 설정 없이 동작 | 기본 꺼짐 많음, 보안 우려, 이중 NAT 불가. Bitcoin Core 29.0에서 제거 | — |
| NAT-PMP / PCP | 게이트웨이에 매핑·핀홀 요청 | RFC 6886, RFC 6887 | PCP는 IPv6 핀홀·CGN 대상 설계 | 공유기 지원 편차, 통신사 CGN이 응하는지 불명 | — |
| STUN | 서버가 본 내 외부 주소 확인 | RFC 8489, 동작 판별 RFC 5780 | 단순, 가벼움 | 주소만 알려 줌, EDM이면 무의미 | — |
| UDP hole punching | 양쪽이 동시에 상대 외부 주소로 송신 | RFC 5128(현황), Ford 외 2005 | 직결, 지연 최소 | 양쪽 EDM이면 거의 실패 | Ford 외(2005) 측정한 NAT 장비 중 약 82% 지원 |
| TCP hole punching | 동시 SYN(simultaneous open) | RFC 5382, Ford 외 2005 | TCP만 되는 망에서도 가능 | 타이밍 민감, 장비 지원 편차 | Ford 외(2005) 약 64% 지원 |
| 생일 역설 포트 추측 | 다수 포트로 프로브 | Tailscale 글 | 한쪽 hard NAT 극복 | 세션 테이블 고갈 위험(Juniper SRX 300 64,000 세션 예시) | 2.3절 표 참고 |
| ICE | 후보 수집·교환·쌍 검사·최적 경로 선택 | RFC 8445 (+TURN RFC 8656) | 체계적, WebRTC 표준 | 시그널링 서버 필요 | — |
| TURN 릴레이 | 공인 서버가 패킷 중계 | RFC 8656 | 거의 항상 동작 | 운영비, 지연, 중앙화 | — |
| libp2p Relay v2 + DCUtR | 릴레이 예약 → 릴레이로 RTT 측정·Sync → 동시 연결 | libp2p specs `relay/circuit-v2.md`, `relay/DCUtR.md` | 별도 시그널링 서버 불필요(릴레이가 겸함), 릴레이는 시간·용량 제한 | 릴레이 예약 실패 시 시작도 못 함 | **70% ± 7.1%** (조건부, Trautwein 외 IMC '26). 첫 시도 성공이 성공 건의 97.6% |
| Tailscale (WireGuard + DERP) | DERP로 시작 → 직결 업그레이드 | Tailscale 글 | 상용 수준 완성도 | 조정 서버(또는 Headscale) 필요 | "well north of 90%"(자사 내부 지표, 2025) |
| iroh (QUIC + relay) | 공개키로 다이얼, relay 경유 후 직결 | iroh 문서 | Rust 라이브러리, 앱 내장형 | 자체 relay 운영 필요 | "roughly 9 out of 10"(자사 문서) |
| 오버레이 망(Tor/I2P/CJDNS/Yggdrasil) | 오버레이 주소로 들어오는 연결 수용 | Bitcoin Core `doc/tor.md`, `i2p.md`, `cjdns.md` | NAT 무관, 익명성(Tor/I2P) | 지연 큼, 오버레이 자체 공격면 | — |

**ProbeLab NAT 유형별 DCUtR 결과**(2026-08, IPFS Amino DHT 비협조 허니팟): Port-Restricted Cone 3,669건 중 3,042건 성공(82.9%), Symmetric 536건 중 213건(39.7%, 저자들은 분류 신뢰도가 낮아 "의심스럽다"고 함), Full-cone 23건 중 12건(52%). DCUtR을 광고하는 NAT 뒤 피어의 약 36%는 릴레이 예약을 아예 얻지 못했다 — **프로토콜 문제가 아니라 운영(릴레이 공급) 문제**라는 뜻이다. 테스트베드에서 go-libp2p와 rust-libp2p는 뚫을 수 있는 NAT 유형 모두에서 100% 상호 운용됐다.

---

## 5. 측정 연구 결과

| 대상 | 결과 | 출처 |
|---|---|---|
| Bitcoin 도달 불가 노드 | 2020년 말 하루 약 31,000개의 "유용한 서비스를 제공하는" 도달 불가 피어가 활동. 방법(PAL)이 실제의 약 50%를 찾는 것으로 검증 | Grundmann, Amberg, Hartenstein, arXiv 2102.12774 |
| Bitcoin 도달 불가 노드(후속) | 2022년 5월 약 34,000개, 2018년 이후 도달 불가가 도달 가능의 최소 3배 | Grundmann 외, FC 2022 단편(검색 요약으로 확인, 본문 미확인) |
| Bitcoin 도달 불가 노드(다른 방법) | 약 32,800개 추정 | Grundmann 외, arXiv 2108.00815 (검색 요약으로 확인) |
| Bitcoin 도달 가능 노드 현재 수 | bitnodes.io가 2026-12-03 기준 "Bitnodes is coming back" 상태로 수치 미표시 | bitnodes.io |
| IPFS(libp2p) NAT 비율 | 분류된 43,684 피어 중 직접 도달 가능 8.3%, 약 91%가 NAT 뒤 | ProbeLab 블로그(2026-08) |
| libp2p hole punching | 167개국 85,000+ 네트워크, 440만+ 시도. 조건부 성공률 70% ± 7.1%, TCP=QUIC, 릴레이 특성과 무관 | Trautwein 외, arXiv 2604.12484 (IMC '26) / 이전판 2510.27500 |
| Ethereum 피어 생태계(2018) | NodeFinder 크롤러로 82일 관측. DEVp2p 생태계는 잡음이 많고(타 체인·테스트넷 노드 혼재) 크기·지리 분포가 BitTorrent/Gnutella/Bitcoin과 다름 | Kim 외, IMC 2018 |
| Ethereum discv5 주간 보고 | ProbeLab Nebula 크롤러로 매주 측정. NAT 뒤 노드는 온라인이어도 "도달 불가"로 집계된다고 명시 | probelab.io/ethereum/discv5 |
| 36개 체인 P2P 비교 | 15개 능동 크롤러 + 커뮤니티 크롤러 2개, 9개월. 망 크기는 10개 미만~10,000개 이상, IPv4/IPv6·AS 집중·이탈률 비교 | Kiffer 외, arXiv 2511.15388 (SIGMETRICS 2026) |
| Ethereum 메인넷 피어 비중 | 2018년 54.5% → 최근 13.07%로 하락(타 체인 노드 혼재) | Luo, arXiv 2501.16236 — 검색 발췌로만 확인 **(미확인)** |
| 범용 NAT 장비 | UDP hole punching 약 82%, TCP 약 64% 지원 | Ford, Srisuresh, Kegel, USENIX ATC 2005 |

해석:

- **크롤러는 NAT 뒤 노드를 보지 못한다.** 공개된 "노드 수"는 거의 도달 가능 노드 수이고, 실제 참여자는 그보다 몇 배 많다. 본 프로젝트가 노드 수를 지표로 쓰려면 이 차이를 꼭 밝혀야 한다.
- **hole punching 실패의 큰 원인은 프로토콜이 아니라 사전 조건(릴레이 예약, 외부 주소 파악)** 이다. 즉 "릴레이를 충분히, 가까이 공급하는 것"이 성공률을 크게 좌우한다 → 응용 아이디어 (A)(B)의 근거.

---

## 6. 보안 위협과 대응

| 위협 | 내용 | 대표 연구 | 대응(제안·적용 사례) |
|---|---|---|---|
| 이클립스 공격 (Bitcoin) | 공격자가 피해 노드의 모든 들어오고 나가는 연결을 독점 → 이중 지불, 이기적 채굴 보조 | Heilman, Kendler, Zohar, Goldberg, USENIX Security 2015 | 주소 버킷 다양화, feeler, anchors(재시작 이클립스 완화), block-relay-only 연결, asmap |
| 이클립스 공격 (Ethereum) | Kademlia 기반 발견 구조 악용. IP 1개씩 가진 기계 2대로 피해 노드 연결 장악 | Marcus, Heilman, Goldberg, 2018 (ePrint 2018/236) | geth 1.8에 일부 대책 반영 |
| "False Friends" | geth 1.8 이후에도 서로 다른 /24 두 호스트로 장기 실행 노드 고립 | Henningsen 외, EuroS&PW 2019 (arXiv 1908.10141) | geth 1.9.0에 대책 반영 |
| 라우팅(BGP) 공격 | BGP 프리픽스 100개 미만 하이재킹으로 채굴력 약 50% 고립 가능, 한 AS(Hurricane Electric)가 Bitcoin 연결의 30% 이상을 자연스럽게 가로챌 수 있는 위치 | Apostolaki, Zohar, Vanbever, IEEE S&P 2017 (arXiv 1605.07524) | 경로 다양화, AS 다양성 기반 피어 선택(asmap), 암호화 전송(BIP324)으로 변조 탐지 |
| Sybil | 다수 가짜 노드로 DHT·피어 목록 오염 | (Kademlia 일반 문제) | 노드 ID 생성 비용, IP/AS 당 제한, 신뢰 피어 고정 |
| IP 기반 익명성 해제 | NAT/방화벽 뒤 클라이언트라도 트랜잭션과 IP 연결 가능, 약간의 DoS로 최대 60%까지 | Biryukov, Khovratovich, Pustogarov, CCS 2014 (arXiv 1405.7418) | Tor/I2P, Dandelion++ |
| 전파 경로 추적 | 첫 전파 노드 추정 | Fanti 외, Dandelion++ (SIGMETRICS 2018, arXiv 1805.11060) | Dandelion++(줄기-꽃 단계 전파). Bitcoin BIP156은 Closed, Erlay(BIP330)는 Draft |
| 대역폭/중계 비용 | 플러딩 방식 트랜잭션 공지 | Naumenko 외, Erlay, CCS 2019 (arXiv 1905.10518) | 집합 조정(set reconciliation)으로 공지 대역폭 84% 절감 보고 |
| AutoNAT 증폭 공격 | 악성 서버/클라이언트가 제3자에게 다이얼을 유도 | libp2p specs `autonat/autonat-v2.md` | v1은 요청자 IP만 다이얼, v2는 다른 IP 다이얼 시 증폭 방지 절차 + nonce 검증 |
| 릴레이·부트스트랩 중앙화 | 소수 릴레이/시드에 의존 → 감시·검열·단일 장애점 | (설계 고려) | 릴레이 다원화, 릴레이는 내용 복호화 불가(종단 암호화), DNS seed 운영 정책(Bitcoin `dnsseed-policy.md`: 공정 선택, 로그 최소화, TTL ≥ 1분) |
| NAT 통과 경로 위조 | 경로가 바뀌는 상황에서 IP 신뢰는 불가 | Tailscale 글 | 경로 탐색 패킷 인증 + 상위 계층 종단 암호화 |

설계 원칙(본 프로젝트용):
1. **피어는 IP가 아니라 공개키로 식별한다**(libp2p PeerId, ENR, WireGuard 키).
2. **아웃바운드 이웃 선택에 AS/지역 다양성을 강제한다.**
3. **릴레이·부트스트랩은 여러 운영 주체로 분산하고, 운영 정책을 공개한다.**
4. **트랜잭션 첫 전파는 IP 노출을 줄이는 경로(Dandelion++류 또는 Tor/I2P)를 선택지로 둔다.**

---

## 7. 오픈소스 표

활동 = GitHub 마지막 push 날짜(2026-12-03 `gh api`로 조회). ★ = 스타 수.

| 이름 | 링크 | 라이선스 | 활동 | 쓰임 |
|---|---|---|---|---|
| Bitcoin Core | https://github.com/bitcoin/bitcoin | MIT | 2026-12-02, ★90.8k | addrman, DNS seed, PCP/NAT-PMP, Tor/I2P/CJDNS |
| go-ethereum (geth) | https://github.com/ethereum/go-ethereum | LGPL-3.0 (API 표기) | 2026-12-03, ★51.5k | discv4/v5, RLPx, `--nat` |
| ethereum/devp2p (스펙) | https://github.com/ethereum/devp2p | 표기 없음 | 2026-11-20 | discv4, discv5, ENR, RLPx, dnsdisc 스펙 |
| sigp/discv5 (Rust) | https://github.com/sigp/discv5 | Apache-2.0 | 2026-09-23 | discv5 구현(Lighthouse) |
| go-libp2p | https://github.com/libp2p/go-libp2p | MIT | 2026-11-14, ★6.9k | AutoNAT v2, Relay v2, DCUtR |
| rust-libp2p | https://github.com/libp2p/rust-libp2p | MIT | 2026-11-28, ★5.7k | 동일 |
| js-libp2p | https://github.com/libp2p/js-libp2p | Apache-2.0 | 2026-12-03 | 브라우저 노드(WebRTC/WebTransport) |
| libp2p/specs | https://github.com/libp2p/specs | 표기 없음 | 2026-12-01 | relay, DCUtR, autonat, kad-dht, rendezvous, mdns |
| libp2p/test-plans | https://github.com/libp2p/test-plans | MIT/Apache 파일 포함(API NOASSERTION) | 2026-11-15 | `hole-punch-interop` Docker 테스트 |
| punchr | https://github.com/libp2p/punchr | Apache-2.0 | 2025-06-09 | hole punching 측정 도구 |
| Nebula 크롤러 | https://github.com/dennis-tra/nebula | Apache-2.0 | 2026-10-06 | libp2p DHT·discv5 크롤링, 네트워크 모니터링 |
| probe-lab/network-measurements | https://github.com/probe-lab/network-measurements | MIT | 2025-12-12 (보관됨) | 측정 보고서 |
| bitnodes | https://github.com/ayeowch/bitnodes | MIT | 2026-04-13 | Bitcoin 크롤러 |
| miniupnp | https://github.com/miniupnp/miniupnp | BSD-3-Clause | 2026-12-03 | UPnP IGD 클라이언트/데몬 |
| coturn | https://github.com/coturn/coturn | BSD 계열(LICENSE 헤더 확인, SPDX 미표기) | 2026-11-30, ★14.6k | STUN/TURN 서버 |
| pion/webrtc | https://github.com/pion/webrtc | MIT | 2026-12-02 | Go WebRTC/ICE |
| WireGuard (wireguard-go) | https://github.com/WireGuard/wireguard-go | MIT | 2026-10-24 | 사용자 공간 WireGuard |
| Tailscale | https://github.com/tailscale/tailscale | BSD-3-Clause | 2026-12-03, ★40.1k | 메시 VPN 클라이언트, DERP |
| Headscale | https://github.com/juanfont/headscale | BSD-3-Clause | 2026-12-03, ★46.4k | Tailscale 조정 서버 자체 호스팅 |
| Nebula (Slack) | https://github.com/slackhq/nebula | MIT | 2026-11-30, ★18.6k | 인증서 기반 오버레이, lighthouse |
| NetBird | https://github.com/netbirdio/netbird | BSD-3 + `management/ signal/ relay/ combined/`는 AGPLv3 | 2026-12-03, ★31.5k | WireGuard 메시 + 관리 서버 |
| ZeroTier | https://github.com/zerotier/ZeroTierOne | 대부분 MPL, `nonfree/`는 소스 공개(비자유) | 2026-09-03, ★17.3k | L2 가상 네트워크 |
| Yggdrasil | https://github.com/yggdrasil-network/yggdrasil-go | LGPLv3 + 링크 예외 | 2026-12-02 | 공개키 주소 기반 IPv6 메시 라우팅 |
| iroh (n0) | https://github.com/n0-computer/iroh | MIT / Apache-2.0 이중 | 2026-12-02, ★13.2k | QUIC + relay, 공개키 다이얼 |
| frp | https://github.com/fatedier/frp | Apache-2.0 | 2026-12-01, ★111k | 역방향 프록시 터널(공인 서버 경유 노출) |
| n2n | https://github.com/ntop/n2n | GPL-3.0 | 2026-10-17 | supernode 기반 P2P VPN |

라이선스 메모: 본 프로젝트가 오픈소스로 배포될 때 AGPL(NetBird 서버부), 비자유(ZeroTier `nonfree/`) 부분은 **서버로 포함·수정 배포 시 의무가 다르므로** 별도 검토가 필요하다.

---

## 8. RFC / 스펙 목록

**IETF RFC** (제목은 rfc-editor.org 메타데이터로 확인)

| 번호 | 제목 | 연도 | 링크 |
|---|---|---|---|
| RFC 4787 | NAT Behavioral Requirements for Unicast UDP | 2007 | https://www.rfc-editor.org/rfc/rfc4787 |
| RFC 5382 | NAT Behavioral Requirements for TCP | 2008 | https://www.rfc-editor.org/rfc/rfc5382 |
| RFC 7857 | Updates to NAT Behavioral Requirements | 2016 | https://www.rfc-editor.org/rfc/rfc7857 |
| RFC 5128 | State of P2P Communication across NATs | 2008 | https://www.rfc-editor.org/rfc/rfc5128 |
| RFC 8489 | Session Traversal Utilities for NAT (STUN) | 2020 | https://www.rfc-editor.org/rfc/rfc8489 |
| RFC 5780 | NAT Behavior Discovery Using STUN | 2010 | https://www.rfc-editor.org/rfc/rfc5780 |
| RFC 8656 | Traversal Using Relays around NAT (TURN) | 2020 | https://www.rfc-editor.org/rfc/rfc8656 |
| RFC 8445 | Interactive Connectivity Establishment (ICE) | 2018 | https://www.rfc-editor.org/rfc/rfc8445 |
| RFC 8829 | JavaScript Session Establishment Protocol (JSEP) | 2021 | https://www.rfc-editor.org/rfc/rfc8829 |
| RFC 6886 | NAT Port Mapping Protocol (NAT-PMP) | 2013 | https://www.rfc-editor.org/rfc/rfc6886 |
| RFC 6887 | Port Control Protocol (PCP) | 2013 | https://www.rfc-editor.org/rfc/rfc6887 |
| RFC 6888 | Common Requirements for Carrier-Grade NATs | 2013 | https://www.rfc-editor.org/rfc/rfc6888 |
| RFC 6598 | IANA-Reserved IPv4 Prefix for Shared Address Space (100.64.0.0/10) | 2012 | https://www.rfc-editor.org/rfc/rfc6598 |
| RFC 6092 | Simple Security in CPE for Residential IPv6 | 2011 | https://www.rfc-editor.org/rfc/rfc6092 |
| RFC 7084 | Basic Requirements for IPv6 Customer Edge Routers | 2013 | https://www.rfc-editor.org/rfc/rfc7084 |
| RFC 6146 | Stateful NAT64 | 2011 | https://www.rfc-editor.org/rfc/rfc6146 |
| RFC 4380 | Teredo: Tunneling IPv6 over UDP through NATs | 2006 | https://www.rfc-editor.org/rfc/rfc4380 |
| RFC 9000 | QUIC | 2021 | https://www.rfc-editor.org/rfc/rfc9000 |
| RFC 9221 | Unreliable Datagram Extension to QUIC | 2022 | https://www.rfc-editor.org/rfc/rfc9221 |
| RFC 6762 / 6763 | Multicast DNS / DNS-Based Service Discovery | 2013 | https://www.rfc-editor.org/rfc/rfc6762 , https://www.rfc-editor.org/rfc/rfc6763 |

UPnP IGD 스펙(Open Connectivity Foundation): 링크 **(미확인)**.

**Bitcoin BIP / 문서**

| 문서 | 상태 | 링크 |
|---|---|---|
| BIP155 addrv2 message | Deployed | https://github.com/bitcoin/bips/blob/master/bip-0155.mediawiki |
| BIP324 Version 2 P2P Encrypted Transport | Deployed | https://github.com/bitcoin/bips/blob/master/bip-0324.mediawiki |
| BIP330 Transaction announcements reconciliation (Erlay) | Draft | https://github.com/bitcoin/bips/blob/master/bip-0330.mediawiki |
| BIP156 Dandelion | Closed | https://github.com/bitcoin/bips/blob/master/bip-0156.mediawiki |
| Bitcoin Core doc: tor.md, i2p.md, cjdns.md, dnsseed-policy.md, p2p-bad-ports.md | — | https://github.com/bitcoin/bitcoin/tree/master/doc |
| Bitcoin Core 29.0 릴리스 노트(UPnP 제거, PCP/NAT-PMP 내장) | — | https://bitcoincore.org/en/releases/29.0 |

**Ethereum**

| 문서 | 링크 |
|---|---|
| devp2p 저장소(discv4.md, discv5/, enr.md, rlpx.md, dnsdisc.md) | https://github.com/ethereum/devp2p |
| EIP-778 Ethereum Node Records (Final) | https://eips.ethereum.org/EIPS/eip-778 |
| EIP-1459 Node Discovery via DNS (Stagnant) | https://github.com/ethereum/EIPs/blob/master/EIPS/eip-1459.md |
| geth 명령행 옵션(`--nat` 등) | https://geth.ethereum.org/docs/fundamentals/command-line-options |
| Lighthouse 이슈 #8262 (discv5.2 hole punching 시험, libp2p 확장은 미래 과제) — 미러 도메인으로만 확인 | **(원 링크 미확인)** |

**libp2p specs** (https://github.com/libp2p/specs)

| 문서 | 성숙도(문서 표기) |
|---|---|
| `relay/circuit-v2.md` | 예약·시간/용량 제한 릴레이 |
| `relay/DCUtR.md` | Recommendation / Active, r1 2021-11-20 |
| `autonat/autonat-v1.md`, `autonat/autonat-v2.md` | v2: Working Draft / Active, r2 2023-04-15 |
| `kad-dht/README.md`, `rendezvous/README.md`, `discovery/mdns.md`, `identify/README.md` | — |
| `quic/`, `webtransport/`, `webrtc/` | — |

---

## 9. 논문·기술 글 목록

| 제목 | 저자 | 연도/학회 | 링크 |
|---|---|---|---|
| Kademlia: A Peer-to-Peer Information System Based on the XOR Metric | P. Maymounkov, D. Mazières | 2002, IPTPS (LNCS 2429) | https://www.doi.org/10.1007/3-540-45748-8_5 , PDF: https://pdos.csail.mit.edu/6.824/papers/kademlia.pdf |
| Peer-to-Peer Communication Across Network Address Translators | B. Ford, P. Srisuresh, D. Kegel | 2005, USENIX ATC | https://www.usenix.org/legacy/event/usenix05/tech/general/ford.html , arXiv: https://arxiv.org/abs/cs/0603074 |
| Deanonymisation of clients in Bitcoin P2P network | A. Biryukov, D. Khovratovich, I. Pustogarov | 2014, ACM CCS | https://arxiv.org/abs/1405.7418 |
| Eclipse Attacks on Bitcoin's Peer-to-Peer Network | E. Heilman, A. Kendler, A. Zohar, S. Goldberg | 2015, USENIX Security | https://www.usenix.org/conference/usenixsecurity15/technical-sessions/presentation/heilman , https://eprint.iacr.org/2015/263 |
| Hijacking Bitcoin: Routing Attacks on Cryptocurrencies | M. Apostolaki, A. Zohar, L. Vanbever | 2017, IEEE S&P | https://arxiv.org/abs/1605.07524 |
| Low-Resource Eclipse Attacks on Ethereum's Peer-to-Peer Network | Y. Marcus, E. Heilman, S. Goldberg | 2018, IACR ePrint 2018/236 | https://www.cs.bu.edu/~goldbe/projects/eclipseEth.pdf |
| Measuring Ethereum Network Peers | Kim, Ma, Murali, Mason, Miller, Bailey | 2018, ACM IMC | https://faculty.cc.gatech.edu/~mbailey/publications/imc18_ethereum.pdf |
| Dandelion++: Lightweight Cryptocurrency Networking with Formal Anonymity Guarantees | G. Fanti 외 | 2018, SIGMETRICS (POMACS 2(2)) | https://arxiv.org/abs/1805.11060 |
| Erlay: Efficient Transaction Relay for Bitcoin (arXiv판: Bandwidth-Efficient Transaction Relay for Bitcoin) | G. Naumenko, G. Maxwell, P. Wuille, A. Fedorova, I. Beschastnikh | 2019, ACM CCS | https://arxiv.org/abs/1905.10518 |
| Eclipsing Ethereum Peers with False Friends | S. Henningsen, D. Teunis, M. Florian, B. Scheuermann | 2019, IEEE EuroS&PW | https://arxiv.org/abs/1908.10141 |
| On the Estimation of the Number of Unreachable Peers in the Bitcoin P2P Network by Observation of Peer Announcements | M. Grundmann, H. Amberg, H. Hartenstein | 2021, arXiv | https://arxiv.org/abs/2102.12774 |
| Estimating the Peer Degree of Reachable Peers in the Bitcoin P2P Network | M. Grundmann 외 (저자 전체 미확인) | 2021, arXiv | https://arxiv.org/pdf/2108.00815 |
| Unveiling Ethereum's P2P Network: The Role of Chain and Client Diversity | J. Luo | 2025, arXiv | https://arxiv.org/abs/2501.16236 |
| Challenging Tribal Knowledge – Large Scale Measurement Campaign on Decentralized NAT Traversal | D. Trautwein 외 | 2025, arXiv | https://arxiv.org/abs/2510.27500 |
| Multiple Sides of 36 Coins: Measuring Peer-to-Peer Infrastructure Across Cryptocurrencies | L. Kiffer, L. Heimbach, D. Trautwein, Y. Vonlanthen, O. Gasser | 2025, arXiv (SIGMETRICS 2026) | https://arxiv.org/abs/2511.15388 |
| Large-Scale Measurement of NAT Traversal for the Decentralized Web: A Case Study of DCUtR in IPFS | D. Trautwein, C. Ihle, M. Schubotz, C. Breitinger, B. Gipp | 2026, ACM IMC | https://arxiv.org/abs/2604.12484 |
| Eclipse Attacks on Ethereum's Peer-to-Peer Network (머지 이후 Ethereum 대상, 위 Marcus 외와 별개) | Shi 외 (전체 저자 미확인) | 2026, WWW (검색 결과 기준) | https://arxiv.org/abs/2601.16560 |

**기술 글**

| 제목 | 작성 | 날짜 | 링크 |
|---|---|---|---|
| How NAT traversal works | Tailscale (David Anderson — 제3자 표기, 미확인) | 2020-08-21 | https://tailscale.com/blog/how-nat-traversal-works/ |
| NAT traversal, and how we're improving it (pt. 1) | Tailscale (W. Moore, K. Purdy, K. Sikand) | 2025-10-15 | https://tailscale.com/blog/nat-traversal-improvements-pt-1 |
| Can libp2p punch through NATs? | ProbeLab (Sergi Rene) | 2026-08-03 | https://probelab.io/blog/can-libp2p-punch-through-nats/ |
| Performance Audit of libp2p's AutoNAT | ProbeLab | 2026 | https://probelab.io/blog/performance-audit-of-libp2ps-autonat/ |
| IPv6 deployment and challenges at SK Telecom | APNIC 블로그 | 2019-06-03 | https://blog.apnic.net/2019/06/03/ipv6-deployment-and-challenges-at-sk-telecom/ |
| 한국 IPv6 이용률 29.0% (머니투데이 영문판) | 머니투데이 | 2026-10-15 | https://www.mt.co.kr/en/tech/2026/10/15/2026101510223453935 |
| iroh Relays 개념 문서 | n0 | — | https://docs.iroh.computer/concepts/relays |

---

## 10. 한국 망 환경 메모

- **IPv6 이용률:** 29.0%(2026-10), 1년 전 31.1%에서 2.2%p 하락. 세계 평균 43.7%, 일본 61.9%, 미국 61.8%, 프랑스 85.7%. 통신사 간 IPv6 상호 접속이 완전하지 않아 국내 트래픽이 해외를 거쳐 돌아오는 경우가 있다는 지적이 있다(머니투데이 2026-10-15, APNIC 데이터·조경태 의원실 분석).
- **SKT:** 2019년 APNIC 블로그 기준 LTE 가입자 2,300만 명에게 IPv6 망을 운영했다.
- **이동통신 CGNAT:** 국내 3사가 LTE/5G 단말에 사설 IPv4 + CGNAT를 쓰는지, NAT 매핑 방식(EIM/EDM), 포트 타임아웃, PCP 지원 여부는 **공개 자료를 찾지 못했다 (미확인)**. → 실험 계획 E3에서 직접 측정한다.
- **유선(가정용):** 공유기 뒤 사설 IPv4가 일반적이라는 것은 상식 수준이나, 통신사가 가정용 회선에 CGNAT를 쓰는지 여부는 **(미확인)**.
- 시사점: 국내 사용자 노드는 **"IPv4는 NAT 뒤, IPv6는 있어도 방화벽 뒤"** 를 기본 가정으로 설계해야 하고, 모바일 노드는 릴레이 의존도가 높을 가능성이 크다(Tailscale의 CGNAT 관찰과 일치 — 국내 수치는 미확인).

---

## 11. 응용 기술 아이디어

본 프로젝트(원본 검증·계약·견적·IoT 고객관리, 보안 블록 과금, 마켓플레이스)의 노드를 **개인 PC·가정·IoT·휴대폰**에서 돌린다고 가정한다.

### (A) NAT 인지형 부트스트랩·랑데부 서비스 ("퍼플넷 연결 도우미")
- 기능: ① STUN/AutoNAT v2로 노드별 주소 도달성 판정, ② RFC 5780 방식으로 매핑/필터링 유형 분류, ③ 도달 가능하면 바로 광고, 아니면 가장 가까운 릴레이에 Relay v2 예약, ④ DCUtR로 직결 업그레이드, ⑤ 결과(유형·성공 여부·RTT)를 익명 통계로 수집.
- 근거: hole punching 실패의 상당수가 "릴레이 예약 실패"(ProbeLab: 약 36%)라는 측정 결과 → 릴레이 공급과 배치가 핵심.
- 산출물: 통신사·회선 유형별 NAT 지도(국내 자료 부재를 메우는 연구 성과가 될 수 있음).

### (B) 릴레이 인센티브·과금 ("릴레이 영수증")
- 공인 IP를 가진 참여자가 릴레이를 운영하면, 릴레이 구간마다 양 끝 노드가 **서명한 사용량 영수증**(바이트·시간·릴레이 PeerId)을 만들어 주기적으로 체인에 정산.
- intro.md 1번 "보안 블록 사용과 과금 체계"와 직접 연결된다.
- 위험: 릴레이와 사용자가 공모해 가짜 사용량을 만드는 Sybil·자전거래. 대응 후보: 영수증 양측 서명, 무작위 감사 프로브, 정산 상한. (설계 검증 필요)
- 주의: Relay v2는 원래 "시간·용량 제한 릴레이"로 설계됐다. 대용량 중계를 유료화하려면 별도 프로토콜 확장이 필요하다.

### (C) 컨소시엄·사설 오버레이
- 계약·견적 시스템처럼 참여 기관이 정해진 허가형 체인은 **Headscale(BSD-3) 또는 Nebula(MIT)** 같은 자체 호스팅 오버레이 위에 노드를 올리면 NAT 문제를 오버레이가 해결한다.
- 장점: 노드 간 상호 인증, IP 노출 감소. 단점: 조정 서버(또는 lighthouse)가 운영 중심이 됨. NetBird 서버부는 AGPL이라 수정 배포 시 소스 공개 의무 검토.

### (D) P2P 계층 보안 모니터링 (판매 가능한 보안 모듈 후보 — intro.md 4번 마켓플레이스)
- Nebula 크롤러(Apache-2.0)식으로 자체 망을 주기적으로 크롤링해 ① 피어의 AS/국가 집중도, ② 짧은 시간에 대량 등장하는 노드 ID(Sybil 징후), ③ 특정 노드의 이웃이 한 AS로 쏠림(이클립스 징후), ④ addr 가십 폭주를 경보.
- 노드 쪽 에이전트: 아웃바운드 이웃의 AS 다양성 점수, anchors 유지, BGP 경로 변화 감지(공개 BGP 피드 연동은 추후 조사).

### (E) IoT 로컬 탐색 + 게이트웨이 기록
- 같은 LAN의 IoT 기기는 **mDNS(RFC 6762)/libp2p mDNS**로 서로 찾고, 체인 노드는 게이트웨이 1대만 맡는다. 기기는 서명한 측정값을 게이트웨이에 넘기고, 게이트웨이가 원본 검증용 해시를 블록에 기록.
- 장점: 기기마다 NAT 통과·체인 동기화를 할 필요가 없음. 위험: LAN 내 mDNS 스푸핑 → 기기 키 서명으로 대응.

### (F) IPv6 우선 + PCP 핀홀
- 노드가 IPv6 전역 주소를 가지면 PCP로 방화벽 핀홀을 요청하고(Bitcoin Core 29.0과 같은 방식), 실패하면 hole punching → 릴레이 순으로 내려간다. 국내 IPv6 29% 상황에서 효과를 측정.

### (G) 브라우저·모바일 경량 노드
- js-libp2p의 WebRTC/WebTransport 전송으로 브라우저가 직접 피어가 되게 해 마켓플레이스 거래 알림·서명 전파에 사용. 전체 검증은 하지 않는 경량 역할.

---

## 12. 실험 계획 (로컬 재현)

### 12.1 기본 구성: 두 NAT 뒤 컨테이너

libp2p/test-plans의 `hole-punch-interop`이 그대로 참고가 된다. 이 구성은 컨테이너 6개(redis, relay, 라우터 2, 클라이언트 2)를 쓰고, 라우터 컨테이너가 `nftables`로 SNAT를 걸고 `tc netem`으로 지연을 넣는다(라우터 `run.sh` 확인). 클라이언트는 릴레이에 예약 → 상대가 `<relay_addr>/p2p-circuit/<peer-id>`로 다이얼 → hole punching 성공 시 RTT를 JSON으로 출력한다.

```
            ┌──────────────── "인터넷" 브리지 (예: 10.0.0.0/24) ────────────────┐
            │                         │                         │                │
     [router-A: SNAT]           [relay (공인 역할)]        [router-B: SNAT]   [STUN 서버]
            │                                                   │
   "LAN-A" 브리지 (192.168.1.0/24)                    "LAN-B" 브리지 (192.168.2.0/24)
            │                                                   │
      [node-A: listen]                                    [node-B: dial]
```

### 12.2 실험 목록

| ID | 목표 | 방법 | 측정값 |
|---|---|---|---|
| E0 | 재현 환경 확인 | test-plans `hole-punch-interop`를 그대로 실행(`npm install && make && npm run test`) | go/rust 조합별 성공 여부, RTT |
| E1 | NAT 유형별 성공률 | 라우터 규칙을 바꿔 (a) 일반 SNAT, (b) 포트 무작위화 SNAT(symmetric 흉내), (c) 들어오는 UDP 전면 차단 방화벽 구성. nftables의 포트 무작위화 옵션 이름과 실제 매핑 동작은 RFC 5780 도구로 **직접 확인 후 사용 (미확인)** | 유형 조합 × TCP/QUIC 성공률, 시도 횟수 |
| E2 | 이중 NAT(CGNAT 흉내) | 라우터 앞에 `100.64.0.0/10` 대역의 "통신사 NAT" 컨테이너 추가, hairpin 지원/미지원 비교 | 같은 CGNAT 뒤 두 노드의 직결 가능 여부 |
| E3 | 실제 국내 망 | 집 유선, SKT/KT/LG U+ 휴대폰 테더링 각각에서 STUN 서버 2개(다른 IP)로 매핑 유형·타임아웃 측정, punchr식 실험 | 통신사별 EIM/EDM, UDP 매핑 유지 시간, PCP 응답 여부 |
| E4 | Bitcoin/geth NAT 동작 | regtest/devnet 노드를 NAT 컨테이너 뒤에 두고 `-natpmp`, geth `--nat pmp/extip` 효과 확인(라우터에 NAT-PMP 데몬 필요, 예: miniupnpd) | 들어오는 연결 수, 광고 주소 |
| E5 | 릴레이 부하 | Relay v2 릴레이 1대에 N쌍 예약, 직결 실패 비율별 릴레이 트래픽 | CPU·대역폭, 예약 거절률 |
| E6 | 이클립스 모의 | devnet에서 공격자 노드 다수(같은 /24, 같은 AS 흉내)로 피해 노드 주소록 오염 | 피해 노드 이웃 중 공격자 비율, 모니터링(D) 경보 여부 |
| E7 | IPv6 방화벽 | 컨테이너 IPv6 활성화, 라우터에 "들어오는 연결 차단" 규칙만 두고 동시 송신·PCP 효과 확인 | 성공률 |

### 12.3 측정 원칙
- 모든 실험은 `tcpdump`(test-plans 요구 사항과 동일)로 패킷을 남기고, 성공/실패 원인을 "주소 파악 실패 / 릴레이 예약 실패 / hole punch 실패"로 나눠 기록한다(Trautwein 외의 단계 구분과 맞춤).
- E3 실측은 개인 회선·단말 정보가 들어가므로 결과 공개 전에 IP를 익명화한다.
- 실험은 사용자 PC·컨테이너 안에서만 하고, 운영 서버(sudo 필요 설정 포함)는 건드리지 않는다.

### 12.4 단계별 일정(안)
1. 1주차: E0 실행, 문서화.
2. 2주차: E1·E2 라우터 시나리오 스크립트화.
3. 3주차: E3 국내 망 측정(휴대폰 3사).
4. 4주차: E4·E7, 결과로 응용 (A) 설계서 초안.
5. 이후: E5·E6, 응용 (B)(D) 설계.

---

## 13. 열린 질문

1. 국내 이통 3사의 LTE/5G 단말 주소 체계(사설 IPv4 + CGNAT? IPv6 단독 + NAT64?)와 NAT 매핑 방식은 무엇인가? 공개 자료가 없으므로 E3 측정이 필요하다.
2. 본 프로젝트 체인은 무엇 위에 만들 것인가? (Bitcoin류 자체 P2P / Ethereum 클라이언트 / libp2p 기반 / 허가형) — 선택에 따라 NAT 대응 방식이 크게 달라진다.
3. 릴레이 과금(B)에서 사용량 영수증 위조·공모를 어디까지 막을 수 있는가? 경제 모델과 법적 성격(intro.md 2번 결제·3번 펀딩과 겹침)은?
4. 릴레이·부트스트랩을 누가 운영하나? 운영 주체가 적으면 감시·검열·이클립스의 중심이 된다.
5. 개인 노드의 IP가 공개되는 것에 대한 개인정보 문제(국내 개인정보보호법 관점)는 어떻게 다루나? Tor/I2P 지원을 기본으로 할 것인가?
6. 모바일 노드는 배터리·데이터 요금 때문에 상시 노드가 어렵다. 경량 클라이언트 + 신뢰 게이트웨이 모델로 충분한가?
7. Ethereum discv5의 NAT hole punching 초안은 언제 표준이 될 것인가? (현재 master v5.1에는 없음)
8. AutoNAT v1/v2 판정이 서로 다를 때 처리 방법이 정해져 있지 않다는 지적(ProbeLab 감사)이 있다 — 자체 구현 시 어떤 기준을 쓸 것인가?
9. IPv6 이용률이 오히려 줄고 있는 한국 환경에서 "IPv6 우선" 전략(F)이 실제로 얼마나 도움이 되는가?
10. 오픈소스 라이선스: 서버부를 NetBird(AGPL)나 ZeroTier(일부 비자유)에 의존할 경우 배포 형태에 맞는가?
