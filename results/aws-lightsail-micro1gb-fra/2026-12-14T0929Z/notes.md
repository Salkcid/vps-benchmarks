- The 2 vCPUs are one core and its hyperthread sibling (`lscpu`: 1 core, 2 threads per core),
  so `7z b` gains only 1.7× over one thread.
- Burstable instance: 5 minutes of full CPU load did not use up the credits (passes within 2.2%),
  so these numbers show burst speed, not the baseline after the credits run out.
- Steal was near zero except one vmstat sample at 27%.
- Random 4k totals ~3.1k IOPS and sequential ~125 MiB/s read+write combined: looks like a
  provider cap on the volume, not the drive's speed.
- Memory: 909 MB visible, ~480 MB free with wg-easy stopped; 7z needs ~440 MB.
