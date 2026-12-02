# AGENTS.md — AI-generated solutions

This folder is for solutions written by coding agents. Human solutions live in `src/`; do not edit them. Update this file when the workflow changes.

## Rules

- Load the `kaimon` and `julia-performance` skills before benchmarking or optimizing Julia code here: `kaimon` for the live REPL and `julia-performance` for allocations, type stability, and `@btime` work.
- Solve `data/dayNN.txt`; verify with `data/dayNN_test.txt`.
- Brainstorm at least two independent approaches first: name the algorithms and data structures each would use and write them down before reading any solution. Then read `src/dayNN*.jl`, other `ai/dayNN*.jl`, and the prior-year solutions indexed in `ai/encyclopedia/INDEX.md` (see `ai/encyclopedia/AGENTS.md`).
- Read every human version in `src/dayNN*.jl` and every other AI version in `ai/dayNN*.jl` before writing the new version. Reuse whatever is useful.
- Keep multiple versions: `dayNN_v1.jl`, `dayNN_v2.jl`, … Never overwrite a version that has already been measured — create a new file when you iterate, so comparisons stay honest.
- Contract: `solve(lines; part1=false)`, top-level `@test`s against `data/dayNN_test.txt`, then print both answers from `data/dayNN.txt`. A version may implement only one part: in the other branch call `throw_not_implemented(part1)` (`part1 || ...` for part 1 only, `part1 && ...` for part 2 only) and print only the implemented answer. `include("utils.jl")` loads the shared helpers through `ai/utils.jl`.
- You own `ai/utils.jl`: add AI-only reusable helpers there (next to the shim to `src/utils.jl`). Helpers useful across multiple days or shared with human solutions (like `throw_not_implemented`) belong in `src/utils.jl`, not `ai/utils.jl`.
- Run `make` (or `make bench`) to benchmark all versions in `src/` and `ai/`; `make readme` only regenerates the tables. `make ai N=1` scaffolds `ai/day01_v1.jl`.
- Never hand-edit the README anchor blocks or `bench/results.toml`; the harness owns them.
- Keep puzzle inputs in the private `data` submodule; never copy them into public files.
