# 07. NAT 통과 기능이 강하고 프로젝트 소유 공인 IP 노드가 필요 없는 오픈소스 체인·원장 조사

> 질문: "오픈소스인데 NAT 통과 기능이 높고 별도 공인 IP 노드가 필요 없는 체인은 어떤 것이 있는지 리서치해줘"
> 작성일: 2026-12-04 · 상태: 조사 초안(코드 없음)
> 선행 문서: `05-p2p-nat-routing.md`(NAT 개념, 기법, 측정, libp2p 70% 성공률 등). 여기서는 05에 있는 내용을 반복하지 않고 **"실제 노드 소프트웨어에서 무엇이 켜져 있는가"** 와 **"그래도 누군가 운영해야 하는 공인 구성요소는 무엇인가"** 에 집중한다.
> 표기 규칙: 링크는 조사 중 직접 열어 보거나 소스를 받아 확인한 것만 넣었다. "소스 확인"은 2026-12-04에 각 저장소 기본 브랜치를 `git clone --depth 1`로 받아 grep한 결과다. 활동 = GitHub `pushed_at`(2026-12-04 `gh api` 조회). 확인하지 못한 내용은 **(미확인)** 으로 표시했다.

---

## 1. 요약

### 1.1 정직한 답: "공인 IP 노드가 전혀 필요 없는 체인"은 없다

1. **도달 가능한 노드가 하나도 없는 P2P 망은 동작하지 않는다.** 처음 접속할 주소(부트스트랩)가 있어야 하고, NAT 뒤 노드 두 개가 서로 연결하려면 둘 다 연결할 수 있는 제3자(릴레이, 시그널링, hole punching 조정자)가 있어야 한다. 차이는 **그 공인 구성요소를 누가 운영하느냐**뿐이다.
   - 프로젝트(재단)가 운영: Holochain 부트스트랩/릴레이, Iron Fish 부트스트랩 노드, Holepunch HyperDHT 기본 부트스트랩 3대, n0의 iroh 공개 릴레이.
   - 커뮤니티가 운영: Ethereum·Bitcoin·Filecoin의 공인 IP 풀노드 수천 대. 그래서 이 망에서는 개인이 NAT 뒤에서도 검증자나 풀노드를 돌릴 수 있다. NAT 통과 기술이 좋아서가 아니라 **다른 사람의 공인 노드에 나가는 연결을 맺기 때문**이다.
   - 공용 익명망이 운영: Tor·I2P 자원봉사 릴레이. Bitcoin Core는 onion/I2P 주소로 **포트포워딩 없이 들어오는 연결까지** 받는다.
2. **libp2p를 쓰는 체인 대부분은 hole punching을 끄고 있다.** libp2p에 AutoNAT·Circuit Relay v2·DCUtR이 있어도 노드 소프트웨어에서 켜야 동작한다. 소스를 확인한 결과는 다음과 같다.
   - Lotus는 릴레이를 "eclipse attack vector"라며 항상 끈다.
   - Celestia, Prysm, op-node, Mina는 `DisableRelay()`를 쓴다.
   - Lighthouse, Lodestar, Teku, Nimbus, Forest에는 릴레이·DCUtR 구성이 없고 UPnP나 NAT-PMP만 있다.
   - Polkadot SDK의 기본 백엔드인 litep2p에는 relay·DCUtR·AutoNAT 프로토콜이 없다.
3. **블록체인 노드에서 NAT 통과가 실제로 기본 동작하는 사례는 적다.**
   - Iron Fish: 피어가 시그널링을 중계하는 WebRTC 방식이다. STUN은 Google과 Twilio 서버를 쓴다.
   - Spacemesh: hole punching은 기본으로 켜져 있지만 릴레이 클라이언트는 기본으로 꺼져 있다.
   - BSV Teranode: 설정 키로 켤 수 있다. 다만 라이선스가 BSV 전용이다.
   - Ethereum 쪽은 Lighthouse 팀이 "합의 계층 노드의 40% 이상이 NAT 뒤일 것"(근거 없는 추정이라고 본인이 명시)이라며 discv5.2 기반 hole punching을 2025-10부터 **이슈 단계에서 검토 중**이다.
4. **NAT 통과를 가장 잘하는 것은 체인이 아니라 범용 P2P 스택과 오버레이다.** HyperDHT(Holepunch), iroh, Holochain(kitsune2가 iroh 기반으로 바뀜), Tailscale/Headscale, NetBird, Nebula가 여기에 해당한다. 이들도 최소한 부트스트랩, 조정 서버, 릴레이 중 하나는 공인 주소에 둬야 한다.

### 1.2 이 프로젝트(퍼플넷, ADR 0001: 단독 운영 Besu)에 대한 추천

- **A안 (권장): Besu는 그대로 두고, 검증자 간 연결만 오버레이로 묶는다.** 공인 구성요소는 저가 VPS 1~2대(Nebula lighthouse+relay 또는 Headscale+내장 DERP)로 줄인다. 검증자 4대는 사무실·집·클라우드 어디서든 NAT 뒤에 둘 수 있다. 외부 검증자는 노드를 띄울 필요가 없다. 파일, 영수증, Bitcoin OTS 체크포인트로 검증한다(ADR 0001 결과 조항).
- **B안: 공인 IP를 0대로 줄이려면 Tailscale SaaS를 쓴다.** 조정 서버와 DERP를 Tailscale Inc.가 운영하므로 퍼플넷이 운영하는 공인 서버는 0대가 된다. 대신 특정 회사(벤더)에 의존한다. 상업적 이용 약관은 **(미확인)** 이다. 개발·시험 단계에 적합하다.
- **C안 (연구 트랙, 체인 교체가 아님): 사용자 기기 간 P2P 데이터는 iroh나 HyperDHT로 따로 전달한다.** IoT, 개인 PC, 원본 파일 교환이 대상이다. 체인 합의는 A안 Besu에 맡기고, 기기 간 데이터 전송만 NAT 친화 스택이 담당한다. 체인을 libp2p 계열(Substrate, CometBFT 등)로 바꿔도 NAT 문제가 저절로 풀리지 않는다는 점이 이번 조사의 핵심 결과다(§3).

