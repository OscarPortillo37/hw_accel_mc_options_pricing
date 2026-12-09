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

- Thirty batches covering partially occupied lanes, lane reuse, request bubbles, zero payoff, and discounting.
- Independent cycle model checks every product, RNG advancement, 100 updates per path, acceptance limits, and completion pulses.
- Exact integer reference checks the final discounted price.
- Real-valued reference follows the same quantized inputs and RNG sequence without intermediate truncation.
- Reports median, average, and maximum terminal-stock and price errors in raw units and price units.
- These precision reports exclude input quantization and Monte Carlo sampling error.
- Uses a 1 ns clock. Each batch prints `TIMING` with elapsed cycles and ns from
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
