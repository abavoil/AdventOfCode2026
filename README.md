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
ai/dayNN.jl           AI-generated solutions (own AGENTS.md)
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

- A solution is any `src/dayNN.jl`, `src/dayNN_anything.jl` or `ai/dayNN.jl`. Human `src/` files may keep several `_suffix` variants of a day and compete for that day's best time; `ai/` keeps one solution per day (a suffix is only for a genuinely different experiment) and uses AlgoDAG to select the fastest verified implementation inside it. AI solutions live in `ai/` under their own [AGENTS.md](./ai/AGENTS.md).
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

For a fresh day, run `make new N=2`: it copies `src/dayXY.jl` to `src/day02.jl`, replaces `dayXY` with `day02` throughout the copy, and creates empty `data/day02.txt` / `data/day02_test.txt`. `make ai N=2` does the same for `ai/day02.jl`.

## Commands

| Command | What it does |
|:---|:---|
| `make` | default: same as `make bench` |
| `make setup` | `Pkg.instantiate()` — install dependencies |
| `make test` | run the utils tests and every day's `@test`s |
| `make bench` | `@btime` each solution, keep best times/memory/allocations, rewrite the generated tables |
| `make bench FORCE=1` | re-measure every solution, ignoring the SHA cache (`make FORCE=1` works too) |
| `make readme` | regenerate the tables from `bench/results.toml` without measuring |
| `make new N=2` | scaffold a new day from `src/dayXY.jl` |
| `make ai N=1` | scaffold `ai/day01.jl` from `ai/dayXY.jl` |

Direct equivalent: `julia --startup-file=no --project=. bench/update_benchmarks.jl` (add `--readme` to skip measuring).

## Benchmarking

Run `make bench` whenever you want to refresh the numbers; commit the resulting `README.md` and `bench/results.toml` together. There is no CI — measurements are local.

Each solution file in `src/` and `ai/` is hashed with SHA256; unchanged files are not re-benchmarked (a cached entry missing its allocation count is stale and gets re-measured). Run `make bench FORCE=1` (or `make FORCE=1`) to bypass the cache and re-measure every discovered file. Every measurement uses `@btime`, and the time, allocation count and bytes are parsed from that same output line. The Memory (allocations) cell shows the byte amount with a decimal unit (B/kB/MB/GB), then the allocation count in parentheses (k/M/G multipliers); values below 1000 are integers, larger ones are rounded to one decimal place. Each folder has one table: human versions in `src/` below, AlgoDAG-tuned AI solutions in `ai/` at the end. Rows are grouped by day and part — the Day cell spans all rows of that day and the Part cell spans every file for that part. Filenames are shown without their folder prefix, but the link still points to the full path. Part 1 rows are light blue, Part 2 light red, and an unimplemented part grey with “— not implemented”. In the human table, **bold** marks the fastest `src/` run of each day and part (filename, time and memory from that run), never an AI result; the table ends with a Total row summing those best human runs. In the AI table, **bold** marks every AI run strictly faster than the best human run for that day and part — an AI row is never bold just for being the fastest AI, but every AI row is bold if that day-part has no human result. `bench/results.toml` keeps the lowest time per day and part ever measured.

Times are machine-dependent: only compare values produced on the same machine.

## Timings and memory

Bold marks the fastest `src/` run of each day and part (filename, time and memory); the Total row sums those best human runs, including allocation counts. Part 1 rows are light blue, Part 2 light red, and unimplemented parts grey.

