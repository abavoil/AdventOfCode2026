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
| `make bench` | `@btime` each solution, keep best times/memory, rewrite the generated tables |
| `make readme` | regenerate the tables from `bench/results.toml` without measuring |
| `make new N=2` | scaffold a new day from `src/dayXY.jl` |
| `make ai N=1` | scaffold `ai/day01_v1.jl` from `ai/dayXY.jl` |

Direct equivalent: `julia --startup-file=no --project=. bench/update_benchmarks.jl` (add `--readme` to skip measuring).

## Benchmarking

Run `make bench` whenever you want to refresh the numbers; commit the resulting `README.md` and `bench/results.toml` together. There is no CI — measurements are local.

Each version file in `src/` and `ai/` is hashed with SHA256; unchanged files are not re-benchmarked. Every measurement uses `@btime`, and the time and allocation bytes are parsed from that same output line. Timings and memory share one table per folder: human versions in `src/` below, AI versions in `ai/` in their own table at the end of this README. Each file spans two rows — Part 1 on light blue, Part 2 on light red, and an unimplemented part on grey with “— not implemented”. **Bold** marks only the best measured run of that day and part (time and memory from that same run); the winning file may be in the other table, and the two parts of a day may have different winners. `bench/results.toml` keeps the lowest time per day and part ever measured; summed totals appear in the Best runs table only. The Best runs section above keeps those fastest runs and their memory.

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
| 03-1 | 27.708 μs | 1.170 KiB | [`src/day03_faster.jl`](src/day03_faster.jl) |
| 03-2 | 2.588 ms | 16 bytes | [`src/day03_faster.jl`](src/day03_faster.jl) |
| 04-1 | 151.375 μs | 80 bytes | [`src/day04.jl`](src/day04.jl) |
| 04-2 | 1.488 ms | 54.640 KiB | [`src/day04.jl`](src/day04.jl) |
| **Total** | 4.266 ms | 55.966 KiB | — |
<!-- BEST_END -->

## Timings and memory

