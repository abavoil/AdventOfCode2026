# Prior-year solution encyclopedia

This directory holds **git submodules**, just like the top-level `data` submodule: [`AdventOfCode2024`](./AdventOfCode2024) and [`AdventOfCode2025`](./AdventOfCode2025), added from `https://github.com/abavoil/AdventOfCode2024.git` and `https://github.com/abavoil/AdventOfCode2025.git` (clone from GitHub, never from a local checkout). They are a read-only reference library: read the day's statement first (warn and stop if missing), brainstorm your own approaches, then browse these solutions for techniques and data structures. You may read other days' code and all prior-year solutions, but never the target day's `src/dayNN*.jl` or `src/day00.jl`. The year repos are tracked as gitlinks in `.gitmodules`, not copied into this repo; only this `INDEX.md` and the directory's `AGENTS.md` are ordinary tracked files. A fresh clone needs `git clone --recurse-submodules` (or `git submodule update --init`).

Technique notes below are inferred from the code itself; a file listed without a note has no obvious single label. Variants and alternate versions are included so you can compare implementations. File names containing spaces are linked with angle brackets. For general, reusable Julia performance tricks see [`TECHNIQUES.md`](./TECHNIQUES.md).

## 2024

Solutions live in `src/`. Shared helpers: [`utils.jl`](./AdventOfCode2024/src/utils.jl) plus [`src/utils/`](./AdventOfCode2024/src/utils/) (`correlation.jl`, `io.jl`, `priority_queue.jl`, `runtests.jl`).

| Day | Solutions | Techniques / notes |
|:---|:---|:---|
| 01 | [`day01.jl`](./AdventOfCode2024/src/day01.jl) | sorted pairwise absolute differences; part 2 counts shared values with a frequency-weighted sum |
| 02 | [`day02.jl`](./AdventOfCode2024/src/day02.jl) | `diff`-based monotonicity check; part 2 retries the report with each element removed |
| 03 | [`day03.jl`](./AdventOfCode2024/src/day03.jl) | regex `eachmatch` for `mul(...)`; streaming `do`/`don't` state via `Stateful` iterators |
| 04 | [`day04.jl`](./AdventOfCode2024/src/day04.jl) | matrix kernel counting (`count_kernels`, `diagm`) for pattern detection |
| 05 | [`day05.jl`](./AdventOfCode2024/src/day05.jl) | rule pairs stored in a `Set`, used as a custom `lt` comparator for `issorted`/`sort` |
| 06 | [`day06.jl`](./AdventOfCode2024/src/day06.jl) | grid simulation of a patrolling guard; `SparseArrays` |
| 07 | [`day07.jl`](./AdventOfCode2024/src/day07.jl) | DFS over operator combinations, including digit concatenation |
| 08 | [`day08.jl`](./AdventOfCode2024/src/day08.jl) | `Dict` of frequency → `Set` of positions; pairwise offsets extended along the line (`CartesianIndex`) |
| 09 | [`day09.jl`](./AdventOfCode2024/src/day09.jl) | disk-defragmentation simulation over blocks/free holes indexed by size |
| 10 | [`day10.jl`](./AdventOfCode2024/src/day10.jl), [`day10fast.jl`](./AdventOfCode2024/src/day10fast.jl) | recursive trail search on a height map; `day10` memoizes with a `mem` table, `day10fast` floods with `search_trails!` |
| 11 | [`day11.jl`](./AdventOfCode2024/src/day11.jl) | memoized recursion (`count_stones`) over stone splits and blinks |
| 12 | [`day12.jl`](./AdventOfCode2024/src/day12.jl), [`day12fp1fast.jl`](./AdventOfCode2024/src/day12fp1fast.jl) | flood-fill connected regions and perimeter cost (`norm`/`⋅`); `fp1fast` uses a `mutable struct Region` |
| 13 | [`day13.jl`](./AdventOfCode2024/src/day13.jl) | 2×2 linear system solved with a determinant (Cramer-style) for claw machines |
| 14 | [`day14.jl`](./AdventOfCode2024/src/day14.jl) | modular position updates and grid rendering (`compute_room!`) |
| 15 | [`day15.jl`](./AdventOfCode2024/src/day15.jl) | grid pushing simulation with chains of obstacles; `SparseArrays` + cache |
| 16 | [`day16.jl`](./AdventOfCode2024/src/day16.jl), [`day16CI.jl`](./AdventOfCode2024/src/day16CI.jl), [`day16efficient.jl`](./AdventOfCode2024/src/day16efficient.jl), [`day16NestedTuple.jl`](./AdventOfCode2024/src/day16NestedTuple.jl), [`day16SA.jl`](./AdventOfCode2024/src/day16SA.jl), [`day16testOK.jl`](./AdventOfCode2024/src/day16testOK.jl) | Dijkstra over (row, col, direction) states plus reverse traversal of optimal paths; variants swap the state encoding (sparse arrays, `StaticArrays`, nested tuples) |
| 17 | [`day17.jl`](./AdventOfCode2024/src/day17.jl), [`day17p2.jl`](./AdventOfCode2024/src/day17p2.jl) | custom `Computer` VM; self-replication search by reverse-engineering bit patterns (`find_A2`) |
| 18 | [`day18.jl`](./AdventOfCode2024/src/day18.jl), [`day18p2.jl`](./AdventOfCode2024/src/day18p2.jl), [`day18p2_2.jl`](./AdventOfCode2024/src/day18p2_2.jl) | grid shortest path for falling bytes (sequential `argmin` relaxation); part 2 notes A* + binary search |
| 19 | [`day19.jl`](./AdventOfCode2024/src/day19.jl), [`day19 copy.jl`](<./AdventOfCode2024/src/day19 copy.jl>), [`day19 copy 2.jl`](<./AdventOfCode2024/src/day19 copy 2.jl>), [`day19 copy 3.jl`](<./AdventOfCode2024/src/day19 copy 3.jl>), [`day19 copy 4.jl`](<./AdventOfCode2024/src/day19 copy 4.jl>) | memoized recursion (`nb_ways`) counting ways to build designs from patterns |
| 20 | [`day20.jl`](./AdventOfCode2024/src/day20.jl), [`day20_OYL.jl`](./AdventOfCode2024/src/day20_OYL.jl), [`day20p2.jl`](./AdventOfCode2024/src/day20p2.jl) | Dijkstra distances over a wall grid, then count time saved by "cheating" through walls; `day20_OYL` uses `manhattan_circle` boundary checks |
| 21 | [`day21.jl`](./AdventOfCode2024/src/day21.jl) | cached shortest move sequence for each key pair, recursively expanded across keypad layers |
| 22 | [`day22.jl`](./AdventOfCode2024/src/day22.jl), [`day22p2.jl`](./AdventOfCode2024/src/day22p2.jl) | modular arithmetic with doubling tables (`modlist` for powers-of-two iteration counts); part 2 adds an `(iterations, n^iterations)` cache |
| 23 | [`day23.jl`](./AdventOfCode2024/src/day23.jl), [`day23p2.jl`](./AdventOfCode2024/src/day23p2.jl), [`day23p2_2.jl`](./AdventOfCode2024/src/day23p2_2.jl) | triangles over a sorted edge list with `searchsorted`; part 2 uses Bron–Kerbosch maximum clique with base-26 node IDs |
| 24 | [`day24.jl`](./AdventOfCode2024/src/day24.jl), [`day24p2.jl`](./AdventOfCode2024/src/day24p2.jl) | memoized boolean-circuit evaluation (`evaluate`); part 2 propagates bit-level correctness |
| 25 | [`day25.jl`](./AdventOfCode2024/src/day25.jl) | lock/key fitting with boolean grids and `any(key .& lock)` |

