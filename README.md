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
| [AWS Lightsail Micro-1GB, Frankfurt](results/aws-lightsail-micro1gb-fra/) | Intel Xeon Platinum 8175M | 2 | 1 GiB | 7.00 USD | 3296 | 5471 | 5.3 ms | 1 | 2026-12-14 |
| [OVHcloud VPS-1 2027, Warsaw](results/ovh-vps1-2027-waw/) | Intel Haswell (no TSX) | 2 | 4 GiB | 4.54 USD (/yr) | 4318 | 9469 | 0.82 ms | 1 | 2026-12-14 |
| [Servitro Virtual-1, Frankfurt](results/servitro-virtual1-fra/) | AMD EPYC 7763 | 1 | 4 GiB | 1.67 USD (/yr) | 4400 | 4529 | 76 ms | 1 | 2026-12-14 |

**CPU** (7z ratings in MIPS)

| Server | 7z 1T | 7z all | Sustained min–max | Spread | Steal mean | Steal max |
|---|---|---|---|---|---|---|
| [AWS Lightsail Micro-1GB, Frankfurt](results/aws-lightsail-micro1gb-fra/) | 3296 | 5471 | 5444–5568 | 2.2% | 0.2% | 27.0% |
| [OVHcloud VPS-1 2027, Warsaw](results/ovh-vps1-2027-waw/) | 4318 | 9469 | 9338–9558 | 2.3% | 0.0% | 1.0% |
| [Servitro Virtual-1, Frankfurt](results/servitro-virtual1-fra/) | 4400 | 4529 | 4215–4417 | 4.6% | 0.1% | 2.0% |

**Storage**

| Server | fdatasync p50 | p99 | max | Rand 4k read IOPS | write IOPS | read p99 | Seq read | Seq write |
|---|---|---|---|---|---|---|---|---|
| [AWS Lightsail Micro-1GB, Frankfurt](results/aws-lightsail-micro1gb-fra/) | 2.8 ms | 5.3 ms | 31 ms | 2.2k | 0.9k | 11 ms | 61 MiB/s | 64 MiB/s |
| [OVHcloud VPS-1 2027, Warsaw](results/ovh-vps1-2027-waw/) | 0.48 ms | 0.82 ms | 5.2 ms | 20.1k | 8.6k | 1.7 ms | 1230 MiB/s | 1230 MiB/s |
| [Servitro Virtual-1, Frankfurt](results/servitro-virtual1-fra/) | 7.1 ms | 76 ms | 180 ms | 17.0k | 7.3k | 7.2 ms | 384 MiB/s | 384 MiB/s |

**Memory and network**

| Server | Memory MiB/s | Download Mbit/s | Advertised bandwidth |
|---|---|---|---|
| [AWS Lightsail Micro-1GB, Frankfurt](results/aws-lightsail-micro1gb-fra/) | 17893 | 1494 | — |
| [OVHcloud VPS-1 2027, Warsaw](results/ovh-vps1-2027-waw/) | 15378 | 456 | 500 Mbit/s |
| [Servitro Virtual-1, Frankfurt](results/servitro-virtual1-fra/) | 18369 | 1661 | — |

## Suite version 0 (manual runs)

| Server | 7z 1T | 7z all | fdatasync p50 | p99 | max | Rand 4k read IOPS | write IOPS | Seq read | Seq write | Date |
|---|---|---|---|---|---|---|---|---|---|---|
| [OVHcloud VPS-1 2027, Warsaw](results/ovh-vps1-2027-waw/) | 4725 | 9713 | 0.51 ms | 0.74 ms | 9.2 ms | 20.1k | 8.6k | 1158 MiB/s | 1159 MiB/s | 2026-12-13 |
| [Servitro Virtual-1, Frankfurt](results/servitro-virtual1-fra/) | 4347 | 4378 | 9.0 ms | 73 ms | 144 ms | 18.9k | 8.1k | 406 MiB/s | 404 MiB/s | 2026-12-13 |

## Notes

- Sync writes decide it for k3s: OVH's fdatasync p99 stays under 1 ms and Lightsail's is 5.3 ms,
  both inside etcd's 10 ms guideline; Servitro's is 73–76 ms in both suites, 7× over.
- Single-thread: OVH and Servitro are about even (4318, 4400), Lightsail is 25% slower (3296).
  OVH scored 4725 the day before at the same clock, so it varies by ~9% between runs.
  Multi-thread: OVH 9469, Lightsail 5471 (its 2 vCPUs are one core plus hyperthread), Servitro 4529.
- All three hold up under five minutes of load (passes within 2.2–4.6%); steal stays at 0–2%
  apart from one 27% sample on Lightsail. Lightsail is burstable, and this test does not run long
  enough to use up its CPU credits.
- Lightsail's disk is capped at ~3.1k IOPS and ~125 MiB/s (read and write combined), 6–10× below
  the others. OVH has the fastest disk, with 3.2× Servitro's sequential throughput.
- Per month: Servitro 1.67 USD, OVH 4.54 USD (both billed yearly), Lightsail 7.00 USD with only
  1 GB RAM. Downloads reach 1.7 Gbit/s (Servitro), 1.5 Gbit/s (Lightsail) and 456 Mbit/s (OVH,
  advertised 500).

## Adding a run

1. Copy `bench.sh` to the VPS and run it (10–20 minutes). It needs `7zip fio sysbench procps curl`.
2. Copy the run directory it prints into `results/<server-id>/`. For a new server, write
   `server.toml` as described in [FORMAT.md](FORMAT.md).
3. Rebuild this README from `results/`, following the rules in [FORMAT.md](FORMAT.md#readme-summary).
