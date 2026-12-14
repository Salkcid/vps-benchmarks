#!/usr/bin/env bash
# Run the benchmark suite described in METHODOLOGY.md and write one run directory.
#
# Usage: ./bench.sh [output-parent-dir]   (default: current directory)
# Needs: 7zip (7z or 7zz), fio, sysbench, vmstat (procps), curl, ~1.2 GiB free in $HOME.
# Takes 10-20 minutes. Stop your own workloads first.
set -euo pipefail

SUITE_VERSION=1
RUN_ID=$(date -u +%Y-%m-%dT%H%MZ)
STARTED=$(date -u +%Y-%m-%dT%H:%M:%SZ)
OUT="${1:-.}/$RUN_ID"
SCRATCH="$HOME/bench-fio"

SEVENZ=$(command -v 7z || command -v 7zz || true)
missing=()
[ -n "$SEVENZ" ] || missing+=(7zip)
for tool in fio sysbench vmstat curl; do
    command -v "$tool" >/dev/null || missing+=("$tool")
done
if [ ${#missing[@]} -gt 0 ]; then
    echo "Missing: ${missing[*]}  (Debian/Ubuntu: apt install 7zip fio sysbench procps curl)" >&2
    exit 1
fi
if [ -e "$SCRATCH" ]; then
    echo "$SCRATCH already exists; remove it first." >&2
    exit 1
fi

VMSTAT_PID=
cleanup() {
    [ -n "$VMSTAT_PID" ] && kill "$VMSTAT_PID" 2>/dev/null || true
    rm -rf "$SCRATCH"
}
trap cleanup EXIT

mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd)
LOAD_BEFORE=$(cut -d' ' -f1-3 /proc/loadavg)
step() { echo "[$(date -u +%H:%M:%S)] $*" >&2; }

step "system info"
{
    grep PRETTY_NAME /etc/os-release
    uname -r
    systemd-detect-virt 2>/dev/null || echo "virt: unknown"
    nproc
    lscpu
    free -m
    lsblk -d -o NAME,SIZE,ROTA,MODEL
    grep -m1 '^flags' /proc/cpuinfo
} > "$OUT/sysinfo.txt"

step "CPU peak: 7z single thread"
"$SEVENZ" b -mmt1 > "$OUT/7z-mt1.txt"
step "CPU peak: 7z all threads"
"$SEVENZ" b > "$OUT/7z.txt"

step "CPU sustained: 5 passes of 7z with vmstat"
vmstat 1 > "$OUT/vmstat-sustained.txt" &
VMSTAT_PID=$!
for i in 1 2 3 4 5; do
    step "  pass $i/5"
    "$SEVENZ" b > "$OUT/7z-sustained-$i.txt"
done
kill "$VMSTAT_PID"; wait "$VMSTAT_PID" 2>/dev/null || true
VMSTAT_PID=

step "memory: sysbench"
sysbench memory --threads=1 --memory-block-size=1M --memory-total-size=20G run \
    > "$OUT/sysbench-memory.txt"

mkdir "$SCRATCH"
cd "$SCRATCH"
step "storage: fio fdatasync (slow disks take minutes)"
fio --name=fsync --rw=write --ioengine=sync --fdatasync=1 \
    --size=22m --bs=2300 --directory=. --output-format=json > "$OUT/fio-fsync.json"
rm -f ./fsync*
step "storage: fio random 4k (30 s + layout)"
fio --name=rand4k --rw=randrw --rwmixread=70 --bs=4k --size=1G \
    --ioengine=libaio --iodepth=32 --direct=1 --runtime=30 --time_based \
    --group_reporting --directory=. --output-format=json > "$OUT/fio-rand4k.json"
rm -f ./rand4k*
step "storage: fio sequential 1M (30 s + layout)"
fio --name=seq --rw=readwrite --bs=1M --size=1G \
    --ioengine=libaio --iodepth=8 --direct=1 --runtime=30 --time_based \
    --group_reporting --directory=. --output-format=json > "$OUT/fio-seq.json"
cd "$OUT"
rm -rf "$SCRATCH"

step "network: 3 downloads of 50 MB from Cloudflare"
for i in 1 2 3; do
    curl -s -o /dev/null -w '%{http_code} %{size_download} %{speed_download}\n' \
        'https://speed.cloudflare.com/__down?bytes=50000000' || echo "curl-error 0 0"
done > "$OUT/net-download.txt"

step "writing run.toml"
os=$(. /etc/os-release && echo "$PRETTY_NAME")
cpu=$(lscpu | sed -n 's/^Model name: *//p' | head -n1)
v7z=$("$SEVENZ" | sed -n 's/^7-Zip[^0-9]*\([0-9][0-9.]*\).*/\1/p' | head -n1)
vfio=$(fio --version | sed 's/^fio-//')
vsys=$(sysbench --version | awk '{print $2}')
cat > "$OUT/run.toml" <<EOF
started = $STARTED
suite_version = $SUITE_VERSION
os = "$os"
kernel = "$(uname -r)"
cpu_model = "$cpu"
load_before = "$LOAD_BEFORE"
notes = ""

[tools]
"7zip" = "$v7z"
fio = "$vfio"
sysbench = "$vsys"
EOF

step "done: $OUT"
echo "Copy it to results/<server-id>/ in the repo, then fill in notes in run.toml." >&2
