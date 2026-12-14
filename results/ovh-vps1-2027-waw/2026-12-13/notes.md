- Multi-threaded 7z compression used 160–170% of 200%, decompression ~198%. Two-thread compression
  is partly memory-bound, so this is not necessarily steal.
- Random 4k read latency stays between 1.35 and 1.68 ms from p1 to p99, which looks like a
  provider IOPS cap around ~29k combined.