## 2025

Solutions live at the repository root (no `src/`). `dayXY.jl` is a template and `update_benchmarks.jl` is the harness; neither is a solution.

| Day | Solutions | Techniques / notes |
|:---|:---|:---|
| 01 | [`day01.jl`](./AdventOfCode2025/day01.jl) | circular dial rotations; part 2 counts zero crossings in O(1) with `fldmod` (naive step-by-step version included) |
| 02 | [`day02.jl`](./AdventOfCode2025/day02.jl) | interval parsing; generate minimal/maximal repeated digit sequences (`min_seq_`/`max_seq_`) |
| 03 | [`day03.jl`](./AdventOfCode2025/day03.jl), [`day03 recursion.jl`](<./AdventOfCode2025/day03 recursion.jl>), [`day03 slow parsing.jl`](<./AdventOfCode2025/day03 slow parsing.jl>) | greedy monotonic-stack subsequence (`maximum_subnumber`) for maximum joltage |
| 04 | [`day04.jl`](./AdventOfCode2025/day04.jl), [`day04 dfs_slow.jl`](<./AdventOfCode2025/day04 dfs_slow.jl>), [`day04 first_valid.jl`](<./AdventOfCode2025/day04 first_valid.jl>) | iterative neighbor-count removal of forkliftable rolls on a grid; variants use DFS / first-valid scans |
| 05 | [`day05.jl`](./AdventOfCode2025/day05.jl) | interval parsing (byte-level fast parser) and ID counting with naive/log variants |
| 06 | [`day06.jl`](./AdventOfCode2025/day06.jl) | byte-level parsing with `codeunits`; split into `+`/`*` blocks and reduce each block |
| 07 | [`day07.jl`](./AdventOfCode2025/day07.jl) | beam propagation through splitters; part 2 tracks per-column path counts (`timelines`) |
| 08 | [`day08.jl`](./AdventOfCode2025/day08.jl) | Disjoint Set Union / union-find (`DSU_find`, `DSU_union_size`) for connected components |
| 09 | [`day09.jl`](./AdventOfCode2025/day09.jl) | computational geometry: polygon corners and curvature, rectangle-intersection checks, DFS/BFS interior fill |
| 10 | [`day10.jl`](./AdventOfCode2025/day10.jl) | integer Gaussian elimination over a button machine; enumerate free-variable assignments with `Composition` |
| 11 | [`day11.jl`](./AdventOfCode2025/day11.jl) | DAG path counting with memo cache keyed by (dac-seen, fft-seen, node) |
| 12 | [`day12.jl`](./AdventOfCode2025/day12.jl) | area-bound criteria for fitting shapes on a canvas; part 2 relies on `check_assumption` |