Part 1 rows are light blue, Part 2 light red, and unimplemented parts grey; bold time and memory mark the best measured run for that day-part, even when the winner is in the [AI table](#ai-solutions).

<!-- SRC_TABLE_START -->
<table>
<tr><th>File</th><th>Part</th><th>Time</th><th>Memory</th></tr>
<tr><td rowspan="2" style="background:#fff"><a href="src/day01_dense.jl"><code>src/day01_dense.jl</code></a></td><td style="background:#e7f1ff">Part 1</td><td style="background:#e7f1ff">7.156 μs</td><td style="background:#e7f1ff">24.330 KiB</td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#ffe3e3">9.000 μs</td><td style="background:#ffe3e3">24.420 KiB</td></tr>
<tr><td rowspan="2" style="background:#fff"><a href="src/day01_sparse.jl"><code>src/day01_sparse.jl</code></a></td><td style="background:#e7f1ff">Part 1</td><td style="background:#e7f1ff">5.312 μs</td><td style="background:#e7f1ff">8.080 KiB</td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#ffe3e3">5.618 μs</td><td style="background:#ffe3e3">8.080 KiB</td></tr>
<tr><td rowspan="2" style="background:#fff"><a href="src/day02.jl"><code>src/day02.jl</code></a></td><td style="background:#e7f1ff">Part 1</td><td style="background:#e7f1ff"><strong>2.736 μs</strong></td><td style="background:#e7f1ff"><strong>16 bytes</strong></td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#ffe3e3"><strong>1.342 μs</strong></td><td style="background:#ffe3e3"><strong>16 bytes</strong></td></tr>
<tr><td rowspan="2" style="background:#fff"><a href="src/day03.jl"><code>src/day03.jl</code></a></td><td style="background:#e7f1ff">Part 1</td><td style="background:#e7f1ff">83.833 μs</td><td style="background:#e7f1ff">0 bytes</td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#ffe3e3">7.564 ms</td><td style="background:#ffe3e3">16 bytes</td></tr>
<tr><td rowspan="2" style="background:#fff"><a href="src/day03_faster.jl"><code>src/day03_faster.jl</code></a></td><td style="background:#e7f1ff">Part 1</td><td style="background:#e7f1ff"><strong>27.708 μs</strong></td><td style="background:#e7f1ff"><strong>1.170 KiB</strong></td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#ffe3e3"><strong>2.588 ms</strong></td><td style="background:#ffe3e3"><strong>16 bytes</strong></td></tr>
<tr><td rowspan="2" style="background:#fff"><a href="src/day04.jl"><code>src/day04.jl</code></a></td><td style="background:#e7f1ff">Part 1</td><td style="background:#e7f1ff"><strong>152.250 μs</strong></td><td style="background:#e7f1ff"><strong>80 bytes</strong></td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#ffe3e3"><strong>1.491 ms</strong></td><td style="background:#ffe3e3"><strong>54.640 KiB</strong></td></tr>
</table>
<!-- SRC_TABLE_END -->

## Agent notes

Conventions for humans and agents live in [`AGENTS.md`](./AGENTS.md); update it whenever the conventions change. Agents read the day's statement (`ai/statements/dayNN_statement.md`) first — warn and stop if missing — then brainstorm at least two independent approaches (naming their algorithms and data structures) and consult the prior-year solution [encyclopedia](./ai/encyclopedia/INDEX.md). They may read other days' code and all prior-year solutions but never the target day's `src/dayNN*.jl` or `src/day00.jl`.

## AI solutions

`ai/` holds agent-written versions. Human versions in `src/` stay untouched; agents read the day's statement first (warn and stop if missing), brainstorm, then may read other days' versions and all prior-year [encyclopedia](./ai/encyclopedia/INDEX.md) solutions — never the target day's `src/dayNN*.jl` or `src/day00.jl` — keep several `dayNN_vM.jl` files, and iterate on their own designs. Rules and required skills live in [`ai/AGENTS.md`](./ai/AGENTS.md); the encyclopedia's own rules live in [`ai/encyclopedia/AGENTS.md`](./ai/encyclopedia/AGENTS.md).

Same colored part rows and bold best-run rule as the [human table](#timings-and-memory); AI versions have their own table so they never mix with `src/` files.

<!-- AI_TABLE_START -->
<table>
<tr><th>File</th><th>Part</th><th>Time</th><th>Memory</th></tr>
<tr><td rowspan="2" style="background:#fff"><a href="ai/day01_v1.jl"><code>ai/day01_v1.jl</code></a></td><td style="background:#e7f1ff">Part 1</td><td style="background:#e7f1ff">3.760 μs</td><td style="background:#e7f1ff">1.110 KiB</td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#ffe3e3">3.771 μs</td><td style="background:#ffe3e3">1.110 KiB</td></tr>
<tr><td rowspan="2" style="background:#fff"><a href="ai/day01_v2.jl"><code>ai/day01_v2.jl</code></a></td><td style="background:#e7f1ff">Part 1</td><td style="background:#e7f1ff">5.382 μs</td><td style="background:#e7f1ff">16 bytes</td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#ffe3e3">5.375 μs</td><td style="background:#ffe3e3">16 bytes</td></tr>
<tr><td rowspan="2" style="background:#fff"><a href="ai/day01_v3.jl"><code>ai/day01_v3.jl</code></a></td><td style="background:#e7f1ff">Part 1</td><td style="background:#e7f1ff"><strong>3.615 μs</strong></td><td style="background:#e7f1ff"><strong>16 bytes</strong></td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#ffe3e3"><strong>3.604 μs</strong></td><td style="background:#ffe3e3"><strong>16 bytes</strong></td></tr>
</table>
<!-- AI_TABLE_END -->
