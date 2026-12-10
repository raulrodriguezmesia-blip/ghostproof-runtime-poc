# GhostProof: A Runtime Governance Validation Experiment for QNX-Based Systems

**GhostProof Validation Experiment — QNX PoC · QNX Global Hackathon Submission**

Experimento que valida la hipótesis de GhostProof: un motor de políticas de tiempo de ejecución que evalúa acciones y persiste evidencia (audit trail), diseñado para QNX Neutrino RTOS y validado en un harness host Windows/gcc con fuentes portables POSIX. No se afirma ejecución en QNX 8.0: ver "Estado de ejecución" abajo.

## Arquitectura

```
┌─────────────────┐   msg passing   ┌──────────────────┐
│ Simulated Agent │ ──────────────▶ │  Policy Engine   │
│   (main.c)      │                 │ (main + eval)    │
└─────────────────┘                 └──────┬───────────┘
                                            │ msg passing
                                            ▼
                              ┌──────────────────┐
                              │  Evidence Store  │
                              │  (SQLite)        │
                              └──────────────────┘
```

Componentes:
- `policy_engine/` — recibe acciones, evalúa políticas, decide Allow/Deny.
- `evidence_store/` — persistencia SQLite de cada decisión.
- `simulated_agent/` — genera acciones de prueba.
- `benchmark/` — benchmark de latencia (p50/p95/p99).
- `validation_notes/` — resultados y decisión Go/No-Go.

Nota de transporte: el "msg passing" del diagrama es *lógico* — en esta PoC
se implementa con sockets TCP POSIX sobre loopback (127.0.0.1:9090/9091),
portables a QNX Neutrino. No se usa todavía la API nativa de message
passing de Neutrino (`MsgSend`/`MsgReceive`).

## Estructura

```
qnx-poc/
├── policy_engine/      # Motor de políticas
│   ├── main.c          # Servidor TCP + message loop
│   ├── policy_eval.c   # Lógica de evaluación
│   ├── policy_rules.h  # Tabla de reglas
│   └── Makefile
├── evidence_store/     # Persistencia de evidencia
│   ├── main.c          # Servidor TCP + SQLite
│   ├── evidence_store.c/h
│   ├── schema.sql      # CREATE TABLE
│   └── Makefile
├── simulated_agent/    # Agente simulado
│   ├── main.c
│   └── Makefile
├── benchmark/          # Medición de latencia
│   ├── latency_test.c
│   └── Makefile
├── integration_test/   # Test end-to-end
│   └── run_integration.py
├── build_qnx.sh        # Build QNX SDP 8.0 (qcc -Vgcc_ntox86_64)
├── Makefile.qnx        # Build QNX SDP 8.0 (make)
└── validation_notes/
    └── validation_001.md
```

## Build (host: Linux/Windows con gcc)

```bash
make -C policy_engine all
make -C evidence_store all
make -C simulated_agent all
make -C benchmark all
```

## Ejecución

### Benchmark de latencia
```bash
make -C benchmark run
```
Muestra p50/p95/p99 y compara con la hipótesis (< 100 µs).

### Test de integración end-to-end
```bash
python integration_test/run_integration.py
```
Arranca los servicios, ejecuta el agente y verifica la persistencia en SQLite.

## QNX Neutrino RTOS (simulador SDP 8.0)

### Why QNX

GhostProof valida gobernanza runtime determinista en entornos donde
auditabilidad, predictibilidad y aislamiento de fallos son críticos —
requisitos alineados con la arquitectura microkernel de QNX Neutrino.
La tabla de políticas protege recursos safety-critical estilo automotriz
(`brake_*`, `ecu_*`, `powertrain_*` en `policy_engine/policy_rules.h`),
donde toda decisión debe ser denegada por defecto y dejar evidencia auditable.

### QNX Compatibility

Implementado en C11 + POSIX portable, sin dependencias Linux-específicas de
kernel. La rama no-Windows usa sockets POSIX (`<sys/socket.h>`, `<unistd.h>`,
nativos en QNX) y `clock_gettime(CLOCK_MONOTONIC)` en
`policy_engine/policy_eval.c` (`gp_now_ns()`); el código Windows
(Winsock/`QueryPerformanceCounter`) queda aislado tras `#if defined(_WIN32)`
y no forma parte de la ruta QNX. La amalgamación SQLite incluida
(`evidence_store/sqlite3.c`) ya contiene las rutas upstream `__QNXNTO__`.

### Repository Evidence (archivos/funciones verificables)

- Motor de políticas: `policy_engine/policy_eval.c` (`policy_evaluate()`),
  `policy_engine/policy_rules.h` (`DEFAULT_POLICIES`, `POL-SAFETY-01/02`, …)
- Runtime: `policy_engine/main.c` (rama POSIX/QNX), `simulated_agent/main.c`
- Evidencia: `evidence_store/evidence_store.c/.h`, `evidence_store/main.c`,
  `evidence_store/schema.sql`
- Validación: `benchmark/latency_test.c`,
  `integration_test/run_integration.py`,
  `validation_notes/validation_001.md`
- Build QNX SDP 8.0: `build_qnx.sh`, `Makefile.qnx` (esta sección)

### Build dirigido a QNX SDP 8.0 (`qcc`)

Desde un entorno host con QNX SDP 8.0 (`qcc` en PATH):

```bash
sh build_qnx.sh        # o: make -f Makefile.qnx
```

Equivalente manual:

```bash
qcc -Vgcc_ntox86_64 -O2 -std=c11 -o policy_engine/policy_engine policy_engine/main.c policy_engine/policy_eval.c -lm
qcc -Vgcc_ntox86_64 -O2 -std=c11 -o evidence_store/evidence_store evidence_store/main.c evidence_store/evidence_store.c evidence_store/sqlite3.c -lm
```

Los sockets TCP/POSIX y SQLite son nativos en QNX. Si la imagen SDP 8.0
provee `libsqlite3` de sistema, el build de `evidence_store` puede enlazar
con `-lsqlite3` en lugar de compilar la amalgamación `sqlite3.c`.

### Estado de ejecución (honesto)

Los resultados validados (H1–H4 en `validation_notes/validation_001.md`)
proceden del harness host Windows/gcc, por la ruta de compatibilidad POSIX
de las reglas del hackathon. **No** se afirma que la PoC se haya ejecutado en
QNX 8.0: la ejecución en un target QNX 8.0 real es el ítem H5, pendiente, y
los archivos de build `qcc` anteriores son la ruta proporcionada para ello.

## Hipótesis

> El motor de políticas evalúa una acción y decide Allow/Deny en **< 100 µs (p99)**.

## Entregables

- `validation_notes/validation_001.md` — latencias, learnings, Go/No-Go.
- `benchmark/latency_test.c` — benchmark de 1000 iteraciones.
- `integration_test/run_integration.py` — test end-to-end observable.