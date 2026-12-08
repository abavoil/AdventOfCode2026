# AGENTS.md

This is a living document. When a request changes the layout, conventions, commands, or benchmarking, update this file in the same change.

## Project

Advent of Code 2026 solutions in Julia. Code is public (`AdventOfCode2026`); inputs are private in the `data` submodule (`AdventOfCode2026-data`). Clone with `--recurse-submodules`.

## Conventions

- Solutions: `src/dayNN.jl`, `src/dayNN_anything.jl` (human) and `ai/dayNN.jl` (agent). Human `src/` files may keep several `_suffix` variants of a day and compete for that day's best time; `ai/` keeps one solution per day, with a suffix only for a genuinely different experiment — alternative implementations are chosen inside a solution with [AlgoDAG](https://abavoil.github.io/AlgoDAG.jl/). `src/dayXY.jl` and `ai/dayXY.jl` are templates and are ignored by the harness; scaffolds copy them, replace `dayXY`, and strip the `# Template for ...` line from the copy. `src/day00.jl` is the kept example and is excluded from benchmarks. `ai/AGENTS.md` governs agent-written solutions.
- `.gitignore` allowlists `src/`: only `dayNN[...].jl`, `dayXY.jl` and `utils.jl` are tracked. Add an explicit `!` line for any new helper in `src/`; unmatched files are silently ignored.
- API: `solve(lines; part1=false)`. `part1=true` returns part 1; default returns part 2. Either part may be unimplemented: in the other branch call `throw_not_implemented(part1)` (`part1 || ...` for a part-1-only file, `part1 && ...` for a part-2-only file).
- Inputs: `data/dayNN.txt` (benchmark), `data/dayNN_test.txt` (tests).
- `src/utils.jl` holds functions that prove useful for multiple days. Include it from a solution when needed. Its tests are in `test/utils.jl`.
- `ai/encyclopedia/` is a local reference library of prior-year solutions: read-only git submodules (like `data`) of the 2024 and 2025 repos (`AdventOfCode2024/`, `AdventOfCode2025/`). They are registered in `.gitmodules` and tracked as gitlinks; only `INDEX.md`, `AGENTS.md`, and `TECHNIQUES.md` are ordinary tracked files. Agents read the day's statement (`ai/statements/dayNN_statement.md`) first — warn and stop if missing — brainstorm at least two approaches, then consult the index; they may read other days' code and all prior-year solutions but never the target day's `src/dayNN*.jl` or `src/day00.jl`. Details in `ai/encyclopedia/AGENTS.md`.
- Formatting: `JuliaFormat.toml` at the root governs VS Code Format Document/Selection. The extension does not read `.JuliaFormatter.toml`; keep all options there (with defaults commented) so they are easy to toggle.
- Keep solutions self-contained; do not add dependencies without updating `Project.toml` and committing `Manifest.toml`.
- AI workflow (details in `ai/AGENTS.md`): load the `julia-performance` skill before benchmarking/profiling/optimizing; read the statement and trace one example by hand before coding; write down a brute-force baseline and an efficient approach with complexity estimates in terms of input size, using the brute force to verify answers and the estimates to check scaling; once a first correct efficient solution exists, optimize every costly line/block with [AlgoDAG](https://abavoil.github.io/AlgoDAG.jl/) by offering genuinely different alternatives per step and letting AlgoDAG choose the fastest verified path.

## Commands

- `make` — default goal is `bench`
- `make setup` — `Pkg.instantiate()`
- `make test` — utils tests plus every day's `@test`s
- `make bench` — benchmark all changed solutions and rewrite the README tables
- `make bench FORCE=1` — re-measure every discovered solution, ignoring the SHA cache (plain `make FORCE=1` works too, since `bench` is the default goal)
- `make readme` — rewrite the tables from `bench/results.toml` without measuring
- `make new N=2` — scaffold `src/day02.jl` and empty inputs
- `make ai N=1` — scaffold `ai/day01.jl` from `ai/dayXY.jl`

## Benchmarking and results

- There is no CI. The user runs `make bench` locally from time to time and commits `README.md` + `bench/results.toml` together.
- `bench/update_benchmarks.jl` uses `@btime`, SHA256 caching per version, module isolation, and a Main-resident timing driver entered once with `Base.invokelatest` outside the timed expression (Julia 1.12+ world age; `solve` is measured directly, without `invokelatest` boxing). Best time, bytes and allocation count per day/part live in `bench/results.toml`. Pass `FORCE=1` to `make bench` to bypass the SHA cache and re-measure every discovered file; without it, unchanged files with cached allocation counts are skipped.
- Benchmarks produce one HTML table per folder: `src/` versions under "Timings and memory" and AlgoDAG-tuned AI solutions in `ai/` under "AI solutions" at the end of the README. Columns are `Day | Part | File | Time | Memory (allocations)`: the Memory cell shows the byte amount with a decimal unit (B/kB/MB/GB) followed by the allocation count in parentheses (k/M/G multipliers), with values below 1000 as integers and larger ones rounded to one decimal place. The Day cell spans all rows of that day, the Part cell spans every file for that part, and filenames omit the folder prefix while still linking to the full path. Part 1 is light blue, Part 2 light red, and an unimplemented part grey with "— not implemented". In the human table, bold marks the fastest `src/` run of each day-part (filename, time and memory), independent of AI results, and a Total row sums those best human runs. In the AI table, bold marks every AI run strictly faster than the best human run for that day-part, or any AI run when that day-part has no human result. There is no separate Best runs section.
- Never hand-edit text between `<!-- SRC_TABLE_START -->` / `<!-- SRC_TABLE_END -->` or `<!-- AI_TABLE_START -->` / `<!-- AI_TABLE_END -->` — `make bench` / `make readme` regenerate those blocks.
- Times are only comparable on the same machine.
