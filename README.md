# GhostProof: A Runtime Governance Validation Experiment for QNX-Based Systems

**GhostProof Validation Experiment — QNX PoC · QNX Global Hackathon Submission**

> **From Trust to Evidence** — A runtime policy engine that evaluates actions in nanoseconds and persists every decision as auditable evidence.

---

## 🎯 The Problem

Autonomous agents make decisions in milliseconds. Current systems trust those decisions without proof.

**GhostProof shifts the paradigm:** every policy evaluation produces an auditable evidence record, persisted in SQLite and queryable.

---

## ⚡ The Solution

A **deterministic policy engine** written in C (POSIX + SQLite) that:

- Evaluates `actor + action + resource + context` → `ALLOW/DENY` in **< 1 µs (p99=500ns)**
- Persists **every decision** as an append-only, auditable evidence record in SQLite (timestamp, actor, action, resource, policy, decision, latency)
- Is implemented in portable C11/POSIX — validated on a **Windows/gcc host harness**, with **QNX SDP 8.0 cross-build artifacts** (`qcc -Vgcc_ntox86_64`; `qnx-poc/Makefile.qnx`, `qnx-poc/build_qnx.sh`). Native execution on a QNX 8.0 target (H5) is still pending.
- Exposes **zero-trust architecture**: Policy Engine ↔ Evidence Store via POSIX TCP loopback sockets (logical message passing; native Neutrino `MsgSend`/`MsgReceive` is not used yet)

---

## Why QNX

GhostProof validates deterministic runtime governance in environments where auditability, predictability, and fault isolation are critical — requirements aligned with the QNX Neutrino microkernel architecture. Its policy table protects safety-critical, automotive-style resources (`brake_*`, `ecu_*`, `powertrain_*` in `qnx-poc/policy_engine/policy_rules.h`, `POL-SAFETY-01/02`, `POL-DATA-01`–`03`, `POL-POWER-01/02`), where a wrong decision must be denied by default and every decision must leave auditable evidence.

## QNX Compatibility

Portable C11 + POSIX, with no Linux-specific kernel dependencies:

- Non-Windows paths use POSIX sockets (`<sys/socket.h>`, `<netinet/in.h>`, `<arpa/inet.h>`, `<unistd.h>`) and `clock_gettime(CLOCK_MONOTONIC)` in `policy_eval.c` (`gp_now_ns()`); the Windows host code is isolated behind `#if defined(_WIN32)`.
- The bundled SQLite amalgamation (`qnx-poc/evidence_store/sqlite3.c`) already contains upstream `__QNXNTO__` support paths.
- QNX SDP 8.0 cross-build is provided for every component: `qnx-poc/build_qnx.sh` and `qnx-poc/Makefile.qnx` (`qcc -Vgcc_ntox86_64`).

**Validated on Windows/gcc harness; not yet executed on QNX 8.0.** Execution on a real QNX 8.0 target (H5) remains pending; the cross-build artifacts above are the provided path to run it there. Full detail in [DEVPOST_SUBMISSION.md](DEVPOST_SUBMISSION.md) and [qnx-poc/README_QNX.md](qnx-poc/README_QNX.md).

## Repository Evidence

- Policy engine: `qnx-poc/policy_engine/policy_eval.c` (`policy_evaluate()`, `gp_now_ns()`), `qnx-poc/policy_engine/policy_rules.h`
- Runtime processes: `qnx-poc/policy_engine/main.c`, `qnx-poc/simulated_agent/main.c`, `qnx-poc/evidence_store/main.c`
- Evidence subsystem: `qnx-poc/evidence_store/evidence_store.c` / `.h`, `qnx-poc/evidence_store/schema.sql`
- Validation workflow: `qnx-poc/benchmark/latency_test.c`, `qnx-poc/integration_test/run_integration.py`, `qnx-poc/validation_notes/validation_001.md`
- QNX SDP 8.0 build: `qnx-poc/build_qnx.sh`, `qnx-poc/Makefile.qnx`

---

## 🏗️ Architecture

```mermaid
flowchart LR
    subgraph Agent["🤖 Simulated Agent"]
        A[9 Scenarios]
    end

    subgraph Decision["🧠 Decision Governance (GhostProof)"]
        PE[Policy Engine<br/>C + SQLite<br/>p99=500ns]
        ES[Evidence Store<br/>SQLite + WAL]
    end

    A -->|TCP:9090| PE
    PE -->|ALLOW/DENY + Evidence| A
    PE -.->|TCP:9091| ES
    ES -->|ACK| PE
    ES -->|evidence.db| DB[(Audit Trail<br/>9/9 Records)]

    classDef decision fill:#1e3a5f,stroke:#3b82f6,stroke-width:2px,color:#fff
    classDef store fill:#1e5f3a,stroke:#22c55e,stroke-width:2px,color:#fff
    classDef agent fill:#5f4a1e,stroke:#fff
    class A agent
```

---

## 📊 Validation Results (Host: Windows/Linux + gcc)

