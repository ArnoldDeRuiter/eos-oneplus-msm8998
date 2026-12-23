#!/bin/bash
# Runs build.sh inside a memory-capped cgroup: the build hits its own limit, not the desktop's.
TOP=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
[ -f "$TOP/config.env" ] && . "$TOP/config.env"
# Soong starts a worker per CPU it sees, and each costs memory: with 16 its analysis was OOM-killed.
N=$(nproc); [ "$N" -gt "${CPUS:-8}" ] && N=${CPUS:-8}
exec systemd-run --user --scope -q -p MemoryHigh=${MH:-19G} -p MemoryMax=${MM:-21G} -p MemorySwapMax=${MS:-20G} -p CPUWeight=30 \
  taskset -c "0-$((N-1))" "$TOP/tools/build.sh" "$@"
