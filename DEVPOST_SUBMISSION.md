# GhostProof: A Runtime Governance Validation Experiment for QNX-Based Systems

**GhostProof Validation Experiment — QNX PoC**

## Elevator Pitch

Deterministic runtime policy enforcement with auditable SQLite evidence
persistence, designed with portable C11/POSIX primitives and QNX SDP 8.0
cross-build artifacts (`qcc -Vgcc_ntox86_64`) for safety-critical embedded
workflows. Validated on a Windows/gcc host harness; not yet executed on
QNX 8.0.

## Why QNX

GhostProof was designed to validate deterministic runtime governance concepts in
environments where auditability, predictability, and fault isolation are critical
requirements.

These design goals align closely with QNX Neutrino's microkernel architecture,
making QNX a natural target platform for evaluating runtime policy enforcement
and evidence-driven decision validation.

That alignment is concrete, not generic: the policy table in this repository
protects safety-critical, automotive-style resources — `brake_*`, `ecu_*`,
`powertrain_*` (see `qnx-poc/policy_engine/policy_rules.h`,
`POL-SAFETY-01`/`02`, `POL-DATA-01`–`03`, `POL-POWER-01`/`02`) — where a wrong
runtime decision must be denied by default and every decision must leave
auditable evidence. A deterministic, sub-microsecond policy check with a
persistent audit trail is designed for exactly that class of system.

## QNX Compatibility

GhostProof is implemented using portable POSIX-compliant components and avoids
Linux-specific kernel dependencies.

The proof of concept focuses on deterministic policy evaluation, evidence
collection, and runtime validation mechanisms that can operate in
QNX-compatible environments.

This portability allows the runtime governance model to be evaluated within
QNX-based systems without requiring platform-specific redesign.

Concretely, in this repository that means:

- **Standard C11 + POSIX only.** The non-Windows code paths use
  `<sys/socket.h>`, `<netinet/in.h>`, `<arpa/inet.h>`, `<unistd.h>` (POSIX
  sockets, also native in QNX Neutrino) and `clock_gettime(CLOCK_MONOTONIC)`
  for the monotonic evaluation clock — see the `#else` branch in
  `qnx-poc/policy_engine/policy_eval.c` (`gp_now_ns()`), and the non-Win32
  branch in `qnx-poc/policy_engine/main.c`,
  `qnx-poc/evidence_store/main.c`, and
  `qnx-poc/simulated_agent/main.c`.
- **No Linux-specific APIs.** No epoll, inotify, `ioctl` extensions, or other
  Linux-only kernel interfaces are used. The only platform-specific code is
  the Windows host harness (Winsock / `QueryPerformanceCounter`), isolated
  behind `#if defined(_WIN32)`; it is not part of the QNX-targeted path.
- **SQLite is already QNX-aware.** The bundled SQLite amalgamation
  (`qnx-poc/evidence_store/sqlite3.c`) contains the upstream `__QNXNTO__`
  support paths used when building the evidence store on QNX Neutrino.
- **QNX SDP 8.0 cross-build provided.** `qnx-poc/build_qnx.sh` and
  `qnx-poc/Makefile.qnx` build every component with the QNX toolchain:
  `qcc -Vgcc_ntox86_64` (QNX SDP 8.0, x86_64 target), per the instructions in
  `qnx-poc/README_QNX.md`.

**Execution status (stated honestly): Validated on Windows/gcc harness; not
yet executed on QNX 8.0.** The results below were validated on a
Windows/gcc host harness, following the hackathon rules' POSIX-compatibility
route: POSIX-compatible code remains eligible when the submission clearly
demonstrates a significant connection with QNX. We do **not** claim the PoC
has already been executed on QNX 8.0 — execution on a real QNX 8.0 target
(validation item H5) is still pending, and the QNX SDP 8.0 build files above
are the provided path to run it there.

## Repository Evidence

Reviewers can verify the core runtime governance implementation through:

- **Policy evaluation engine** — `qnx-poc/policy_engine/policy_eval.c`
  (`policy_evaluate()`, `pattern_match()`, `gp_now_ns()` with
  `clock_gettime(CLOCK_MONOTONIC)` on the POSIX/QNX path) and
  `qnx-poc/policy_engine/policy_rules.h` (`DEFAULT_POLICIES`).
- **Runtime service (server loop)** — `qnx-poc/policy_engine/main.c`
  (POSIX socket branch for QNX/Linux; TCP loopback ports 9090/9091).
- **Evidence generation subsystem** — `qnx-poc/evidence_store/evidence_store.c`
  / `.h`, `qnx-poc/evidence_store/main.c`
  (`clock_gettime(CLOCK_REALTIME)`, evidence records with timestamp,
  matched policy ID, decision, and latency), and
  `qnx-poc/evidence_store/schema.sql` (audit-trail table + indexes).
