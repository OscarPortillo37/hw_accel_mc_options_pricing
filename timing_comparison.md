# Timing comparison

| RTL version | Stages / lanes | Period / frequency | Workload | Cycles | Simulated time | Available STA slack |
|---|---:|---:|---|---:|---:|---|
| Unpipelined | 0 / 1 | 2.55 ns / 392.16 MHz configured | Unknown | Unknown | Unknown | Combinational multiplier: 0 ns (0% of period); full accelerator unknown |
| Four-stage pipeline | 4 / 5 | 1.00 ns / 1,000 MHz from testbench source* | 30 batches, 458 paths | 54,360 | 54.360 µs* | Full accelerator unknown |
| Optimized six-stage | 6 / 7 | 0.700 ns / 1,428.57 MHz | 30 batches, 592 paths | 70,602 | 49.4214 µs | Full accelerator unknown |

*The historical four-stage log did not preserve its period; time is conditional
on the 1 ns testbench setting. Simulated time is cycles × period and does not
establish timing closure.

Available multiplier-only STA: combinational `multiplier_32` had 0 ns slack at
2.55 ns (0% of period). `multiplier_32_registered` had +0.55 ns at 2.55 ns
(+21.57%). These are pre-layout block results, not full-accelerator slack.

## Compared with C

For the matching 592-path workload, C verified exact integer results against
RTL. The optimized RTL measured 49.4214 µs; C computation took 145.572 µs median
(100 repetitions), about **2.95× slower**. C whole-process elapsed was 27.858 ms,
including launch, parsing, setup, validation, and output, so it is not directly
comparable to RTL execution. No matching C runs exist for the other versions.