---

## 2. 평가 기준

| 기준 | 질문 | 왜 중요한가 |
|---|---|---|
| ① NAT 통과 기능의 실제 활성 여부 | 라이브러리에 있는가가 아니라 노드 바이너리에서 기본으로 켜져 있는가 | libp2p 체인 대부분이 끄고 있음(§3) |
| ② 기법 | UPnP/NAT-PMP(공유기 의존), hole punching(DCUtR, WebRTC ICE, 자체 UDP), 릴레이, 익명망(Tor/I2P) | CGNAT에서는 UPnP/PMP가 소용없음(05 §2.4) |
| ③ 여전히 필요한 공인 구성요소 | 부트스트랩, 릴레이/TURN/DERP, STUN, 시그널링, 조정 서버 | "누가 운영하나"가 질문의 본질 |
| ④ 운영 주체 | 프로젝트 / 커뮤니티 / 공용망(Tor, I2P) / 상용 벤더 | 단독 운영인 퍼플넷은 커뮤니티 노드에 기대기 어려움 |
| ⑤ 역할 | 검증자·풀노드가 NAT 뒤에서 **들어오는 연결 없이** 역할을 다 할 수 있는가 | 경량 클라이언트만 되는 것과 다름 |
| ⑥ 라이선스·활동 | OSI 오픈소스인가, 최근 유지보수되는가 | 프로젝트는 Apache-2.0 공개 저장소(ADR 0004) |

"NAT 뒤에서 가능"의 뜻을 둘로 나눈다.
- **(가) 나가는 연결만으로 참여**: 공인 노드가 하나라도 있으면 거의 모든 체인에서 가능하다. 들어오는 연결은 받지 못하므로 망 전체의 연결성에는 기여하지 못한다.
- **(나) NAT 뒤끼리 직결 또는 들어오는 연결 수용**: hole punching, 릴레이, 익명망이 필요하다. 이번 조사의 실제 관심사는 이쪽이다.

---

## 3. 후보 비교표

라이선스는 GitHub API 값이고, `NOASSERTION`/`none`이면 LICENSE 파일이나 Cargo.toml을 직접 확인해 적었다. ●는 기본으로 켜짐, ◐는 옵션이나 부분 지원, ○는 없음 또는 명시적으로 끔을 뜻한다.

### 3.1 블록체인 노드

