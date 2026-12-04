# AGENTS.md — prior-year solution encyclopedia

## Purpose

A local reference library of prior-year Advent of Code solutions. Agents read the day's statement first, brainstorm their own approaches, then consult these solutions for techniques, data structures and implementation ideas before (or while) writing their own version. They may read other days' code and all prior-year solutions but never the target day's `src/dayNN*.jl` or `src/day00.jl`. It is a source of ideas, not a source of code to copy verbatim.

## Directory structure

```
ai/encyclopedia/
├── AGENTS.md                 this file (tracked)
├── INDEX.md                  hand-maintained index (tracked)
├── TECHNIQUES.md             reusable Julia performance tricks (tracked)
├── AdventOfCode2024/         git submodule (like data), read-only
└── AdventOfCode2025/         git submodule (like data), read-only
```

Submodules are **read-only**: never edit files inside them, never commit them. The year repos are real git submodules registered in `.gitmodules` and tracked as gitlinks, just like the top-level `data` submodule; only `INDEX.md` and this `AGENTS.md` are committed as ordinary files in the parent repo. Each year repo has its own private `data` submodule, which is not initialized here, so those `data/` directories stay empty. A fresh clone of this repo needs `git clone --recurse-submodules` (or `git submodule update --init` inside an existing clone).

## INDEX.md entry format

Group by year (`## YYYY`), one row per day in a three-column table:

```
| Day | Solutions | Techniques / notes |
|:---|:---|:---|
| NN | [`dayNN.jl`](./AdventOfCodeYYYY/src/dayNN.jl) | short inferred technique note |
```

Rules for rows:

- Link every solution file for that day, primary version first, comma-separated. Include alternate/version files (`dayNNp2.jl`, `dayNN_v2.jl`, "copy" files, etc.).
- Links are relative to `INDEX.md`: `./AdventOfCodeYYYY/src/dayNN.jl` for 2024-style repos, `./AdventOfCodeYYYY/dayNN.jl` for root-level repos. Wrap the target in `<...>` when the file name contains spaces, e.g. `[`day19 copy`](<./AdventOfCode2024/src/day19 copy.jl>)`.
- Keep the `Day` column as a zero-padded number so rows sort cleanly.
- Omit the note rather than guess one. A note must be inferable from reading that file — name the concrete algorithm or data structure (`Dijkstra`, `union-find`, `memoized recursion`, `SparseArrays`, `Gaussian elimination`), not a vague label.
- Spot-check new links with `test -f` from `ai/encyclopedia/` before committing.

## Adding a new year

1. **Clone from GitHub, never from a local checkout** — the user specifically needs an independent copy from GitHub, not a checkout of this repo. Add it as a submodule, mirroring the top-level `data` entry:

   ```
   git submodule add https://github.com/abavoil/AdventOfCodeYYYY.git ai/encyclopedia/AdventOfCodeYYYY
   ```

   Do not pass `--recursive` (the `data` submodule is not recursive, and the year repos' private `data/` inputs stay empty). Confirm with `git submodule status` and `git status --short` that the path is registered in `.gitmodules` and shows as a staged submodule addition, not an untracked clone.

2. Explore the submodule's layout (`find . -name '*.jl' -not -path './.git/*'`), read the solutions, and add a `## YYYY` section with one row per day following the format above. Note where solutions live (`src/` vs. repository root) and whether the repo has shared helpers worth linking.

3. Spot-check several links with `test -f`, then commit only `INDEX.md` (and this file if changed), alongside the staged `.gitmodules` and gitlink.

## When to consult it

- **Before** reading any solution: brainstorm at least two independent approaches and name the algorithms/data structures each would use.
- **Then** browse `INDEX.md` for prior-year days that look related, and read the linked solutions for techniques.
- **Then** consult other days' `ai/dayNN*.jl` versions (never the target day's `src/dayNN*.jl` nor `src/day00.jl`), as required by `ai/AGENTS.md`.
- **For optimization**, see [`TECHNIQUES.md`](./TECHNIQUES.md) — general, reusable Julia performance tricks that worked in this repo.

Do not let the encyclopedia replace brainstorming, and do not treat its code as the current year's contract — solutions here use each repo's own conventions (e.g. `solve(lines)` returning `(p1, p2)`), not this repo's `solve(lines; part1=false)`.
