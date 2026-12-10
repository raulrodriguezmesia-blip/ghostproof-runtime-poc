#!/bin/sh
# build_qnx.sh - GhostProof QNX SDP 8.0 cross-build
# Target toolchain: qcc -Vgcc_ntox86_64 (QNX SDP 8.0, x86_64 target)
#
# Builds every GhostProof component with the QNX toolchain (qcc) for the
# QNX SDP 8.0 x86_64 target. Run this from a QNX SDP 8.0 host environment
# (source the SDP environment first so that `qcc` is on PATH, e.g.
# qnxsdp-env.sh), or on the QNX target itself.
#
# Evidence note: this script is provided as the QNX target build path for
# the POSIX sources in this repository. The validated results in
# validation_notes/validation_001.md come from the Windows/gcc host harness;
# executing this build on a real QNX 8.0 target is validation item H5.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$ROOT"

QCC=${QCC:-qcc}
VARIANT=${QNX_VARIANT:-gcc_ntox86_64}
CFLAGS="-O2 -Wall -Wextra -std=c11"

echo "[qnx] policy_engine ..."
"$QCC" -V"$VARIANT" $CFLAGS -o policy_engine/policy_engine \
    policy_engine/main.c policy_engine/policy_eval.c -lm

echo "[qnx] evidence_store ..."
# Uses the bundled SQLite amalgamation (sqlite3.c), which already contains
# upstream __QNXNTO__ support paths. If the SDP 8.0 image provides a system
# libsqlite3, this can be replaced by -lsqlite3 and dropping sqlite3.c.
"$QCC" -V"$VARIANT" $CFLAGS -o evidence_store/evidence_store \
    evidence_store/main.c evidence_store/evidence_store.c \
    evidence_store/sqlite3.c -lm

echo "[qnx] simulated_agent ..."
"$QCC" -V"$VARIANT" $CFLAGS -o simulated_agent/simulated_agent \
    simulated_agent/main.c

echo "[qnx] latency_test ..."
"$QCC" -V"$VARIANT" $CFLAGS -Ipolicy_engine -o benchmark/latency_test \
    benchmark/latency_test.c policy_engine/policy_eval.c -lm

echo "[qnx] build complete (variant: $VARIANT)"