| 이름 | 링크 | 라이선스 | 활동 | 전송/발견 | NAT 통과(실제 기본) | 여전히 필요한 공인 구성요소 | 검증자/풀노드 NAT 뒤? | 근거 |
|---|---|---|---|---|---|---|---|---|
| Filecoin Lotus | https://github.com/filecoin-project/lotus | MIT/Apache-2.0 이중(API NOASSERTION) | 2026-12-04 | go-libp2p, Kademlia DHT | ○ 릴레이 항상 끔("eclipse attack vector"), ◐ UPnP(`DisableNatPortMap`로 끌 수 있음), AutoNAT 서비스 제공 | 커뮤니티 공인 노드, 재단 부트스트랩 | (가)만. 스토리지 제공자는 공인 주소 필요 **(미확인)** | `node/modules/lp2p/relay.go`, `nat.go`, `builder_chain.go` 소스 확인 |
| Filecoin Forest | https://github.com/ChainSafe/forest | Apache-2.0 | 2026-12-03 | rust-libp2p | ◐ AutoNAT(상태 판정) + UPnP, ○ relay/DCUtR 없음 | 위와 같음 | (가) | `src/libp2p/discovery.rs` 소스 확인 |
| Polkadot SDK (Substrate) | https://github.com/paritytech/polkadot-sdk | 크레이트별 GPL-3.0(+예외)/Apache-2.0 **(크레이트별 미확인)** | 2026-12-03 | 기본 백엔드 litep2p(`default_value_t = NetworkBackendType::Litep2p`), 구 libp2p 백엔드 선택 가능 | ○ litep2p 프로토콜은 ping, identify, kad, bitswap, mDNS뿐이고 relay·DCUtR·AutoNAT 없음. libp2p 백엔드에도 해당 구성 없음 | 체인별 부트노드, 검증자는 `--public-addr` 등으로 도달 가능 주소 광고 **(관행, 미확인)** | (가). 검증자의 NAT 뒤 운영은 비권장 **(미확인)** | `substrate/client/cli/src/params/network_params.rs`, litep2p `README.md`(https://github.com/paritytech/litep2p) |
| Lighthouse (ETH 합의) | https://github.com/sigp/lighthouse | Apache-2.0 | 2026-12-04 | rust-libp2p + discv5 | ◐ UPnP 기본 켜짐(`upnp_enabled: true`), ○ relay/DCUtR 없음. hole punching은 이슈 #8262에서 검토 중 | 커뮤니티 공인 노드 다수 | (가) 가능. 홈 스테이커가 실제로 NAT 뒤에서 검증함 | `lighthouse_network/src/config.rs`, https://github.com/sigp/lighthouse/issues/8262 |
| Prysm | https://github.com/OffchainLabs/prysm | GPL-3.0 | 2026-12-04 | go-libp2p + discv5 | ◐ `--enable-upnp`(기본 꺼짐), ◐ `--relay-node`(릴레이 주소 광고, 미설정 시 `DisableRelay()`), ○ DCUtR 없음 | 위와 같음 | (가) | `beacon-chain/p2p/options.go`, `cmd/flags.go` |
| Teku | https://github.com/Consensys-Incorporated/teku | Apache-2.0 | 2026-12-04 | jvm-libp2p + discv5 | ◐ UPnP(`networking/nat` 모듈), ○ relay/DCUtR 없음 | 위와 같음 | (가) | 소스 확인 |
| Lodestar | https://github.com/ChainSafe/lodestar | Apache-2.0 | 2026-12-04 | js-libp2p + discv5 | ○ 의존성에 circuit-relay·dcutr·autonat 없음(services는 identify 등) | 위와 같음 | (가) | `packages/beacon-node/package.json`, `src/network/libp2p/index.ts` |
| Nimbus | https://github.com/status-im/nimbus-eth2 | MIT/Apache-2.0 이중 | 2026-12-04 | nim-libp2p + discv5 | ◐ `--nat` = any/none/upnp/pmp/extip, ○ relay/hole punching 미사용 | 위와 같음 | (가) | `beacon_chain/conf.nim` |
| Celestia (celestia-node) | https://github.com/celestiaorg/celestia-node | Apache-2.0 | 2026-12-03 | go-libp2p(TCP/QUIC/WebTransport/WebRTC/WS) | ◐ UPnP(`NATPortMap()`), ○ `DisableRelay()`. 브리지·풀노드만 NAT 서비스 제공 | 브리지 노드(공인), 검증자는 celestia-app(CometBFT) | 라이트 노드는 (가). 서버 노드 상당수가 NAT 문제를 겪는다는 ProbeLab 관측(§6) | `nodebuilder/p2p/host.go` |
| Mina | https://github.com/MinaProtocol/mina | Apache-2.0 | 2026-12-04 | go-libp2p 헬퍼(TCP) | ◐ UPnP(`NATPortMap()`), ○ `DisableRelay()` | 시드 노드 | (가) | `src/app/libp2p_helper/src/codanet.go` |
| OP Stack op-node | https://github.com/ethereum-optimism/optimism | MIT | 2026-12-03 | go-libp2p + discv5 | ◐ `--p2p.nat`(PMP/UPnP, AutoNAT 서비스), ○ `DisableRelay()` | 시퀀서와 공인 피어 | (가). 블록 생산은 시퀀서 | `op-node/p2p/host.go`, `op-node/flags/p2p_flags.go` |
| Spacemesh | https://github.com/spacemeshos/go-spacemesh | MIT | 2025-11-20(기본 브랜치 마지막 커밋 2025-05, 활동 저조) | go-libp2p | ● `EnableHolepunching: true`(기본), ◐ 릴레이 클라이언트 `relay`는 기본 꺼짐, 전용 relay 노드 모드(`node/relay.go`)와 relay 서버 자원 한도 내장 | 공인 relay 노드(누가 운영하는지 **미확인**), 부트노드 | (나)에 가장 근접한 설계. 실제 성공률 자료 없음 | `p2p/host.go`, `node/relay.go` |
| Iron Fish | https://github.com/iron-fish/ironfish | MPL-2.0 | 2026-10-30 | WebSocket + **WebRTC**(node-datachannel) | ● NAT 뒤 노드끼리 WebRTC 직결. 시그널링은 양쪽과 연결된 **기존 피어가 중계**(`MAX_WEBRTC_BROKERING_ATTEMPTS = 5`) | STUN 기본값 `stun.l.google.com:19302`, `global.stun.twilio.com:3478`(제3자), 부트스트랩 `1.main.bn.ironfish.network`, `2.main.bn.ironfish.network`(프로젝트), TURN 기본값 없음 | (나) 가능. PoW 체인이라 검증자 개념 없음. 양쪽 symmetric NAT이면 TURN이 없어 실패할 것으로 추정 **(추론)** | `src/network/peers/peerManager.ts`, `connections/webRtcConnection.ts`, `fileStores/config.ts`, `networks/definitions/mainnet.ts` |
| BSV Teranode | https://github.com/bsv-blockchain/teranode | Open BSV License v6(BSV 전용, OSI 아님) | 2026-12-03 | go-libp2p | ◐ 설정 키 `p2p_enable_nat_service`, `p2p_enable_nat_port_map`, `p2p_enable_hole_punching`, `p2p_enable_relay`. 기본값은 문서에 없음 **(미확인)** | 문서상 공인 IP·포트(9905) 권장 | 문서가 공인 도달성을 권장함 | https://bsv-blockchain.github.io/teranode/P2P_NAT_TRAVERSAL |
| Massa | https://github.com/massalabs/massa | 자체 "Massa License Terms"(OSI 여부 **미확인**) | 2026-11-26 | 자체 TCP 프로토콜 | ○ `routable_ip`(선택)만 있음, UPnP나 hole punching 없음 | 부트스트랩 노드 | (가) **(스테이킹 노드 요구 사항 미확인)** | `massa-protocol-exports/src/settings.rs` |
| IOTA (Rebased) | https://github.com/iotaledger/iota | Apache-2.0 | 2026-12-03 | anemo(QUIC) **(문서 근거, 소스 미확인)** | ○ 문서는 포트 8084 개방과 외부 주소 설정을 요구 | `access-N.r.mainnet.iota.cafe` 시드(재단) | (가) 풀노드. 검증자는 공인 주소 **(미확인)** | https://docs.iota.org/operator/full-node/configs/network |
| CometBFT (Cosmos) | https://github.com/cometbft/cometbft | Apache-2.0 | 2026-11-30 | 자체 MConnection(TCP), PEX | ○ UPnP 코드 없음, `external_address`·`seeds`·`persistent_peers`만 있음 | 시드·센트리 노드(공인) | 검증자는 **센트리 구조**로 사설망에 두고 나가는 연결만 맺는 것이 관행 **(관행, 문서 링크 미확인)** | `config/toml.go` |
| Hyperledger Besu | https://github.com/besu-eth/besu (hyperledger/besu 조회 시 이 주소로 연결됨) | Apache-2.0 | 2026-12-04 | devp2p(RLPx) + discv4/v5 | ◐ `--nat-method` = AUTO(기본, 컨테이너면 DOCKER 아니면 NONE)/UPNP/UPNPP2PONLY/DOCKER/NONE. hole punching 언급 없음 | 부트노드 또는 static-nodes(공인) | (가). QBFT 검증자가 NAT 뒤에서 나가는 연결만으로 합의에 참여할 수 있는지 **(미확인, 실험 E-1)** | https://docs.besu-eth.org/public-networks/how-to/connect/specify-nat |
| go-ethereum | https://github.com/ethereum/go-ethereum | LGPL-3.0 | 2026-12-04 | devp2p + discv4/v5 | ◐ `--nat any/none/upnp/pmp/extip/stun`(05 §3). discv5 hole punching은 devp2p PR #227 초안 상태 | 커뮤니티 공인 노드 | (가) | 05 §3 |
| Hyperledger Fabric | https://github.com/hyperledger/fabric | Apache-2.0 | 2026-12-02 | gRPC + gossip | ○ `peer.gossip.externalEndpoint`가 없으면 "다른 조직에 알려지지 않음" | 오더러와 앵커 피어(도달 가능 주소) | 조직 간 통신에는 도달 가능한 엔드포인트가 필요 | `sampleconfig/core.yaml`(https://github.com/hyperledger/fabric) |
| Bitcoin Core + Tor/I2P | https://github.com/bitcoin/bitcoin | MIT | 2026-12-03 | TCP + onion/I2P/CJDNS | ● `-listen`이면 onion 서비스 자동 생성(`-listenonion`, Tor 제어 포트 필요). I2P는 `-i2psam` 설정 시 `-i2pacceptincoming` 기본 켜짐 | Tor/I2P 자원봉사 릴레이(공용망), DNS seed | **(나) 가능**: 포트포워딩 없이 들어오는 연결 수용 | https://github.com/bitcoin/bitcoin/blob/master/doc/tor.md , `doc/i2p.md` |
| Monero + Tor/I2P | https://github.com/monero-project/monero | BSD-3 계열 | 2026-12-03 | TCP + Tor/I2P(트랜잭션만) | ◐ `--tx-proxy`, `--anonymous-inbound`는 **트랜잭션 전파 전용**. 블록 동기화는 IPv4(clearnet) | clearnet 공인 노드 + Tor/I2P | (가). 익명망만으로는 동기화 불가(문서 명시) | `docs/ANONYMITY_NETWORKS.md` |

