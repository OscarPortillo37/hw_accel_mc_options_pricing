# RTL unit testbenches

## Coverage

### `lsfr_galois_tb.sv`

- Reset seed and 1,024 PRNG transitions; nonzero state.
- Synchronous midstream and held reset.

### `partial_product_gen_tb.sv`

- All eight Booth codes.
- Signed boundaries and random operands.

### `four_radix_decode_tb.sv`

- Signed product reconstruction from all 16 Booth lanes.
- Extrema, bit patterns, random operands, and clocked output updates.

### `ppg_tb.sv`

- Sign extension and shifting across all 16 lanes.
- Zero, negative values, +/-2^32, random inputs, and clocked updates.

### `pg_tb.sv`

- All four input combinations for propagate and generate.

### `gray_tb.sv`

- All eight input combinations for group generate.

### `black_tb.sv`

- All 16 input combinations for group generate and propagate.

### `CSA_64_tb.sv`

- Sum conservation: sum + (carry << 1), modulo 2^64.
- Carry generation, overflow, and random operands.

### `wallace_tb.sv`

- Sum conservation across 16 inputs: sum + (carry << 1).
- Isolated lanes, carry generation, random inputs, and clocked updates.

### `kogge_stone_tb.sv`

- Walking bits, carry chains, overflow, patterns, and random additions.
- Clocked output updates.

AI assistance: OpenAI Codex helped write the testbenches and documentation.
