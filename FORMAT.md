# Format

How results are stored, and how the README summary is built from them.
The tests themselves are in [METHODOLOGY.md](METHODOLOGY.md).

## Layout

```
results/
  <server-id>/
    server.toml
    <run-id>/
      run.toml
      notes.md            # optional
      <result files>      # names fixed per suite version, see METHODOLOGY.md
```

- **`<server-id>`**: `<provider>-<plan>-<region>`, lowercase, words joined with `-`, ASCII only.
  Example: `ovh-vps1-2027-waw` (OVHcloud, VPS-1 2027, Warsaw). One directory per plan *and* region: the same plan in another
  region is another server.
- **`<run-id>`**: UTC start time of the run, `YYYY-MM-DDTHHMMZ`. Example: `2026-12-13T2200Z`.
  Suite version 0 runs whose start time was not recorded use the date only: `2026-12-13`.
- Result files are the raw output of the commands, unedited. The one exception is removing
  hostnames and IP addresses.

## `server.toml`

Facts about the plan as advertised. Measured values belong in the run.

```toml
# Example values; the provider is fictional.
provider = "ExampleHost"       # required
plan = "Cloud S"               # required, as the provider names it
region = "Frankfurt, DE"       # required
url = "https://..."            # optional, the plan's product page

vcpus = 2                      # required, advertised
ram_gib = 4                    # required, advertised
disk_gib = 40                  # optional
disk_type = "NVMe"             # optional, as advertised
bandwidth = "400 Mbit/s"       # optional, as advertised
traffic = "unlimited"          # optional, monthly allowance
notes = ""                     # optional, e.g. the provider's product line

# Optional, repeat the block each time you see a different price.
[[price]]
amount = 4.99
currency = "EUR"
period = "month"               # month | year
seen = "2026-12-13"
notes = "excl. VAT"            # optional
```

## `run.toml`

```toml
started = 2026-12-13T22:00:00Z # required, same moment as the run-id
suite_version = 1              # required, see METHODOLOGY.md
os = "Debian 13"               # required
kernel = "6.12.100+deb13-cloud-amd64"
cpu_model = "Intel Core Processor (Haswell, no TSX)"   # from lscpu, as the guest sees it

load_before = "0.08 0.03 0.01"     # /proc/loadavg before the run; shows if the VPS was idle
notes = ""                         # one line; longer observations go in notes.md

[tools]                        # versions as reported by each tool
"7zip" = "25.01"
fio = "3.39"
sysbench = "1.0.20"
```

A run with some tests missing is valid: list them in `notes` (for example `"skipped: memory"`).

## Suite version 0 (legacy)

Runs before the scripted suite. Files are text, not JSON:
`7z-mt1.txt`, `7z.txt`, `fio-fsync.txt`, `fio-rand4k.txt`, `fio-seq.txt`.
Parts of the fio output were not kept. Read the same metrics from the text output.
In `run.toml`, `started` is a date when the time was not recorded.

## README summary

The README is rewritten from `results/` (by hand or by an LLM). Instructions for whoever writes it:

1. Use only numbers from the result files. Do not estimate or fill in missing values; write `—`.
2. Make one table per suite version, newest version first. Never put two suite versions in one table.
3. Use one row per server. With several runs, show the **median** and, in parentheses, the
   min–max range, e.g. `4725 (4690–4760)`. With one run, show the value alone.
4. Add a `Runs` column with the number of runs, and a `Last run` column (date).
5. Sort the rows by provider, then plan.
6. Units and rounding:
   - 7z ratings: integer MIPS.
   - Latency: ms, 2 significant digits below 100 ms (`0.51`, `9.2`, `73`), integer above (`144`).
   - IOPS: thousands with one decimal (`18.9k`).
   - Throughput: integer MiB/s for disk, integer Mbit/s for network.
   - Steal: percent, one decimal.
   - Price: per month in the listed currency, latest `[[price]]` only. Yearly prices are
     divided by 12 and marked `/yr`, e.g. `1.67 USD (/yr)`.
7. Link each server name to its directory under `results/`.
8. Below the tables, write at most five short notes comparing the servers. Each note states a
   measured difference and what it means for k3s. Notes from `notes.md` may be included.

### Tables (suite version 1)

**Overview**

| Server | CPU (guest) | vCPUs | RAM | Price/mo | 7z 1T | 7z all | fdatasync p99 | Runs | Last run |

**CPU**

| Server | 7z 1T | 7z all | Sustained min–max | Spread | Steal mean | Steal max |

**Storage**

| Server | fdatasync p50 | p99 | max | Rand 4k read IOPS | write IOPS | read p99 | Seq read | Seq write |

**Memory and network**

| Server | Memory MiB/s | Download Mbit/s | Advertised bandwidth |

### Tables (suite version 0)

| Server | 7z 1T | 7z all | fdatasync p50 | p99 | max | Rand 4k read IOPS | write IOPS | Seq read | Seq write | Date |