### 3.2 원장형·범용 P2P 스택 (체인이 아님)

| 이름 | 링크 | 라이선스 | 활동 | 전송/발견 | NAT 통과(실제 기본) | 여전히 필요한 공인 구성요소 | 풀 참여 NAT 뒤? | 근거 |
|---|---|---|---|---|---|---|---|---|
| Holochain / kitsune2 | https://github.com/holochain/kitsune2 , https://github.com/holochain/holochain | kitsune2 Apache-2.0(Cargo.toml), holochain CAL-1.0 | 2026-12-02 / 12-03 | **iroh**(`crates/transport_iroh`) + 부트스트랩 HTTP 서버(iroh relay 내장) | ● iroh hole punching + 릴레이 대체 경로. 0.7부터 tx5/WebRTC 설정(`signalUrl`, `iceUrls`)을 받지 않음 | 부트스트랩+릴레이 서버(TLS 도메인, 443/TCP, 7842/UDP). 재단 공개 서버 `dev-test-bootstrap2.holochain.org`는 "프로덕션 부적합" | (나) 가능. 모든 노드가 동등한 에이전트 | https://developer.holochain.org/resources/howtos/running-network-infrastructure/ |
| Holepunch HyperDHT / Hyperswarm | https://github.com/holepunchto/hyperdht | MIT | 2026-12-02 | UDP DHT(dht-rpc) + Noise | ● 기본 UDP hole punching(랜덤 포트 펀칭 포함, `randomPunchInterval`). 기본 설정에서는 릴레이하지 않음 | 기본 부트스트랩 3대 `node1~3.hyperdht.org:49737`(Holepunch가 "on behalf of the commons" 운영). 격리망은 포트가 열린 persistent 노드 1개 이상 필요 | (나) 가능. 양쪽 랜덤화 NAT이면 제3 피어 중계 필요(Pears 문서, 검색 결과로 확인) | `README.md` 84, 129, 325~337행 |
| iroh (n0) | https://github.com/n0-computer/iroh | Apache-2.0/MIT | 2026-12-03 | QUIC, 공개키 다이얼 | ● hole punching, 실패 시 relay | n0 공개 릴레이는 무료지만 rate limit이 있고 "개발·시험용". 프로덕션은 유료 Shared/Dedicated 또는 자체 호스팅 | (나) | https://docs.iroh.computer/concepts/relays |
| Radicle (heartwood) | https://github.com/radicle-dev/heartwood | Apache-2.0 | 2026-12-03 | 자체 gossip(TCP), 선택 Tor | ○ hole punching 없음, ◐ `tor` 기능 플래그. 기본 시드 `iris.radicle.network`, `rosa.radicle.network`(+onion 주소) | 공인 시드 노드(프로젝트) | (가) 나가는 연결로 시드와 동기화 | `crates/radicle/src/node/config.rs` |
| Secure Scuttlebutt | https://github.com/ssbc/ssb-server | 표기 없음 | **2022-06-17**(사실상 정체) | 친구 간 복제, pub/room | ○ (pub·room 서버가 중계) | pub/room 서버(공인) | (가) **(세부 미확인)** | GitHub 메타데이터 |
| Nostr | https://github.com/nostr-protocol/nips | 표기 없음 | 2026-12-02 | 클라이언트→릴레이(WebSocket) | 해당 없음(P2P 아님) | 릴레이 서버(공인, 누구나 운영) | 클라이언트는 NAT 무관, 릴레이는 공인 필요 | 프로토콜 구조 |
| Swarm Bee | https://github.com/ethersphere/bee | BSD-3-Clause | 2026-12-02 | libp2p | ◐ UPnP(문서는 보안 위험이라며 끄기를 권장), `--nat-addr`. relay/hole punching 언급 없음 | 공인 Bee 노드 | (가) "outgoing만으로 동작" 가능하나 참여·보상에 불리 | https://docs.ethswarm.org/docs/bee/installation/connectivity |

