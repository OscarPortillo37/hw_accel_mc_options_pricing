# RTL unit testbenches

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

AI assistance: OpenAI Codex helped write the testbenches and documentation.
