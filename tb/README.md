# RTL unit testbenches

From the repository root, with VCS on your PATH, run all testbenches:

```sh
make test
```

To compile and run one testbench:

```sh
make compile TB=wallace_tb
make run
```

`make compile` defaults to `lsfr_galois_tb`. The file list in `src/cmd_fl`
includes both RTL and testbenches; `-top` selects which testbench runs.
Run each separately because each calls `$finish` when complete.
Each successful test prints `PASS`; failures call `$fatal`.

All testbenches use a `CLOCK_PERIOD` of 2.55 ns and 1 ps sampling delays.
Each prints a `TIMING SUMMARY` in cycles and ns, with testbench overhead and
full simulation elapsed time shown separately. These are RTL simulation timings,
not proof that every block meets a 2.55 ns hardware timing constraint.

For the single-stage arithmetic tests, the measured window starts at the
initialization edge and ends at the last checked vector. The RNG window covers
its 1,024 updates, excluding later reset checks. The combinational multiplier test checks results 1 ps after each input change,
before a rising edge. Its window spans the first to last stimulus. The logic demo
includes pipeline drain. These streaming test windows are not individual-operation latencies.
The Wallace test includes its new second stage and a final drain cycle.
The divider sums acceptance-to-result intervals for completed nonzero divisions
and reports minimum, average, and maximum latency. Zero-count and aborted requests
are excluded from that sum and included in testbench overhead.

## Coverage

### `lsfr_galois_tb.sv`

- Reset seed and 1,024 PRNG transitions; nonzero state.
- Synchronous midstream and held reset.

### `four_radix_decode_tb.sv`

- Signed product reconstruction from all 16 Booth lanes.
- Extrema, bit patterns, random operands, and clocked output updates.

### `ppg_tb.sv`

- Sign extension and shifting across all 16 lanes.
- Zero, negative values, +/-2^32, random inputs, and clocked updates.

### `wallace_tb.sv`

- Sum conservation across 16 inputs: sum + (carry << 1).
- Isolated lanes, carry generation, random inputs, and clocked updates.
- Checks consecutive inputs across the layer-3 pipeline boundary, including bypass operands.

### `multiplier_tb.sv`

- Checks signed 32-bit and 64-bit combinational multiplication before a rising edge.
- Zero internal registered stages: decode, alignment, Wallace, and Kogge–Stone
  registers are disabled by parameters in the multiplier.
- Standalone component tests retain their registered defaults; the payoff
  accumulator retains its one-cycle adder.

### `kogge_stone_tb.sv`

- Walking bits, carry chains, overflow, patterns, and random additions.
- Clocked output updates.

### `divisor_tb.sv`

- Directed boundaries and 2,000 seeded random divisions, including 1,000 with 10,000 paths.
- Zero divisor, changing input buses after acceptance, reset during computation, and completion pulses.
- Every final quotient must equal unsigned integer division.
- Reports median, average, and maximum absolute error before correction and after correction.
- Separately reports final truncation loss against real-valued division.

### `mc_options_accel_tb.sv`

- Thirty batches covering single-lane reuse, request bubbles, zero payoff, and discounting.
- Independent cycle model checks every product, RNG advancement, 100 updates per path, acceptance limits, and completion pulses.
- Uses one lane: each issue is captured on that same edge, with the next update
  captured one cycle later. The first accepted edge also captures update 1.
- Exact integer reference checks the final discounted price.
- Real-valued reference follows the same quantized inputs and RNG sequence without intermediate truncation.
- Reports median, average, and maximum terminal-stock and price errors in raw units and price units.
- These precision reports exclude input quantization and Monte Carlo sampling error.
- Uses a 2.55 ns clock. Each batch prints `TIMING` with elapsed cycles and ns from
  the first path acceptance edge to the last terminal-stock capture edge, from
  that edge to `price_valid`, and for the total. Reset and sampling delays are excluded.
- The final `TIMING SUMMARY` adds these intervals across all batches and reports
  measured execution separately from testbench overhead and total simulation time, in ns.
- Keep inputs, seeds, and request-bubble settings identical for before/after comparisons.
  RTL simulation measures latency; STA must separately validate the clock period.

Run the new tests separately with VCS.

```sh
make compile TB=divisor_tb
make run
make compile TB=mc_options_accel_tb
make run
```

For an additional 10,000-path integration batch, run `./build/simv +LONG_RUN`
after compiling `mc_options_accel_tb`.

AI assistance: OpenAI Codex helped write the testbenches and documentation.

## Unpipelined timing comparison

This branch has no registers inside either multiplier width. Divider iterations
capture combinational products once per cycle. The 2.55 ns simulation period is
a comparison setting, not a validated hardware clock for this branch. Rerun DC
and PrimeTime; inspect `pt_setup.rpt` for input-to-output timing. The register
setup report intentionally reports no internal registers. Full-system timing
must also include surrounding logic and register setup/clock-to-Q delays.

### Registered multiplier STA measurement

The default synthesis/PrimeTime top is `multiplier_32_registered`, a measurement
wrapper with input and output registers around the entire combinational multiplier.
The accelerator continues to use the original combinational modules.
Synthesis defaults to 2.0 ns (`STA_PERIOD` override); PrimeTime defaults to 2.55 ns
(`STA_ANALYSIS_PERIOD` override) on that same mapped netlist. Registers alone do
not reserve slack: the separate synthesis and analysis targets provide the margin.
Use `pt_register_setup.rpt` to inspect clock-to-Q, multiplier delay, and setup time.
Actual slack depends on synthesis results and must be checked again after layout.

```bash
dc_shell -f synth/multiplier_dc.tcl
pt_shell -f synth/multiplier_pt.tcl
```

For 64-bit characterization, set `STA_TOP=multiplier_64_registered` for both runs.
Existing `multiplier_32` and `multiplier_64` tops remain available for combinational
input-to-output characterization. Simulation clocks remain 2.55 ns.
