using Test
using AlgoDAG

include("utils.jl")

# Grid in two representations: per-row tree bitsets and a list of tree coordinates.
struct TreeGrid
    nrows::Int
    ncols::Int
    rows::Vector{BitVector}
    trees::Vector{Tuple{Int,Int}}
    rowcols::Vector{Vector{Int}}
    groups::NTuple{2,Vector{Tuple{Int,Int}}}  # trees split by (r+c) parity
end

function parse_grid(lines)
    h = length(lines)
    w = h == 0 ? 0 : length(lines[1])
    rows = Vector{BitVector}(undef, h)
    ntrees = h == 0 ? 0 : h * count('#', lines[1])
    trees = Tuple{Int,Int}[]
    sizehint!(trees, ntrees)
    rowcols = [Int[] for _ in 1:h]
    even = Tuple{Int,Int}[]
    odd = Tuple{Int,Int}[]
    sizehint!(even, ntrees)
    sizehint!(odd, ntrees)
    @inbounds for (r, line) in enumerate(lines)
        sizehint!(rowcols[r], ntrees ÷ h)
        bits = falses(w)
        for (c, byte) in enumerate(codeunits(line))
            if byte == UInt8('#')
                bits[c] = true
                push!(trees, (r, c))
                push!(rowcols[r], c)
                push!(iszero((r + c) & 1) ? even : odd, (r, c))
            end
        end
        rows[r] = bits
    end
    return TreeGrid(h, w, rows, trees, rowcols, (even, odd))
end

@inline function istree(g::TreeGrid, r::Integer, c::Integer)
    (1 <= r <= g.nrows) & (1 <= c <= g.ncols) || return false
    @inbounds return g.rows[r][c]
end

# Part 1 alternatives: row-pair bitset intersection vs. axis-aligned diagonal pairs.
function count_axis_rows(g::TreeGrid)
    rowcols = g.rowcols
    h = g.nrows
    total = 0
    @inbounds for i in 1:h
        cols = rowcols[i]
        nc = length(cols)
        for a in 1:nc
            c1 = cols[a]
            for b in a+1:nc
                c2 = cols[b]
                j = i + c2 - c1
                j <= h || continue
                if g.rows[j][c1] && g.rows[j][c2]
                    total += 1
                end
            end
        end
    end
    return total
end

function count_axis_diagonal(g::TreeGrid)
    trees = g.trees
    rows = g.rows
    n = length(trees)
    total = 0
    @inbounds for a in 1:n
        r1, c1 = trees[a]
        for b in a+1:n
            r2, c2 = trees[b]
            dr = r2 - r1
            dc = c2 - c1
            abs(dr) == abs(dc) || continue
            if rows[r1][c2] && rows[r2][c1]
                total += 1
            end
        end
    end
    return total ÷ 2  # each square has two diagonals
end

# Part 2 alternatives: opposite-corner (diagonal) pairs vs. side + perpendicular pairs.
function count_rotated_diagonal(g::TreeGrid)
    total = 0
    @inbounds for trees in g.groups
        n = length(trees)
        for a in 1:n
            r1, c1 = trees[a]
            for b in a+1:n  # same parity guarantees integral opposite corners
                r2, c2 = trees[b]
                dr = r2 - r1
                dc = c2 - c1
                r3 = (r1 + r2 - dc) ÷ 2
                c3 = (c1 + c2 + dr) ÷ 2
                r4 = (r1 + r2 + dc) ÷ 2
                c4 = (c1 + c2 - dr) ÷ 2
                if istree(g, r3, c3) && istree(g, r4, c4)
                    total += 1
                end
            end
        end
    end
    return total ÷ 2  # each square has two diagonals
end

function count_rotated_side(g::TreeGrid)
    trees = g.trees
    n = length(trees)
    total = 0
    @inbounds for a in 1:n
        r1, c1 = trees[a]
        for b in a+1:n
            r2, c2 = trees[b]
            dr = r2 - r1
            dc = c2 - c1
            for s in (1, -1)
                pr = -s * dc
                pc = s * dr
                if istree(g, r2 + pr, c2 + pc) && istree(g, r1 + pr, c1 + pc)
                    total += 1
                end
            end
        end
    end
    return total ÷ 4  # each square has four sides
