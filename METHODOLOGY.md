# Methodology

Goal: compare VPS plans as hosts for a small k3s cluster running several services.
The tests favour what that workload feels: single-core speed, sustained CPU without steal,
and sync-write latency (the k3s/etcd datastore pattern).

Every run records a **suite version**. Results are compared only within one suite version.
Change any command below, its parameters or its file names → bump the version and record the change
in [Changelog](#changelog).

Current suite version: **1**

## Rules for a run

- Fresh or idle VPS: stop your own workloads first; the numbers should show the host, not your services.
- Debian or Ubuntu with distro packages: `7zip`, `fio`, `sysbench`, `procps` (vmstat), `curl`.
- [`bench.sh`](bench.sh) runs everything below and writes the run directory, `run.toml` included.
- Run the tests in the order below, one at a time.
- Repeat on other days and times of day. One run per server is a data point, three are a result.

## Tests (suite version 1)

### System info → `sysinfo.txt`

```sh
{ grep PRETTY_NAME /etc/os-release; uname -r; systemd-detect-virt; nproc; lscpu; free -m;
  lsblk -d -o NAME,SIZE,ROTA,MODEL; grep -m1 '^flags' /proc/cpuinfo; } > sysinfo.txt
```

Never include the hostname or IP addresses: the repo is public.

### CPU, peak → `7z-mt1.txt`, `7z.txt`

```sh
7z b -mmt1 > 7z-mt1.txt   # single thread
7z b       > 7z.txt       # all threads
```

Metric: the last number on the `Tot:` line (rating, MIPS).
On a 1-vCPU server both measure the same thing.

### CPU, sustained → `7z-sustained-{1..5}.txt`, `vmstat-sustained.txt`

```sh
vmstat 1 > vmstat-sustained.txt &
for i in 1 2 3 4 5; do 7z b > 7z-sustained-$i.txt; done
kill %1
```

Metrics: `Tot:` rating of each pass (min, max, spread = (max − min) / max);
the `st` (steal) column of vmstat while the passes ran (mean and max). Find the column by
its header (newer vmstat adds `gu` after it) and skip the first data row, which averages since boot.
Shows CPU credit throttling and noisy neighbours that one pass misses.

### Memory → `sysbench-memory.txt`

```sh
sysbench memory --threads=1 --memory-block-size=1M --memory-total-size=20G run > sysbench-memory.txt
```

Metric: `MiB/sec` from the `MiB transferred` line. Low values point to an oversold host.

### Storage → `fio-fsync.json`, `fio-rand4k.json`, `fio-seq.json`

Run inside an empty scratch directory on the root disk (bench.sh uses `$HOME/bench-fio`),
so `--directory=.` keeps paths out of the output. Delete the directory afterwards.

```sh
# Sync write latency (etcd/k3s datastore pattern)
fio --name=fsync --rw=write --ioengine=sync --fdatasync=1 \
    --size=22m --bs=2300 --directory=. --output-format=json > fio-fsync.json

# Random 4k read/write, 70/30 mix, QD32
fio --name=rand4k --rw=randrw --rwmixread=70 --bs=4k --size=1G \
    --ioengine=libaio --iodepth=32 --direct=1 --runtime=30 --time_based \
    --group_reporting --directory=. --output-format=json > fio-rand4k.json

# Sequential 1M read/write mix, QD8
fio --name=seq --rw=readwrite --bs=1M --size=1G \
    --ioengine=libaio --iodepth=8 --direct=1 --runtime=30 --time_based \
    --group_reporting --directory=. --output-format=json > fio-seq.json
```

Metrics (paths in the fio JSON, `jobs[0]`):

| Metric | Path | Unit |
|---|---|---|
| fdatasync p50 / p99 | `sync.lat_ns.percentile["50.000000"]` / `["99.000000"]` | ns → ms |
| fdatasync max | `sync.lat_ns.max` | ns → ms |
| Rand 4k read / write IOPS | `read.iops` / `write.iops` | IOPS |
| Rand 4k read p99 latency | `read.clat_ns.percentile["99.000000"]` | ns → ms |
| Seq read / write | `read.bw` / `write.bw` | KiB/s → MiB/s |

Reference: etcd recommends fdatasync p99 < 10 ms.

### Network, download → `net-download.txt`

```sh
for i in 1 2 3; do
    curl -s -o /dev/null -w '%{http_code} %{size_download} %{speed_download}\n' \
        'https://speed.cloudflare.com/__down?bytes=50000000'
done > net-download.txt
```

One line per download: HTTP status, bytes received, bytes/s. Use only lines with status `200`
and 50000000 bytes. Metric: median bytes/s → Mbit/s (× 8 / 1 000 000).
Compare with the plan's advertised bandwidth. Cloudflare refuses sizes of ~100 MB with HTTP 403.

## Changelog

- **1** (2026-12): first scripted suite. fio output switched to JSON; added sustained CPU,
  memory and network download.
- **0** (2026-12-13): manual runs. 7z peak and the three fio tests with text output;
  only the relevant parts of the fio output kept.
