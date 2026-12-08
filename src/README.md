# Monte Carlo fixed-point contract

- Encode spot, strike, path values, payoff, and price as nonnegative signed
  32-bit integers with 20 fractional bits. A raw value represents
  `raw / 2^20`. The resolution is `2^-20` and the maximum is
  `(2^31 - 1) / 2^20`, just below 2048.
- Encode the up, down, and discount factors with the same scale. Convert
  external values to the nearest raw integer, with ties rounded up. Reject
  negative or out-of-range inputs before entering the datapath. For example,
  100 encodes as 104857600 and 1.0 encodes as 1048576.
- Multiply two raw values with the signed 32 × 32 multiplier. The full
  64-bit product has 40 fractional bits. Shift it right by 20 to restore
  the original scale, truncating toward zero for nonnegative values.
  The current RTL assumes the shifted result fits in 31 magnitude bits.
- After the 100th rescaled update, compute `max(stock_raw - strike_raw, 0)`.
  Sum raw payoffs in an unsigned accumulator at the same scale. For a batch
  of up to `N` paths, `31 + ceil(log2(N))` bits suffice. Divide the sum by
  the completed path count with integer truncation, then multiply by the
  discount factor and rescale using the same rule.
