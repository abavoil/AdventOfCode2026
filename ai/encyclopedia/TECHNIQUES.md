# Reusable performance techniques

General Julia speedups drawn from this repo's solutions. They are ideas, not code to copy verbatim — apply where they fit and verify with `@btime`/`@allocated`.

## Measure first

- Compare before/after in one Julia process with `BenchmarkTools.@btime` and `@allocated`; concurrent benchmark noise makes cross-process comparisons misleading.
- Check inference with `code_typed` / `@code_warntype` — no `Any`/`Union` in hot loops.

## Views and allocations

- Prefer views over copies: use `codeunits`, `view`/`@views`, and `SubString` where possible; never copy each input line into a fresh vector.
- Avoid allocating new arrays and `Dict`s inside hot loops.
- Use a bucket `Vector` indexed by small dense integer keys instead of a `Dict`; reserve a `Dict` for coordinate compression or genuinely sparse keys.
- `sizehint!` when growing a vector from an estimate; keep hot-loop state in typed registers/structs, avoid `Any`/`Union`.

## Tables and parsing

- Byte-level lookup tables (256-entry byte→value, precomputed transition/distance tables) beat repeated `findfirst`/`mod`.
- Replace `parse(Int, line)` with an in-place digit loop when the format is known.

## Enumeration and representation

- Single-pass top-k selection beats sorting all candidates.
- Sparse pair scans beat allocating a temporary bitset per row pair; parity grouping can halve pair enumeration.
- Stride walks over residue classes beat per-index modulo plus scratch buffers.

## Debug instrumentation

- Temporarily keep a global counter array that counts how many times each data item is read/written to locate repeated work. Remove it or leave it commented out — never in the final version.

## AlgoDAG integration

- Give AlgoDAG genuinely different alternatives for each costly step, verify with `test_input`/`expected_test`, tune once at load time, `compile_plan` in memory, and qualify `AlgoDAG.tune!` (`BenchmarkTools` also exports `tune!`).
