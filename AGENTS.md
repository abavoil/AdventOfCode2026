# AGENTS.md

This is a living document. When a request changes the layout, conventions, commands, or CI, update this file in the same change.

## Project

Advent of Code 2026 solutions in Julia. Code is public (`AdventOfCode2026`); inputs are private in the `data` submodule (`AdventOfCode2026-data`). Clone with `--recurse-submodules`.

## Conventions

- Solutions: `src/dayNN.jl` or `src/dayNN_anything.jl`. The `_suffix` is a version, so all versions of a day compete for the same best time. `src/dayXY.jl` is a template and is ignored by the harness.
- API: `solve(lines; part1=false)`. `part1=true` returns part 1; default returns part 2.
- Inputs: `data/dayNN.txt` (benchmark), `data/dayNN_test.txt` (tests).
- `src/utils.jl` holds only generic helpers carried over from 2025. Include it from a solution when needed. Its tests are in `test/utils.jl`.
- Keep solutions self-contained; do not add dependencies without updating `Project.toml` and committing `Manifest.toml`.

## Commands

- `make setup` — `Pkg.instantiate()`
- `make test` — utils tests plus every day's `@test`s
- `make bench` — benchmark all changed solutions and rewrite the README tables
- `make readme` — rewrite the tables from `bench/results.toml` without measuring
- `make new N=2` — scaffold `src/day02.jl` and empty inputs

## CI and results

- `.github/workflows/bench.yml` runs on push to `main` and manual dispatch, with `contents: write`, and commits `README.md` + `bench/results.toml` back.
- The private submodule needs a `DATA_REPO_TOKEN` repository secret (PAT with read access to the data repo and write access here).
- `bench/update_benchmarks.jl` uses `@btime`, SHA256 caching per version, module isolation, and `Base.invokelatest` for Julia 1.12+ world age. Best time and bytes per day/part live in `bench/results.toml`; the memory table uses the same run as the best time.
- Never hand-edit text between `<!-- TIMINGS_START -->` / `<!-- TIMINGS_END -->` or `<!-- MEMORY_START -->` / `<!-- MEMORY_END -->` — CI regenerates those blocks.
- Times are only comparable on the same runner class.
