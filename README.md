# VPS benchmarks

Benchmarks of budget VPS plans I have tried, run before choosing a host for a small k3s setup
with several services. The tests focus on what that workload needs: single-core speed,
sustained CPU without steal, and sync-write latency (the k3s/etcd datastore pattern).

- [METHODOLOGY.md](METHODOLOGY.md): the tests, the exact commands, and how to read each number.
- [FORMAT.md](FORMAT.md): how results are stored and how this README is built from them.
- [bench.sh](bench.sh): runs the whole suite on a VPS and writes one run directory.
- [results/](results/): raw output of every run, one directory per server.

Numbers from one run are a snapshot of a shared host at one moment. Servers with more runs are
more trustworthy: see the `Runs` column.

## Suite version 1

**Overview**

| Server | CPU (guest) | vCPUs | RAM | Price/mo | 7z 1T | 7z all | fdatasync p99 | Runs | Last run |
|---|---|---|---|---|---|---|---|---|---|
| [OVHcloud VPS-1 2027, Warsaw](results/ovh-vps1-2027-waw/) | Intel Haswell (no TSX) | 2 | 4 GiB | 4.54 USD (/yr) | 4318 | 9469 | 0.82 ms | 1 | 2026-12-14 |
| [Servitro Virtual-1, Frankfurt](results/servitro-virtual1-fra/) | AMD EPYC 7763 | 1 | 4 GiB | 1.67 USD (/yr) | 4400 | 4529 | 76 ms | 1 | 2026-12-14 |

**CPU** (7z ratings in MIPS)

| Server | 7z 1T | 7z all | Sustained min–max | Spread | Steal mean | Steal max |
|---|---|---|---|---|---|---|
| [OVHcloud VPS-1 2027, Warsaw](results/ovh-vps1-2027-waw/) | 4318 | 9469 | 9338–9558 | 2.3% | 0.0% | 1.0% |
| [Servitro Virtual-1, Frankfurt](results/servitro-virtual1-fra/) | 4400 | 4529 | 4215–4417 | 4.6% | 0.1% | 2.0% |

**Storage**

| Server | fdatasync p50 | p99 | max | Rand 4k read IOPS | write IOPS | read p99 | Seq read | Seq write |
|---|---|---|---|---|---|---|---|---|
| [OVHcloud VPS-1 2027, Warsaw](results/ovh-vps1-2027-waw/) | 0.48 ms | 0.82 ms | 5.2 ms | 20.1k | 8.6k | 1.7 ms | 1230 MiB/s | 1230 MiB/s |
| [Servitro Virtual-1, Frankfurt](results/servitro-virtual1-fra/) | 7.1 ms | 76 ms | 180 ms | 17.0k | 7.3k | 7.2 ms | 384 MiB/s | 384 MiB/s |

**Memory and network**

| Server | Memory MiB/s | Download Mbit/s | Advertised bandwidth |
|---|---|---|---|
| [OVHcloud VPS-1 2027, Warsaw](results/ovh-vps1-2027-waw/) | 15378 | 456 | 500 Mbit/s |
| [Servitro Virtual-1, Frankfurt](results/servitro-virtual1-fra/) | 18369 | 1661 | — |

## Suite version 0 (manual runs)

| Server | 7z 1T | 7z all | fdatasync p50 | p99 | max | Rand 4k read IOPS | write IOPS | Seq read | Seq write | Date |
|---|---|---|---|---|---|---|---|---|---|---|
| [OVHcloud VPS-1 2027, Warsaw](results/ovh-vps1-2027-waw/) | 4725 | 9713 | 0.51 ms | 0.74 ms | 9.2 ms | 20.1k | 8.6k | 1158 MiB/s | 1159 MiB/s | 2026-12-13 |
| [Servitro Virtual-1, Frankfurt](results/servitro-virtual1-fra/) | 4347 | 4378 | 9.0 ms | 73 ms | 144 ms | 18.9k | 8.1k | 406 MiB/s | 404 MiB/s | 2026-12-13 |

## Notes

- Sync writes decide it for k3s: Servitro's fdatasync p99 is 73–76 ms in both suites, 7× over
  etcd's 10 ms guideline; OVH stays under 1 ms (0.74–0.82 ms).
- Single-thread speed is about even (OVH 4318, Servitro 4400). OVH scored 4725 the day before at
  the same ~2.8 GHz clock, so its single-core result varies by ~9% between runs. With 2 vCPUs,
  OVH is 2.1× faster multi-threaded.
- Both CPUs hold up under sustained load: five back-to-back passes stay within 2.3% (OVH) and
  4.6% (Servitro), steal peaks at 1–2%.
- OVH disk is faster across the board: 3.2× the sequential throughput, slightly more random 4k
  IOPS, and a read p99 of 1.7 ms against 7.2 ms.
- Servitro costs 37% of OVH's price (1.67 vs 4.54 USD/month on yearly billing) and downloads
  at 1.7 Gbit/s; OVH reaches 456 Mbit/s of its advertised 500 Mbit/s.

## Adding a run

1. Copy `bench.sh` to the VPS and run it (10–20 minutes). It needs `7zip fio sysbench procps curl`.
2. Copy the run directory it prints into `results/<server-id>/`. For a new server, write
   `server.toml` as described in [FORMAT.md](FORMAT.md).
3. Rebuild this README from `results/`, following the rules in [FORMAT.md](FORMAT.md#readme-summary).