end

# Two genuine algorithm choices over the same parsed representation.
const DAG = ChoiceDAG(:bitrows_and_treelist)
add_edge!(DAG, :p1_colpair_rowcols, :bitrows_and_treelist, :axis_count, count_axis_rows)
add_edge!(DAG, :p1_diagonal_treelist, :bitrows_and_treelist, :axis_count, count_axis_diagonal)
add_edge!(DAG, :p2_diagonal_treelist, :bitrows_and_treelist, :rotated_count, count_rotated_diagonal)
add_edge!(DAG, :p2_side_treelist, :bitrows_and_treelist, :rotated_count, count_rotated_side)
@assert is_acyclic(DAG)

# Tune once at load time, never inside solve. The 7x7 solid grid is the statement's
# own worked example: 91 axis-aligned squares and 196 squares at any rotation.
const REAL_GRID = parse_grid(readlines("data/day03.txt"))
const TEST_GRID = parse_grid(fill("#######", 7))
const P1_TUNE = AlgoDAG.tune!(
    DAG, :axis_count, REAL_GRID;
    test_input = TEST_GRID, expected_test = 91, seconds_per_edge = 0.01,
)
const P2_TUNE = AlgoDAG.tune!(
    DAG, :rotated_count, REAL_GRID;
    test_input = TEST_GRID, expected_test = 196, seconds_per_edge = 0.01,
)
const P1_PLAN = compile_plan(DAG, best_plan(P1_TUNE))
const P2_PLAN = compile_plan(DAG, best_plan(P2_TUNE))

function solve(lines; part1=false)
    g = parse_grid(lines)
    return part1 ? P1_PLAN(g) : P2_PLAN(g)
end

# Worked examples from the statement, asserted against the compiled plans.
const P1_EXAMPLES = [
    (["#...#", ".....", ".....", ".....", "#...#"], 1),
    ([".#..#", ".....", ".....", ".#..#", "....."], 1),
    ([".....", ".....", ".##..", ".##..", "....."], 1),
    (["#.###", ".##.#", "##.##", ".#.#.", ".##.#"], 1),
    (["#..#", ".##.", ".##.", "#..#"], 2),
    (["#...#", ".....", "..#.#", ".....", "#.#.#"], 2),
    (["#...#..", ".......", "..#...#", ".......", "#...#..", ".......", "..#...#"], 2),
    ([".##..", ".##.#", ".....", "#.##.", "..##."], 2),
    (["#.#.#", ".....", "#.#.#", ".....", "#.#.#"], 5),
    (fill("#####", 5), 30),
]

const P2_EXAMPLES = [
    (["#...#", ".....", ".....", ".....", "#...#"], 1),
    ([".#...", "....#", ".....", "#....", "...#."], 1),
    (["..#..", ".....", "#...#", ".....", "..#.."], 1),
    (["....#..", ".......", "#......", ".......", "......#", ".......", "..#...."], 1),
    (["#..#..#", ".......", ".......", "#..#..#", ".......", ".......", "#..#..#"], 6),
    (["..#....", "....#..", ".#....#", "...#...", "#....#.", "..#....", "....#.."], 6),
    (["#.###", ".##.#", "##.##", ".#.#.", ".##.#"], 5),
    (fill("#######", 7), 196),
]

for (lines, want) in P1_EXAMPLES
    @test solve(lines; part1=true) == want
end
for (lines, want) in P2_EXAMPLES
    @test solve(lines) == want
end

# data/day03_test.txt is absent in this checkout; keep the file loadable and benchmarkable.
if isfile("data/day03_test.txt")
    testlines = readlines("data/day03_test.txt")
    a = solve(testlines; part1=true)
    b = solve(testlines)
    @test a isa Int
    @test b isa Int && b >= a  # rotated squares include axis-aligned ones
end

lines = readlines("data/day03.txt")
println(solve(lines; part1=true))
println(solve(lines))