| Hypothesis | Target | Measured | Status |
|------------|--------|----------|--------|
| **H1: Latency p99 < 100 µs** | 100,000 ns | **500 ns** | ✅ **PASS** (200x margin) |
| **H2: Correct decisions** | 4 ALLOW, 5 DENY | 4 ALLOW, 5 DENY | ✅ **PASS** |
| **H3: Evidence persistence** | 9/9 records | 9/9 records | ✅ **PASS** |
| **H4: End-to-end integration** | All scenarios | 9/9 PASS | ✅ **PASS** |
| **H5: Native QNX execution** | qcc + SDP 8.0 | Portable POSIX path + cross-build artifacts provided; not yet compiled/executed on QNX 8.0 | ⏳ **PENDING** |

> **Decision: GO** — GhostProof validated for next phase (GhostProof v0.1 spec).

---

## 🚀 Quick Start

```bash
# 1. Clone
git clone https://github.com/raulrodriguezmesia-blip/ghostproof-runtime-poc.git
cd ghostproof-runtime-poc

# 2. Build (Windows/gcc host harness; on Linux omit -lws2_32)
gcc -O2 -std=c11 -o policy_engine qnx-poc/policy_engine/main.c qnx-poc/policy_engine/policy_eval.c -lm -lws2_32
gcc -O2 -std=c11 -o evidence_store qnx-poc/evidence_store/main.c qnx-poc/evidence_store/evidence_store.c qnx-poc/evidence_store/sqlite3.c -lws2_32
gcc -O2 -std=c11 -o simulated_agent qnx-poc/simulated_agent/main.c -lws2_32
gcc -O2 -std=c11 -o latency_test qnx-poc/benchmark/latency_test.c qnx-poc/policy_engine/policy_eval.c -lm -Iqnx-poc/policy_engine

# 3. Run benchmark (1000 iterations)
./latency_test
# Expected: p50≈300ns, p95≈500ns, p99≈500ns

# 4. Run integration test (requires Python 3)
python qnx-poc/integration_test/run_integration.py
# Expected: 9/9 records in evidence.db, 4 ALLOW / 5 DENY
```

**For QNX Neutrino RTOS 8.0:** use the dedicated cross-build instead of the host commands above — `sh qnx-poc/build_qnx.sh` or `make -f qnx-poc/Makefile.qnx` (`qcc -Vgcc_ntox86_64`; the SQLite amalgamation `sqlite3.c` is compiled in, or link a system `-lsqlite3` if the SDP image provides one). See [qnx-poc/README_QNX.md](qnx-poc/README_QNX.md).

---

## 🧪 What Gets Validated

| Component | File | Lines | Purpose |
|-----------|------|-------|---------|
| Policy Engine | `qnx-poc/policy_engine/` | ~400 | TCP server + policy evaluation (ns-precision) |
| Evidence Store | `qnx-poc/evidence_store/` | ~400 | SQLite persistence with WAL mode |
| Simulated Agent | `qnx-poc/simulated_agent/` | 100 | 9 hardcoded scenarios |
| Benchmark | `qnx-poc/benchmark/` | 100 | 1000 iterations, p50/p95/p99 |
| Integration Test | `qnx-poc/integration_test/` | 130 | Full pipeline orchestration |

---

## 📸 Evidence

| Benchmark | Integration |
|-----------|-------------|
| `p99=500ns, 200x margin` | `9/9 records persisted` |

Full documented results in [qnx-poc/validation_notes/validation_001.md](qnx-poc/validation_notes/validation_001.md) (benchmark: `qnx-poc/benchmark/latency_test.c`; integration harness: `qnx-poc/integration_test/run_integration.py`).

---

## 📚 Documentation

- [DevPost Submission](DEVPOST_SUBMISSION.md) — QNX Global Hackathon entry
- [QNX Build Guide](qnx-poc/README_QNX.md) — Architecture, compilation, execution
- [Validation Notes](qnx-poc/validation_notes/validation_001.md) — Full results, learnings, Go/No-Go

---

## 🏷️ Governance Stack Position

[![Decision Governance](https://img.shields.io/badge/Layer-Decision_Governance-3b82f6?style=for-the-badge)](https://github.com/raulrodriguezmesia-blip/ghostproof-runtime-poc)
[![GhostProof](https://img.shields.io/badge/Project-GhostProof-1e3a5f?style=for-the-badge)](https://github.com/raulrodriguezmesia-blip/ghostproof-runtime-poc)

> **Layer 1 of 5** in [Governance for Agentic Systems](https://github.com/raulrodriguezmesia-blip/raulrodriguezmesia-blip#governance-for-agentic-systems)  
> *Decision → Action → Memory → Constitution → Evaluation*

---

## 📄 License

MIT License — see [LICENSE](LICENSE).

---

## 📌 Status

**Validation experiment: CLOSED** ✅  
H1–H4 validated on host (Windows/gcc). H5 (native QNX 8.0 execution) is the next step and remains pending — see *QNX Compatibility* above.
