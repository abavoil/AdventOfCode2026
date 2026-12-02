# AdventOfCode2026

[![Julia](https://img.shields.io/badge/Julia-1.13-9558b3?logo=julia)](https://julialang.org/)

Julia solutions for [Advent of Code 2026](https://adventofcode.com/2026). Code is public; puzzle inputs live in the private [`AdventOfCode2026-data`](https://github.com/abavoil/AdventOfCode2026-data) submodule and the prior-year reference repos are submodules too, so clones need `git clone --recurse-submodules`.

## Layout

```
src/day00.jl          kept example (last year's Day 1)
src/dayNN.jl          one solution per day
src/dayNN_anything.jl alternative version of the same day
src/utils.jl          generic helpers (compact grid printing, fast parsing, …)
src/dayXY.jl          template, ignored by the harness
ai/dayNN_vM.jl        AI-generated versions (own AGENTS.md)
ai/utils.jl           shim to the shared helpers in src/utils.jl
ai/encyclopedia/      prior-year reference library (own AGENTS.md)
ai/encyclopedia/INDEX.md   hand-maintained index of the submodules
ai/encyclopedia/AdventOfCode2024/  git submodule (like data)
ai/encyclopedia/AdventOfCode2025/  git submodule (like data)
data/dayNN.txt        real input, used for benchmarking
data/dayNN_test.txt   sample input, used by @test
bench/                benchmark harness + persisted best results
```

## Solution contract

- A solution is any `src/dayNN.jl`, `src/dayNN_anything.jl` or `ai/dayNN_vM.jl` — the `_suffix` marks a version, so all versions of a day compete for the same best time. AI versions live in `ai/` under their own [AGENTS.md](./ai/AGENTS.md).
- `src/day00.jl` is documentation only and is never benchmarked.
- It must define `solve(lines; part1=false)`. With `part1=true` it returns part 1, otherwise part 2. A file may implement only one part: in the other branch call `throw_not_implemented(part1)` (`part1 || ...` for part 1 only, `part1 && ...` for part 2 only).
- It should `@test` every implemented part against `data/dayNN_test.txt`. Tests run in `make test` and again when the benchmark harness loads the file.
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

For a fresh day, run `make new N=2`: it copies `src/dayXY.jl` to `src/day02.jl`, replaces `dayXY` with `day02` throughout the copy, and creates empty `data/day02.txt` / `data/day02_test.txt`. `make ai N=2` does the same for `ai/day02_v1.jl`.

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

Direct equivalent: `julia --startup-file=no --project=. bench/update_benchmarks.jl` (add `--readme` to skip measuring).

## Benchmarking

Run `make bench` whenever you want to refresh the numbers; commit the resulting `README.md` and `bench/results.toml` together. There is no CI — measurements are local.

Each version file in `src/` and `ai/` is hashed with SHA256; unchanged files are not re-benchmarked. Every measurement uses `@btime`, and the time and allocation bytes are parsed from that same output line. Parts are measured independently: a version may implement only one part (the other shows `—`), and per-part bests may come from different files. Both tables list every version of each day; the row of the fastest version completing both parts (lowest part 1 + part 2 time) is bold in both tables — the memory table picks the winner by time, not by smallest allocation. `bench/results.toml` keeps the lowest time per day and part ever measured; summed totals appear in the Best runs table only, not in the Timings table. The Best runs section just below keeps only those fastest runs and their memory.

Times are machine-dependent: only compare values produced on the same machine.

## Best runs

Only the fastest run of each day and part, with the memory measured in that same run.

<!-- BEST_START -->
| Day-part | Time | Memory | File |
|:---|:---|:---|:---|
| 01-1 | 3.615 μs | 16 bytes | [`ai/day01_v3.jl`](ai/day01_v3.jl) |
| 01-2 | 3.604 μs | 16 bytes | [`ai/day01_v3.jl`](ai/day01_v3.jl) |
| 02-1 | 2.736 μs | 16 bytes | [`src/day02.jl`](src/day02.jl) |
| 02-2 | 1.342 μs | 16 bytes | [`src/day02.jl`](src/day02.jl) |
| **Total** | 11.297 μs | 64 bytes | — |
<!-- BEST_END -->

## Timings (MacBook Air M2 8GB)

<!-- TIMINGS_START -->
| File | Part 1 | Part 2 |
|:---|:---|:---|
| [`ai/day01_v1.jl`](ai/day01_v1.jl) | 3.760 μs | 3.771 μs |
| [`ai/day01_v2.jl`](ai/day01_v2.jl) | 5.382 μs | 5.375 μs |
| **[`ai/day01_v3.jl`](ai/day01_v3.jl)** | **3.615 μs** | **3.604 μs** |
| [`src/day01_dense.jl`](src/day01_dense.jl) | 7.156 μs | 9.000 μs |
| [`src/day01_sparse.jl`](src/day01_sparse.jl) | 5.312 μs | 5.618 μs |
| **[`src/day02.jl`](src/day02.jl)** | **2.736 μs** | **1.342 μs** |
<!-- TIMINGS_END -->

## Memory use

Allocations from the same runs as the timings above; the bold row is that same fastest version.

<!-- MEMORY_START -->
| File | Part 1 | Part 2 |
|:---|:---|:---|
| [`ai/day01_v1.jl`](ai/day01_v1.jl) | 1.110 KiB | 1.110 KiB |
| [`ai/day01_v2.jl`](ai/day01_v2.jl) | 16 bytes | 16 bytes |
| **[`ai/day01_v3.jl`](ai/day01_v3.jl)** | **16 bytes** | **16 bytes** |
| [`src/day01_dense.jl`](src/day01_dense.jl) | 24.330 KiB | 24.420 KiB |
| [`src/day01_sparse.jl`](src/day01_sparse.jl) | 8.080 KiB | 8.080 KiB |
| **[`src/day02.jl`](src/day02.jl)** | **16 bytes** | **16 bytes** |
<!-- MEMORY_END -->

## Agent notes

Conventions for humans and agents live in [`AGENTS.md`](./AGENTS.md); update it whenever the conventions change. Agents brainstorm at least two independent approaches (naming their algorithms and data structures) before reading any solution, then consult the prior-year solution [encyclopedia](./ai/encyclopedia/INDEX.md) before reading the current-year `src/` versions.

## AI solutions

`ai/` holds agent-written versions. Human versions in `src/` stay untouched; agents brainstorm first, then read all of them along with the prior-year [encyclopedia](./ai/encyclopedia/INDEX.md), keep several `dayNN_vM.jl` files, and iterate on their own designs. Rules and required skills live in [`ai/AGENTS.md`](./ai/AGENTS.md); the encyclopedia's own rules live in [`ai/encyclopedia/AGENTS.md`](./ai/encyclopedia/AGENTS.md).