- **Runtime validation workflow** — `qnx-poc/simulated_agent/main.c`
  (9 scripted ALLOW/DENY scenarios against `brake_*`/`ecu_*`/`powertrain_*`)
  and `qnx-poc/integration_test/run_integration.py` (end-to-end run:
  agent → policy engine → evidence store → SQLite verification).
- **Latency benchmark** — `qnx-poc/benchmark/latency_test.c`
  (1,000 iterations, p50/p95/p99 vs. the < 100 µs hypothesis).
- **QNX-targeted build files** — `qnx-poc/build_qnx.sh`,
  `qnx-poc/Makefile.qnx` (`qcc -Vgcc_ntox86_64`, QNX SDP 8.0), and the
  "QNX Neutrino RTOS (simulador SDP 8.0)" section of
  `qnx-poc/README_QNX.md`.
- **Validation record** — `qnx-poc/validation_notes/validation_001.md`
  (full results, learnings, and the explicit H5-pending-on-QNX status).
- **POSIX-compatible execution model** — the `#else` (non-Windows) branches
  in `policy_eval.c` and the three `main.c` files listed above.

## What GhostProof demonstrates

GhostProof is a runtime governance validation experiment that evaluates how
deterministic policy enforcement and auditable evidence generation can be
applied within QNX-oriented environments.

The proof of concept demonstrates:

- Deterministic policy evaluation
- Runtime action validation
- Evidence generation
- Audit trail creation
- Governance verification workflows

The implementation relies on portable POSIX-compliant components compatible
with QNX deployment models.

In short: an agent requests an action; the policy engine answers
ALLOW/DENY with the matched policy ID and measured latency; the evidence
store persists that decision to a queryable SQLite audit trail. Default
deny applies when no rule matches (`POL-DEFAULT-DENY`).

## Validated results (host harness)

| Hypothesis | Status | Evidence |
|-----------|--------|----------|
| H1: Policy-eval latency < 100 µs | ✅ PASS | p50 = 300 ns / p95 = 500 ns / p99 = 500 ns (1,000 iterations) |
| H2: Correct decisions (Allow/Deny) | ✅ PASS | 4 ALLOW / 5 DENY, 100% as expected |
| H3: Evidence persistence | ✅ PASS | 9/9 records persisted in SQLite |
| H4: End-to-end observable flow | ✅ PASS | Agent → Policy Engine → Evidence Store |
| H5: Execution on real QNX 8.0 | ⏳ Pending | POSIX/QNX path + `qcc` SDP 8.0 build provided; not yet executed on QNX (see QNX Compatibility) |

Headline result: **p99 = 500 ns against a 100,000 ns (100 µs) budget —
roughly a 200× margin** in the host-harness runs.

## How to build and run

Host harness (Windows/gcc, for reproducing the validated results):

```bash
gcc -O2 -std=c11 -o policy_engine qnx-poc/policy_engine/main.c qnx-poc/policy_engine/policy_eval.c -lm -lws2_32
gcc -O2 -std=c11 -o evidence_store qnx-poc/evidence_store/main.c qnx-poc/evidence_store/evidence_store.c qnx-poc/evidence_store/sqlite3.c -lws2_32
gcc -O2 -std=c11 -o simulated_agent qnx-poc/simulated_agent/main.c -lws2_32
gcc -O2 -std=c11 -o latency_test qnx-poc/benchmark/latency_test.c qnx-poc/policy_engine/policy_eval.c -lm -Iqnx-poc/policy_engine

./latency_test
python qnx-poc/integration_test/run_integration.py
```

QNX SDP 8.0 target (from an SDP 8.0 host/target environment):

```bash
cd qnx-poc
sh build_qnx.sh        # qcc -Vgcc_ntox86_64 for all components
# or: make -f Makefile.qnx
```

## Artifacts

```
qnx-poc/
├── policy_engine/      ← Policy evaluation engine (ALLOW/DENY)
├── evidence_store/     ← Evidence subsystem (SQLite audit trail)
├── simulated_agent/    ← Validation-workflow scenario generator
├── benchmark/          ← Latency benchmark (p50/p95/p99)
├── integration_test/   ← End-to-end runtime validation workflow
├── build_qnx.sh        ← QNX SDP 8.0 build (qcc -Vgcc_ntox86_64)
├── Makefile.qnx        ← QNX SDP 8.0 build (make)
└── validation_notes/
    └── validation_001.md  ← Full results and Go/No-Go decision
```

## Conclusion

The GhostProof hypotheses validated on the host harness (H1–H4) support a
**GO** decision for the next phase: a GhostProof v0.1 specification targeting
execution on QNX 8.0. Deterministic, traceable, auditable runtime governance
was shown to carry negligible overhead (0.5 µs p99) in the measured runs.