Nym은 믹스넷(익명 전송)이고 NAT 통과 원장으로 쓸 대상이 아니어서 제외했다. Autonomi(구 Safe Network)는 커뮤니티 포럼에서 "home-network" 모드와 relay 대체 경로가 논의된다(https://forum.autonomi.community/t/optimal-firewall-rules-for-port-forwarded-nodes/41155 검색 결과). 그러나 공식 저장소와 문서를 열어 확인하지 못해 표에서 뺐다 **(미확인)**.

---

## 4. 후보별 상세

### 4.1 libp2p 체인: 라이브러리에 있다고 켜져 있는 것은 아니다

- **Lotus.** `node/modules/lp2p/relay.go`의 `NoRelay()`에 `// always disabled, it's an eclipse attack vector`라고 적혀 있다. 릴레이 경유 연결을 eclipse(05 §6) 공격 경로로 보고 막은 것이다. AutoNAT **서비스**(남의 도달성 판정을 도움)와 UPnP는 켠다. → NAT 뒤 Lotus는 나가는 연결로 동기화한다.
- **Celestia.** `nodebuilder/p2p/host.go`가 `NATPortMap()`과 `DisableRelay()`를 쓰고 "All node types except light ... will enable NATService"라고 적었다. 전송은 TCP, QUIC, WebTransport, WebRTC, WS로 다양하다. 그러나 WebRTC가 있어도 릴레이가 없으면 DCUtR은 시작할 수 없다(05 §4, ProbeLab).
- **Ethereum 합의 클라이언트 5종** 모두 릴레이·DCUtR이 꺼져 있거나 없다. Lighthouse 이슈 #8262(2025-10-22, open)의 논지는 이렇다.
  - libp2p 릴레이 방식은 "discv5가 릴레이 노드를 구분하지 못해" 새 발견 경로가 필요하고 eclipse 분석을 어렵게 한다.
  - 그래서 discv5.2(devp2p PR #227 초안, sigp/discv5 `discv5.2` 브랜치 시험 구현)로 UDP hole punching을 먼저 하고, libp2p 연결로의 확장은 "future work"로 남긴다.
  - 이슈 본문은 NAT 뒤 노드가 "> 40%"라는 추정을 "pulling a number out of the air"(근거 없이 짐작)라고 밝힌다. NAT 뒤 노드가 공인 노드에 인바운드 요청을 몰아준다는 관찰도 있다.
- **Polkadot SDK.** 기본 백엔드가 litep2p로 바뀌었다. litep2p README의 지원 프로토콜은 ping, identify, kad, bitswap, mDNS, 알림, 요청-응답이고 relay·DCUtR·AutoNAT은 없다. 전송에 WebRTC가 있지만 Substrate는 `force_enable_webrtc` 옵션으로만 노출한다. NAT 통과용으로 기본 쓰이는지는 **(미확인)** 이다.
- **Spacemesh**만이 hole punching을 기본으로 켠다(`EnableHolepunching: true`).
  - relay 서버 자원 한도도 코드에 들어 있다. TTL 20분, 예약 512개, 연결당 2분, 128KiB, IP당 8개, ASN당 32개 예약.
  - 다만 일반 노드의 릴레이 클라이언트(`relay`)는 기본으로 꺼져 있다. 그래서 일반 노드끼리는 hole punching 시작점인 릴레이 경유 연결이 생기지 않을 가능성이 높다 **(추론)**.
  - 저장소 활동이 2025년 이후 크게 줄었다.

### 4.2 Iron Fish: 체인 노드에서 NAT 통과가 기본 동작하는 드문 사례

- 노드는 공인 주소가 있으면 WebSocket을 받고, NAT 뒤 노드끼리는 **WebRTC 데이터 채널**로 연결한다.
- 시그널링 서버가 따로 없다. 두 노드가 함께 연결된 피어가 `SignalRequest`/`Signal` 메시지를 중계한다(brokering, 최대 5회 시도).
- 주소 확인용 STUN은 기본값이 Google과 Twilio 공용 서버다. **제3자 인프라에 의존**하며 바꿀 수 있다(`p2pStunServers`).
- 메인넷 부트스트랩 2대는 프로젝트 도메인이다. TURN 기본값이 없으므로 양쪽이 symmetric NAT이면 직결이 안 될 것이다 **(추론)**.
- 시사점: 체인 P2P에 WebRTC를 넣으면 "피어가 시그널링을 중계한다"는 방식으로 별도 시그널링 서버를 없앨 수 있다. 그래도 **도달 가능한 피어 일부와 STUN**은 남는다.

### 4.3 Bitcoin Core / Monero over Tor·I2P

- **Bitcoin Core**는 공인 IP와 포트포워딩 없이 들어오는 연결을 받는 가장 성숙한 방법이다.
  - 동작: `-listen` 상태에서 Tor 제어 포트에 접근할 수 있으면 onion 서비스를 자동으로 만든다(`-listenonion`). I2P는 SAM 프록시를 통해 듣는다(`-i2psam`, `-i2pacceptincoming` 기본 켜짐).
  - 공용망 운영자: Tor·I2P 자원봉사 릴레이.
  - 성능: i2p.md는 "터널 생성 대기로 연결 지연"과 "I2P만으로 초기 동기화(IBD)는 매우 느릴 수 있음"을 명시한다. Tor IBD 속도 수치는 **(미확인)** 이다.
  - 프라이버시: clearnet과 onion을 함께 쓰면(`-discover`) 트래픽 분석으로 두 주소가 연결될 수 있다. 다중망 브리지 노드는 eclipse 저항에 유리하지만 신원이 연결될 수 있다(tor.md).
  - 31.0부터 망 이름 `tor`가 `onion`으로 바뀌었다(tor.md).
- **Monero**는 Tor/I2P를 **트랜잭션 전파에만** 쓴다. 문서는 "익명망 전용 접속은 현재 지원하지 않음"이라고 명시하고, 블록 동기화는 IPv4로 한다. → NAT 통과 수단으로는 Bitcoin보다 약하다.
- **퍼플넷 관점:** Besu(devp2p)에는 Tor/onion 지원이 없다 **(문서에서 찾지 못함)**. 그래서 이 방식은 Bitcoin OTS 앵커를 검증하는 쪽에만 쓸 수 있다(예: 외부 검증자의 Bitcoin 노드를 Tor로 운영).

### 4.4 CometBFT, Besu, Fabric (기준선)

- 세 스택 모두 hole punching이 없다. 대신 **"검증자는 숨기고, 공인 노드가 대신 받는다"** 는 운영 패턴이 있다.
- CometBFT의 센트리 노드 구조: 검증자는 사설망에서 센트리에만 나가는 연결을 맺는다. Besu도 원리상 같다. 검증자가 `static-nodes`로 공인 노드에 나가는 연결을 맺으면 들어오는 연결 없이 피어링된다.
- **QBFT 합의 메시지가 검증자끼리 직접 연결되지 않아도 중계되는지**는 이번에 확인하지 못했다 **(미확인)** → §9 실험 E-1.
- Fabric은 `externalEndpoint`가 없으면 다른 조직에 노출되지 않는다. 조직 간에는 도달 가능한 엔드포인트가 필수다.
- Besu 문서는 `docs.besu-eth.org`로, 저장소는 `besu-eth/besu`로 옮겨졌다(2026-12-04 확인). ADR 0001의 "Hyperledger Besu" 표기와 문서 링크는 갱신이 필요할 수 있다.

### 4.5 Holochain, HyperDHT, iroh, Radicle

- **Holochain**은 NAT 친화성으로는 가장 체계적인 "원장형" 스택이다.
  - kitsune2 전송이 iroh로 바뀌었고, 부트스트랩 서버가 iroh relay를 내장한다.
  - 공식 문서가 공개 테스트 서버를 "프로덕션 부적합(저대역, 가동 보장 없음)"이라 하고, 자체 서버도 "probably isn't ready for production use"라고 한다. **공인 서버 1대는 사실상 앱 운영자 몫**이다.
  - 앱마다 DHT를 따로 갖는 에이전트 중심 구조다. EVM 컨트랙트·에스크로 상태머신(ADR 0001)과는 모델이 다르다.
- **HyperDHT**는 "집 컴퓨터에서 서버를 돌려도 DHT가 UDP hole punching을 해 준다"(README)는 설계다.
  - 기본 부트스트랩 3대는 Holepunch가 공용으로 운영한다.
  - 격리망을 만들려면 포트가 열린 persistent 노드가 1개 이상 필요하다. 노드가 persistent로 바뀌는 데 약 30분이 걸린다.
  - 공개된 hole punching 성공률은 찾지 못했다.
- **iroh**는 05 §4에서 다뤘다. 이번에 추가로 확인한 사항: n0 공개 릴레이는 "개발·시험용"이고, 프로덕션은 유료 릴레이나 자체 호스팅을 권한다. 릴레이는 종단 간 암호화된 트래픽을 읽을 수 없다.
- **Radicle**은 NAT 통과 없이 공인 시드(iris, rosa)에 나가는 연결로 동기화한다. Tor는 빌드 기능 플래그로 지원한다.

---

## 5. 오버레이 방식 비교 (Besu는 그대로 두고 연결 계층만 교체)

| 오버레이 | 남는 공인 구성요소 | 저가 VPS로 충분? | 공용·커뮤니티 인프라 사용 | 라이선스(서버부) | 비고 |
|---|---|---|---|---|---|
| **Nebula** | lighthouse(UDP 4242, 고정 IP). NAT 뒤끼리 실패 시 relay 노드(`am_relay: true`, v1.6.0+, "공인 IP와 인바운드 UDP 허용" 필요) | **예**. 문서상 "very few compute resources", 월 5달러 droplet 사례 | 없음(전부 자체 운영) | MIT | 인증서 기반 상호 인증. `use_relays` 기본 켜짐 |
| **Headscale (+Tailscale 클라이언트)** | Headscale 조정 서버. 내장 DERP는 기본 꺼짐(`derp.server.enabled: true`로 켬, STUN UDP 3478) | 예 **(사양 수치 미확인)** | 켜면 Tailscale 공개 DERP 맵과 **함께** 사용(기본). `derp.urls: []`로 자체 DERP만 쓰면 단일 장애점 | BSD-3-Clause | 05에 Tailscale 직결 ">90%" 자사 지표 |
| **Tailscale SaaS** | 없음(조정·DERP 모두 Tailscale Inc.) | 해당 없음 | 상용 벤더 | 클라이언트 BSD-3, 조정 서버 비공개 | 퍼플넷 소유 공인 서버 0대. 벤더 의존과 약관 **(미확인)** |
| **NetBird** | management, signal, relay(QUIC, WS 443 대체 경로), STUN, (선택) coturn | 예 **(미확인)** | NetBird 클라우드 선택 가능 | management/signal/relay/combined는 **AGPLv3** | 문서상 "P2P 실패 시 relay로 폴백", 수치 없음 |
| **ZeroTier** | 루트 서버(planet). 기본 루트는 ZeroTier Inc. 운영 | 자체 moon은 "더 이상 권장하지 않음, SLA 미지원" | 회사 루트에 의존 | 대부분 MPL, `nonfree/` 비자유(05 §7) | 자체 루트를 쓰면 공용 루트 노드와 분리되고 모바일 앱은 커스텀 루트 미지원 |
| **WireGuard + iroh** | iroh relay(자체 또는 n0 유료) | 예 | n0 공개 릴레이는 개발용만 | Apache/MIT | 기성 제품 대신 직접 조립 필요 **(조사 범위 밖)** |

정리하면 다음과 같다.
- 공인 구성요소가 가장 적고 라이선스가 깔끔한 조합은 **Nebula(lighthouse+relay를 VPS 1대에)** 와 **Headscale(+내장 DERP)** 이다.
- 단일 장애점을 피하려면 서로 다른 사업자의 VPS 2대에 둔다. Nebula는 lighthouse를 여러 대 지정할 수 있다 **(문서의 `lighthouse.hosts` 목록 기준)**.
- 오버레이 조정 서버가 멈춰도 **이미 맺은 터널은 유지되는지**는 제품마다 다르다 **(미확인)**. 운영 전에 시험해야 한다.

---

## 6. 측정 자료 (05 §5에 더하는 것)

| 대상 | 내용 | 출처 |
|---|---|---|
| Ethereum 합의 계층 NAT 비율 | Lighthouse 개발자가 "> 40%"로 추정. 본인이 근거 없는 추정이라고 명시 | https://github.com/sigp/lighthouse/issues/8262 |
| Ethereum discv5 도달 가능 노드 | 2026-12-03 8,216개, 2026년 평균 8,112개. **도달 가능한 것만 셈**(NAT 뒤 미포함) | https://probelab.io/ethereum/discv5/ |
| Celestia 서버 노드 | Nebula 크롤러는 약 80~90개, ants(수동 관측)는 150개 이상의 DHT 서버 노드를 봄 → 상당수가 NAT 때문에 연결성 문제를 겪는 것으로 해석(2025-03-07) | https://probelab.io/blog/monitoring-celestia-light-nodes/ |
| iroh 직결 비율 | "roughly 9 out of 10 networking conditions"(자사 문서) | https://docs.iroh.computer/concepts/relays |
| HyperDHT·Iron Fish·Spacemesh hole punching 성공률 | **공개 자료를 찾지 못함** | — |
| libp2p DCUtR, IPFS NAT 91%, Tailscale >90% | 05 §4, §5 참고(반복하지 않음) | 05 |

해석: 체인별 NAT 통과 성공률을 측정한 공개 자료는 사실상 libp2p/IPFS뿐이다. "NAT 통과가 강한 체인"이라는 주장을 숫자로 뒷받침할 수 있는 체인은 이번 조사에서 찾지 못했다.

---

## 7. 퍼플넷 관점 추천과 트레이드오프

퍼플넷의 전제는 ADR 0001(단독 운영, Besu QBFT 검증자 4대, Bitcoin OTS 체크포인트 필수), ADR 0002(원화 과금), 보안링스·워크그래피 서비스 연동이다.

### 7.1 핵심 관찰
1. **단독 운영 체인에서 NAT 문제는 "퍼플넷 검증자 4대끼리"의 문제일 뿐이다.** 외부 사용자와 검증자는 체인 노드에 들어오는 연결을 받을 필요가 없다. 퍼플넷 공개 RPC나 읽기 전용 노드에 **나가는 연결**만 하면 되고, 최종 검증은 파일, 영수증, Bitcoin 체크포인트로 한다.
2. 그래서 "NAT 통과가 강한 체인으로 바꾸기"는 문제에 비해 대가가 크다. EVM 컨트랙트 자산, Web3Signer, Safe 멀티시그 구성(architecture §4)을 버려야 한다. 얻는 것도 적다. 대부분의 체인이 결국 공인 노드에 기대기 때문이다(§3).
3. 사용자 기기가 서로 연결돼야 하는 기능은 체인 합의와 분리하는 편이 맞다. 대상은 IoT 고객관리, 원본 파일 P2P 전송, 워크그래피의 작업물 교환 등이다.

### 7.2 추천안

| 안 | 구성 | 퍼플넷 소유 공인 서버 | 장점 | 단점·위험 |
|---|---|---|---|---|
| **A (권장)** | Besu QBFT 4대 + Nebula(또는 Headscale). lighthouse/relay(또는 조정+DERP)를 서로 다른 사업자 VPS 2대에 둠. 검증자는 GCP, 사무실, 개발자 PC 등 NAT 뒤 어디든 가능 | 1~2대(VPS, 저사양) | Besu와 컨트랙트 그대로 사용. 검증자 위치 분산. 오버레이 인증으로 P2P 포트를 인터넷에 노출하지 않음 | 오버레이 서버가 운영 중심이 됨. 조정 서버 장애 시 동작 시험 필요. 키(Nebula CA 등) 관리 추가 |
| **B** | Besu + Tailscale SaaS | 0대 | 공인 IP 운영 부담 없음, 설치 빠름 | 벤더 의존, 상업 약관·요금 **(미확인)**, 공개 저장소 문서에 특정 상용 서비스를 전제로 두게 됨 |
| **C (연구 트랙)** | 체인은 A 유지. 기기 간 데이터는 iroh(자체 relay) 또는 HyperDHT(자체 부트스트랩)로 전송하고, 결과 해시만 체인·EAS에 기록 | relay·부트스트랩 1대 | 05 §11 (A)(E)(G) 아이디어와 연결. 브라우저·모바일까지 확장 가능 | 새 스택 학습. HyperDHT 성공률 자료 없음. 릴레이 과금(05 §11 B)을 하려면 별도 설계 필요 |

택하지 않은 선택지:
- **Holochain으로 교체**: NAT 친화성은 가장 좋지만 EVM·에스크로 모델과 맞지 않고, 공식 문서가 자체 인프라를 "프로덕션 준비 전"이라고 한다.
- **Substrate/CometBFT로 교체**: NAT 측면에서 Besu보다 나은 점이 없다(§3).
- **Iron Fish식 WebRTC를 Besu에 이식**: devp2p 수정이 필요하고 유지보수 부담이 크다.

### 7.3 A안 연결 구조

```mermaid
flowchart LR
  subgraph VPS["공인 구성요소(VPS 2대, 서로 다른 사업자)"]
    L1[Nebula lighthouse+relay #1]
    L2[Nebula lighthouse+relay #2]
  end
  V1[검증자1 GCP] -- 오버레이 터널 --> L1
  V2[검증자2 사무실 NAT] -- 오버레이 터널 --> L1
  V3[검증자3 다른 회선 NAT] -- 오버레이 터널 --> L2
  V4[검증자4 클라우드B] -- 오버레이 터널 --> L2
  V1 <-. hole punching 직결 / 실패 시 relay .-> V2
  RPC[읽기 전용 노드 + 공개 RPC] --- V1
  U[외부 검증자·사용자] -- 나가는 HTTPS만 --> RPC
  V1 -- 머클 루트 --> OTS[(OpenTimestamps → Bitcoin)]
```

### 7.4 보안 트레이드오프 (05 §6 원칙 적용)
- 오버레이 조정 서버, lighthouse, DERP는 새 공격 대상이다. 관리 포트는 공개하지 않고, 접근 제어와 감사 로그(보안링스 모니터링 연동 후보)를 둔다.
- Lotus가 릴레이를 끈 이유(eclipse)는 **허가형 + 오버레이 인증서** 구조에서는 크게 줄어든다. 오버레이 밖 노드는 애초에 피어가 될 수 없기 때문이다. 다만 relay 노드를 장악당하면 트래픽 분석과 차단은 가능하다.
- AGPL(NetBird 서버부)과 비자유(ZeroTier `nonfree/`) 구성요소는 Apache-2.0 공개 저장소(ADR 0004)에 넣지 않는다. 운영 의존성으로만 두거나 피한다.

---

## 8. 열린 질문

1. **Besu QBFT 검증자 중 일부가 나가는 연결만 가능할 때(직접 연결이 없는 검증자 쌍이 있을 때) 합의 메시지가 다른 검증자를 거쳐 중계되는가?** 중계되면 오버레이 없이 "공인 검증자 1대 + NAT 뒤 3대" 구성도 가능하다. 단일 장애점은 생긴다.
2. Nebula와 Headscale은 조정 서버(lighthouse)가 다운됐을 때 기존 터널을 얼마나 유지하는가? 재시작한 노드는 다시 연결할 수 있는가?
3. 국내 이통 3사·가정 회선에서 Nebula/Tailscale 직결 비율은 얼마인가? 05 실험 E3와 묶어 측정한다.
4. Tailscale SaaS를 상업 서비스 인프라로 쓸 때 약관과 요금 조건은 무엇인가? 공개 저장소 문서에 벤더 의존을 적어도 되는가?
5. Ethereum discv5.2 hole punching(Lighthouse #8262)이 표준이 되면 Besu에도 들어올 것인가? 들어온다면 devp2p 기반 사설망에서도 NAT 통과가 가능해진다.
6. Iron Fish처럼 "기존 피어가 시그널링을 중계"하는 방식을 C안(iroh/HyperDHT)과 비교 측정할 가치가 있는가?
7. HyperDHT 공용 부트스트랩("commons")을 상업 서비스가 써도 되는가? 자체 persistent 노드를 몇 대 둬야 하는가?

## 9. 후속 실험 제안 (05 §12에 추가)

| ID | 목표 | 방법 |
|---|---|---|
| E-1 | QBFT의 NAT 내성 확인 | Besu QBFT 4대 중 3대를 NAT 컨테이너(05 §12.1 구성) 뒤에 두고 `static-nodes`로 공인 1대에만 나가는 연결을 맺게 한 뒤 블록 생성 지속 여부, 라운드 변경 빈도 측정 |
| E-2 | 오버레이 비교 | 같은 구성에서 Nebula(lighthouse+relay) vs Headscale(+내장 DERP)로 직결/릴레이 비율, 블록 지연, 조정 서버 정지 시 동작 비교 |
| E-3 | 비용 확인 | VPS 1대(최소 사양)에서 relay 트래픽 상한 측정(검증자 4대 전부 릴레이 경유라는 최악 조건) |