<!-- SRC_TABLE_START -->
<table>
<tr><th>Day</th><th>Part</th><th>File</th><th>Time</th><th>Memory (allocations)</th></tr>
<tr><td rowspan="4" style="background:#fff">01</td><td rowspan="2" style="background:#e7f1ff">Part 1</td><td style="background:#fff"><a href="src/day01_dense.jl"><code>day01_dense.jl</code></a></td><td style="background:#e7f1ff">7.052 μs</td><td style="background:#e7f1ff">24.9 kB (14)</td></tr>
<tr><td style="background:#fff"><strong><a href="src/day01_sparse.jl"><code>day01_sparse.jl</code></a></strong></td><td style="background:#e7f1ff"><strong>5.306 μs</strong></td><td style="background:#e7f1ff"><strong>8.3 kB (3)</strong></td></tr>
<tr><td rowspan="2" style="background:#ffe3e3">Part 2</td><td style="background:#fff"><a href="src/day01_dense.jl"><code>day01_dense.jl</code></a></td><td style="background:#ffe3e3">8.958 μs</td><td style="background:#ffe3e3">25.0 kB (17)</td></tr>
<tr><td style="background:#fff"><strong><a href="src/day01_sparse.jl"><code>day01_sparse.jl</code></a></strong></td><td style="background:#ffe3e3"><strong>5.611 μs</strong></td><td style="background:#ffe3e3"><strong>8.3 kB (3)</strong></td></tr>
<tr><td rowspan="2" style="background:#fff">02</td><td style="background:#e7f1ff">Part 1</td><td style="background:#fff"><strong><a href="src/day02.jl"><code>day02.jl</code></a></strong></td><td style="background:#e7f1ff"><strong>2.722 μs</strong></td><td style="background:#e7f1ff"><strong>0 B (0)</strong></td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#fff"><strong><a href="src/day02.jl"><code>day02.jl</code></a></strong></td><td style="background:#ffe3e3"><strong>1.321 μs</strong></td><td style="background:#ffe3e3"><strong>0 B (0)</strong></td></tr>
<tr><td rowspan="4" style="background:#fff">03</td><td rowspan="2" style="background:#e7f1ff">Part 1</td><td style="background:#fff"><a href="src/day03.jl"><code>day03.jl</code></a></td><td style="background:#e7f1ff">83.458 μs</td><td style="background:#e7f1ff">0 B (0)</td></tr>
<tr><td style="background:#fff"><strong><a href="src/day03_faster.jl"><code>day03_faster.jl</code></a></strong></td><td style="background:#e7f1ff"><strong>27.458 μs</strong></td><td style="background:#e7f1ff"><strong>1.2 kB (2)</strong></td></tr>
<tr><td rowspan="2" style="background:#ffe3e3">Part 2</td><td style="background:#fff"><a href="src/day03.jl"><code>day03.jl</code></a></td><td style="background:#ffe3e3">7.603 ms</td><td style="background:#ffe3e3">0 B (0)</td></tr>
<tr><td style="background:#fff"><strong><a href="src/day03_faster.jl"><code>day03_faster.jl</code></a></strong></td><td style="background:#ffe3e3"><strong>2.588 ms</strong></td><td style="background:#ffe3e3"><strong>0 B (0)</strong></td></tr>
<tr><td rowspan="2" style="background:#fff">04</td><td style="background:#e7f1ff">Part 1</td><td style="background:#fff"><strong><a href="src/day04.jl"><code>day04.jl</code></a></strong></td><td style="background:#e7f1ff"><strong>153.917 μs</strong></td><td style="background:#e7f1ff"><strong>64 B (2)</strong></td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#fff"><strong><a href="src/day04.jl"><code>day04.jl</code></a></strong></td><td style="background:#ffe3e3"><strong>1.489 ms</strong></td><td style="background:#ffe3e3"><strong>55.9 kB (21)</strong></td></tr>
<tr><td rowspan="2" style="background:#fff">05</td><td style="background:#e7f1ff">Part 1</td><td style="background:#fff"><strong><a href="src/day05.jl"><code>day05.jl</code></a></strong></td><td style="background:#e7f1ff"><strong>67.208 μs</strong></td><td style="background:#e7f1ff"><strong>19.6 kB (615)</strong></td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#fff"><strong><a href="src/day05.jl"><code>day05.jl</code></a></strong></td><td style="background:#ffe3e3"><strong>5.824 ms</strong></td><td style="background:#ffe3e3"><strong>4.0 MB (198.1k)</strong></td></tr>
<tr><td rowspan="4" style="background:#fff">06</td><td rowspan="2" style="background:#e7f1ff">Part 1</td><td style="background:#fff"><strong><a href="src/day06_p1.jl"><code>day06_p1.jl</code></a></strong></td><td style="background:#e7f1ff"><strong>290.500 μs</strong></td><td style="background:#e7f1ff"><strong>1.0 MB (17.4k)</strong></td></tr>
<tr><td style="background:#fff"><a href="src/day06_slow.jl"><code>day06_slow.jl</code></a></td><td style="background:#e7f1ff">22.655 ms</td><td style="background:#e7f1ff">5.7 MB (78.7k)</td></tr>
<tr><td rowspan="2" style="background:#eef0f2">Part 2</td><td style="background:#fff"><a href="src/day06_p1.jl"><code>day06_p1.jl</code></a></td><td style="background:#eef0f2">— not implemented</td><td style="background:#eef0f2">— not implemented</td></tr>
<tr><td style="background:#fff"><a href="src/day06_slow.jl"><code>day06_slow.jl</code></a></td><td style="background:#eef0f2">— not implemented</td><td style="background:#eef0f2">— not implemented</td></tr>
<tr><td rowspan="2" style="background:#fff">07</td><td style="background:#e7f1ff">Part 1</td><td style="background:#fff"><strong><a href="src/day07.jl"><code>day07.jl</code></a></strong></td><td style="background:#e7f1ff"><strong>58.083 μs</strong></td><td style="background:#e7f1ff"><strong>117.2 kB (1.7k)</strong></td></tr>
<tr><td style="background:#eef0f2">Part 2</td><td style="background:#fff"><a href="src/day07.jl"><code>day07.jl</code></a></td><td style="background:#eef0f2">— not implemented</td><td style="background:#eef0f2">— not implemented</td></tr>
<tr><td rowspan="4" style="background:#fff">08</td><td rowspan="2" style="background:#e7f1ff">Part 1</td><td style="background:#fff"><strong><a href="src/day08.jl"><code>day08.jl</code></a></strong></td><td style="background:#e7f1ff"><strong>578.125 ns</strong></td><td style="background:#e7f1ff"><strong>432 B (10)</strong></td></tr>
<tr><td style="background:#fff"><a href="src/day08_slow.jl"><code>day08_slow.jl</code></a></td><td style="background:#e7f1ff">19.292 μs</td><td style="background:#e7f1ff">41.8 kB (175)</td></tr>
<tr><td rowspan="2" style="background:#ffe3e3">Part 2</td><td style="background:#fff"><strong><a href="src/day08.jl"><code>day08.jl</code></a></strong></td><td style="background:#ffe3e3"><strong>951.087 ns</strong></td><td style="background:#ffe3e3"><strong>432 B (10)</strong></td></tr>
<tr><td style="background:#fff"><a href="src/day08_slow.jl"><code>day08_slow.jl</code></a></td><td style="background:#eef0f2">— not implemented</td><td style="background:#eef0f2">— not implemented</td></tr>
<tr><td colspan="3" style="background:#fff"><strong>Total</strong></td><td style="background:#fff">10.515 ms</td><td style="background:#fff">5.3 MB (217.8k)</td></tr>
</table>
<!-- SRC_TABLE_END -->

