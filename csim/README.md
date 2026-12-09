# C benchmarks

`reference.c` is copied unchanged from main. Its two 30,000-path cases are not
comparable to the RTL end-to-end suite (different parameters, lane count, RNG bit).

`benchmark.c` replays an exported workload from `mc_options_accel_tb`. The export
records every batch's raw Q20 inputs and every issued update's path ID and LFSR
selection bit, plus checked payoff totals, prices, and RTL measured cycle counts.
It adds no random draws and does not change simulated cycle counts.

Generate the workload on a machine with VCS, from the repository root:

```bash
make compile TB=mc_options_accel_tb
(cd build && ./simv +CSIM_TRACE=csim_workload.txt)
make csim-benchmark
```

Confirm the RTL run prints `PASS mc_options_accel` before using its trace.
The default runs the standard 30 batches; append `+LONG_RUN` to include the long
case. For an existing trace, use `make csim-benchmark CSIM_TRACE=/path/to/trace`.
To benchmark locally, copy the generated trace here as `build/csim_workload.txt`.

The benchmark compiles with `-O2`, checks the sum and price of every batch on every
repetition, and reports start/stop UTC timestamps and monotonic wall times. The
report is `build/csim/matched_timing.txt`. Set `CSIM_REPETITIONS=1` for one run;
the default 100 repetitions reports min/median/mean to expose timing variability.
Python 3 wraps a separate one-repetition run to record process start/stop UTC
timestamps and monotonic elapsed time, including process launch, trace parsing,
allocation, initialization, calculation, validation, output, and cleanup.
Compilation is excluded. With `CSIM_REPETITIONS=1`, only that single run executes;
otherwise a second process collects the requested repeated computation samples.
Whole-process elapsed is distinct from the computation timings described below
and from VCS host execution time or RTL simulated time.

Measured computation starts at the first stock update and ends after final
pricing, including payoff accumulation, native integer division, and discounting.
Parsing, allocation, initialization, checking, and printing are excluded. Timer
and replay-loop overhead remain included. This is a software implementation of
the same calculation, not a cycle simulation of the hardware divider. Bubbles
preserve the RTL assignment of random draws to paths, but impose no CPU idle wait.
The RTL edge-to-edge convention and CPU instruction boundaries are not identical.

The 24 random batches and bubbles are taken from VCS itself: a seed alone is not
used to guess its `$urandom` sequence. Therefore a new export matches its associated
RTL run, not necessarily the historical 458-path run from another pipeline branch.
Report the exported path count and RTL cycle count alongside the software timing.
