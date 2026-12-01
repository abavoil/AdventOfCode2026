# AdventOfCode2026

[![Julia](https://img.shields.io/badge/Julia-1.13-9558b3?logo=julia)](https://julialang.org/)

Julia solutions for [Advent of Code 2026](https://adventofcode.com/2026). Code is public; puzzle inputs live in the private [`AdventOfCode2026-data`](https://github.com/abavoil/AdventOfCode2026-data) submodule, so clones need `git clone --recurse-submodules`.

## Layout

```
src/day00.jl          kept example (last year's Day 1)
src/dayNN.jl          one solution per day
src/dayNN_anything.jl alternative version of the same day
src/utils.jl          generic helpers (compact grid printing, fast parsing, …)
src/dayXY.jl          template, ignored by the harness
ai/dayNN_vM.jl        AI-generated versions (own AGENTS.md)
ai/utils.jl           shim to the shared helpers in src/utils.jl
data/dayNN.txt        real input, used for benchmarking
data/dayNN_test.txt   sample input, used by @test
bench/                benchmark harness + persisted best results
```

## Solution contract

- A solution is any `src/dayNN.jl`, `src/dayNN_anything.jl` or `ai/dayNN_vM.jl` — the `_suffix` marks a version, so all versions of a day compete for the same best time. AI versions live in `ai/` under their own [AGENTS.md](./ai/AGENTS.md).
- `src/day00.jl` is documentation only and is never benchmarked.
- It must define `solve(lines; part1=false)`. With `part1=true` it returns part 1, otherwise part 2.
- It should `@test` both parts against `data/dayNN_test.txt`. Tests run in `make test` and again when the benchmark harness loads the file.
- `data/dayNN.txt` is the measured input. Days without it are skipped.

## The example: last year's Day 1

`src/day00.jl` is last year's Day 1 kept as a runnable template. It follows the contract above, but is excluded from benchmarks — it documents the workflow rather than being a 2026 puzzle:

```julia
using Test

# Last year's Day 1, kept as the worked example for the 2026 solution contract.
function solve(lines; part1=false)
    n = length(lines)
    l1 = Vector{Int}(undef, n)
    l2 = Vector{Int}(undef, n)

    for (i, line) in enumerate(lines)
        l1[i], l2[i] = parse.(Int, split(line))
    end

    if part1
        return sum(abs.(sort(l1) .- sort(l2)))
    else
        return sum(x * count(==(x), l1) * count(==(x), l2) for x in intersect(unique(l1), unique(l2)))
    end
end

@test solve(readlines("data/day00_test.txt"); part1=true) == 11
@test solve(readlines("data/day00_test.txt")) == 31

lines = readlines("data/day00.txt")
println(solve(lines; part1=true))
println(solve(lines))
```

For a fresh day, run `make new N=2`: it copies `src/dayXY.jl` to `src/day02.jl` and creates empty `data/day02.txt` / `data/day02_test.txt`.

## Commands

| Command | What it does |
|:---|:---|
| `make` | default: same as `make bench` |
| `make setup` | `Pkg.instantiate()` — install dependencies |
| `make test` | run the utils tests and every day's `@test`s |
| `make bench` | `@btime` each solution, keep best times/memory, rewrite both tables |
| `make readme` | regenerate both tables from `bench/results.toml` without measuring |
| `make new N=2` | scaffold a new day from `src/dayXY.jl` |
| `make ai N=1` | scaffold `ai/day01_v1.jl` from `ai/dayXY.jl` |

Direct equivalent: `julia --project bench/update_benchmarks.jl` (add `--readme` to skip measuring).

## Benchmarking

Run `make bench` whenever you want to refresh the numbers; commit the resulting `README.md` and `bench/results.toml` together. There is no CI — measurements are local.

Each version file in `src/` and `ai/` is hashed with SHA256; unchanged files are not re-benchmarked. Every measurement uses `@btime`, and the time and allocation bytes are parsed from that same output line. Both tables list every version of each day; the row of the fastest version (lowest part 1 + part 2 time) is bold in both tables — the memory table picks the winner by time, not by smallest allocation. `bench/results.toml` keeps the lowest time per day and part ever measured; total rows sum those bests. The Best runs section at the end keeps only those fastest runs and their memory.

Times are machine-dependent: only compare values produced on the same machine.

## Timings (MacBook Air M2 8GB)

<!-- TIMINGS_START -->
| File | Part 1 | Part 2 |
|:---|:---|:---|
| [`src/day01_dense.jl`](src/day01_dense.jl) | 7.156 μs | 9.000 μs |
| **[`src/day01_sparse.jl`](src/day01_sparse.jl)** | **5.312 μs** | **5.618 μs** |
| **Total (best of each day)** | **5.312 μs** | **5.597 μs** |
<!-- TIMINGS_END -->

## Memory use

Allocations from the same runs as the timings above; the bold row is that same fastest version.

<!-- MEMORY_START -->
| File | Part 1 | Part 2 |
|:---|:---|:---|
| [`src/day01_dense.jl`](src/day01_dense.jl) | 24.330 KiB | 24.420 KiB |
| **[`src/day01_sparse.jl`](src/day01_sparse.jl)** | **8.080 KiB** | **8.080 KiB** |
<!-- MEMORY_END -->

## Agent notes

Conventions for humans and agents live in [`AGENTS.md`](./AGENTS.md); update it whenever the conventions change.

## AI solutions

`ai/` holds agent-written versions. Human versions in `src/` stay untouched; agents read all of them, keep several `dayNN_vM.jl` files, and iterate on their own designs. Rules and required skills live in [`ai/AGENTS.md`](./ai/AGENTS.md).

## Best runs

Only the fastest run of each day and part, with the memory measured in that same run.

<!-- BEST_START -->
| Day | Part | Time | Memory | Version |
|:---|:---|:---|:---|:---|
| 01 | 1 | 5.312 μs | 8.080 KiB | [`day01_sparse.jl`](src/day01_sparse.jl) |
| 01 | 2 | 5.597 μs | 8.080 KiB | [`day01_sparse.jl`](src/day01_sparse.jl) |
<!-- BEST_END -->