## Agent notes

Conventions for humans and agents live in [`AGENTS.md`](./AGENTS.md); update it whenever the conventions change. Agents read the day's statement (`ai/statements/dayNN_statement.md`) first — warn and stop if missing — then brainstorm at least two independent approaches (naming their algorithms and data structures) and consult the prior-year solution [encyclopedia](./ai/encyclopedia/INDEX.md). They may read other days' code and all prior-year solutions but never the target day's `src/dayNN*.jl` or `src/day00.jl`.

## AI solutions

`ai/` holds one agent-written solution per day. Alternative implementations live inside that solution as an [AlgoDAG](https://abavoil.github.io/AlgoDAG.jl/) `ChoiceDAG`, which verifies the candidates agree on the sample input and picks the fastest verified path (see the [Advent of Code example](https://abavoil.github.io/AlgoDAG.jl/example_aoc)). Human solutions in `src/` stay untouched; agents read the day's statement first (warn and stop if missing), brainstorm, then may read other days' solutions and all prior-year [encyclopedia](./ai/encyclopedia/INDEX.md) solutions — never the target day's `src/dayNN*.jl` or `src/day00.jl` — and iterate on their own designs. Rules and required skills live in [`ai/AGENTS.md`](./ai/AGENTS.md); the encyclopedia's own rules live in [`ai/encyclopedia/AGENTS.md`](./ai/encyclopedia/AGENTS.md).

Same colored part rows as the [human table](#timings-and-memory): bold marks any AI run strictly faster than the best human run for that day and part, or any AI row when that day and part has no human result. AI solutions have their own table so they never mix with `src/` files.

<!-- AI_TABLE_START -->
<table>
<tr><th>Day</th><th>Part</th><th>File</th><th>Time</th><th>Memory (allocations)</th></tr>
<tr><td rowspan="2" style="background:#fff">01</td><td style="background:#e7f1ff">Part 1</td><td style="background:#fff"><strong><a href="ai/day01.jl"><code>day01.jl</code></a></strong></td><td style="background:#e7f1ff"><strong>4.988 μs</strong></td><td style="background:#e7f1ff"><strong>24.9 kB (10)</strong></td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#fff"><strong><a href="ai/day01.jl"><code>day01.jl</code></a></strong></td><td style="background:#ffe3e3"><strong>4.882 μs</strong></td><td style="background:#ffe3e3"><strong>24.9 kB (10)</strong></td></tr>
<tr><td rowspan="2" style="background:#fff">02</td><td style="background:#e7f1ff">Part 1</td><td style="background:#fff"><strong><a href="ai/day02.jl"><code>day02.jl</code></a></strong></td><td style="background:#e7f1ff"><strong>834.016 ns</strong></td><td style="background:#e7f1ff"><strong>112 B (2)</strong></td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#fff"><strong><a href="ai/day02.jl"><code>day02.jl</code></a></strong></td><td style="background:#ffe3e3"><strong>853.367 ns</strong></td><td style="background:#ffe3e3"><strong>112 B (2)</strong></td></tr>
<tr><td rowspan="2" style="background:#fff">03</td><td style="background:#e7f1ff">Part 1</td><td style="background:#fff"><a href="ai/day03.jl"><code>day03.jl</code></a></td><td style="background:#e7f1ff">31.084 μs</td><td style="background:#e7f1ff">196.9 kB (735)</td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#fff"><strong><a href="ai/day03.jl"><code>day03.jl</code></a></strong></td><td style="background:#ffe3e3"><strong>1.675 ms</strong></td><td style="background:#ffe3e3"><strong>196.9 kB (735)</strong></td></tr>
<tr><td rowspan="2" style="background:#fff">04</td><td style="background:#e7f1ff">Part 1</td><td style="background:#fff"><strong><a href="ai/day04.jl"><code>day04.jl</code></a></strong></td><td style="background:#e7f1ff"><strong>61.791 μs</strong></td><td style="background:#e7f1ff"><strong>672 B (3)</strong></td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#fff"><strong><a href="ai/day04.jl"><code>day04.jl</code></a></strong></td><td style="background:#ffe3e3"><strong>132.125 μs</strong></td><td style="background:#ffe3e3"><strong>53.9 kB (19)</strong></td></tr>
<tr><td rowspan="2" style="background:#fff">05</td><td style="background:#e7f1ff">Part 1</td><td style="background:#fff"><strong><a href="ai/day05.jl"><code>day05.jl</code></a></strong></td><td style="background:#e7f1ff"><strong>3.104 μs</strong></td><td style="background:#e7f1ff"><strong>8.5 kB (38)</strong></td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#fff"><strong><a href="ai/day05.jl"><code>day05.jl</code></a></strong></td><td style="background:#ffe3e3"><strong>253.042 μs</strong></td><td style="background:#ffe3e3"><strong>61.3 kB (19)</strong></td></tr>
<tr><td rowspan="2" style="background:#fff">06</td><td style="background:#e7f1ff">Part 1</td><td style="background:#fff"><strong><a href="ai/day06.jl"><code>day06.jl</code></a></strong></td><td style="background:#e7f1ff"><strong>61.959 μs</strong></td><td style="background:#e7f1ff"><strong>340.8 kB (360)</strong></td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#fff"><strong><a href="ai/day06.jl"><code>day06.jl</code></a></strong></td><td style="background:#ffe3e3"><strong>59.125 μs</strong></td><td style="background:#ffe3e3"><strong>304.0 kB (38)</strong></td></tr>
<tr><td rowspan="2" style="background:#fff">07</td><td style="background:#e7f1ff">Part 1</td><td style="background:#fff"><strong><a href="ai/day07.jl"><code>day07.jl</code></a></strong></td><td style="background:#e7f1ff"><strong>37.916 μs</strong></td><td style="background:#e7f1ff"><strong>107.1 kB (19)</strong></td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#fff"><strong><a href="ai/day07.jl"><code>day07.jl</code></a></strong></td><td style="background:#ffe3e3"><strong>1.504 ms</strong></td><td style="background:#ffe3e3"><strong>586.8 kB (10.1k)</strong></td></tr>
<tr><td rowspan="2" style="background:#fff">08</td><td style="background:#e7f1ff">Part 1</td><td style="background:#fff"><strong><a href="ai/day08.jl"><code>day08.jl</code></a></strong></td><td style="background:#e7f1ff"><strong>395.109 ns</strong></td><td style="background:#e7f1ff"><strong>160 B (4)</strong></td></tr>
<tr><td style="background:#ffe3e3">Part 2</td><td style="background:#fff"><strong><a href="ai/day08.jl"><code>day08.jl</code></a></strong></td><td style="background:#ffe3e3"><strong>790.388 ns</strong></td><td style="background:#ffe3e3"><strong>160 B (4)</strong></td></tr>
</table>
<!-- AI_TABLE_END -->
