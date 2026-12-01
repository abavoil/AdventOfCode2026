# AGENTS.md — AI-generated solutions

This folder is for solutions written by coding agents. Human solutions live in `src/`; do not edit them. Update this file when the workflow changes.

## Rules

- Load the `kaimon` and `julia-performance` skills before benchmarking or optimizing Julia code here: `kaimon` for the live REPL and `julia-performance` for allocations, type stability, and `@btime` work.
- Solve `data/dayNN.txt`; verify with `data/dayNN_test.txt`.
- Read every human version in `src/dayNN*.jl` and every earlier AI version in `ai/dayNN*.jl` before designing a new one. Reuse whatever is useful.
- Keep multiple versions: `dayNN_v1.jl`, `dayNN_v2.jl`, … Never overwrite a version that has already been measured — create a new file when you iterate, so comparisons stay honest.
- Contract: `solve(lines; part1=false)`, top-level `@test`s against `data/dayNN_test.txt`, then print both answers from `data/dayNN.txt`. `include("utils.jl")` loads the shared helpers through `ai/utils.jl`.
- You own `ai/utils.jl`: add reusable utility functions there (next to the shim to `src/utils.jl`) when a version grows helpers worth sharing. Do not add helpers to `src/utils.jl` — that belongs to the human versions.
- Run `make` (or `make bench`) to benchmark all versions in `src/` and `ai/`; `make readme` only regenerates the tables. `make ai N=1` scaffolds `ai/day01_v1.jl`.
- Never hand-edit the README anchor blocks or `bench/results.toml`; the harness owns them.
- Keep puzzle inputs in the private `data` submodule; never copy them into public files.
