using Test
using AlgoDAG

include("utils.jl")

# Day 4: a barcode's cost is the length of the shortest instruction string S
# such that S[i % L] matches every legible color at position i. L is valid iff
# no two legible positions with the same residue mod L have different colors.
#
# Two genuine implementations of that period search compete below:
#   * residue table: one byte per residue, scan positions left to right, early exit
#   * color masks: six BitVectors, test cross-color pairs at every multiple of L
# AlgoDAG verifies both on the test input, then compiles the faster path into PLAN.

const QMARK = codeunits("?")[1]
const COLORS = Tuple(codeunits("roygbv"))
const COLOR_ID = Dict{UInt8,Int}(c => i for (i, c) in enumerate(COLORS))

function text_to_codeunits(lines::Vector{String})
    per_line = [collect(codeunits(line)) for line in lines]
    joined = collect(codeunits(join(lines)))
    return (per_line, joined)
end

function period_by_residue_table(s::Vector{UInt8})
    n = length(s)
    seen = zeros(UInt8, n)
    for L in 1:n
        fill!(view(seen, 1:L), 0x00)
        ok = true
        @inbounds for i in 1:n
            c = s[i]
            c == QMARK && continue
            r = (i - 1) % L
            v = seen[r + 1]
            if v == 0x00
                seen[r + 1] = c
            elseif v != c
                ok = false
                break
            end
        end
        ok && return L
    end
    return n
end

function period_by_color_masks(s::Vector{UInt8})
    n = length(s)
    masks = [falses(n) for _ in 1:6]
    known = falses(n)
    @inbounds for i in 1:n
        c = s[i]
        if c != QMARK
            k = COLOR_ID[c]
            masks[k][i] = true
            known[i] = true
        end
    end
    others = [known .& .~masks[k] for k in 1:6]
    for L in 1:n
        bad = false
        d = L
        while d < n
            for k in 1:6
                if any(masks[k] .& (others[k] >> d))
                    bad = true
                    break
                end
            end
            bad && break
            d += L
        end
        bad || return L
    end
    return n
end

function answers_by_residue_table(data::Tuple{Vector{Vector{UInt8}},Vector{UInt8}})
    per_line, joined = data
    return sum(period_by_residue_table, per_line), period_by_residue_table(joined)
end

function answers_by_color_masks(data::Tuple{Vector{Vector{UInt8}},Vector{UInt8}})
    per_line, joined = data
    return sum(period_by_color_masks, per_line), period_by_color_masks(joined)
end

const DAG = ChoiceDAG(:lines_text)
add_edge!(DAG, :text_to_codeunits, :lines_text, :codeunits_pair, text_to_codeunits)
add_edge!(DAG, :answers_by_residue_table, :codeunits_pair, :answers_tuple, answers_by_residue_table)
add_edge!(DAG, :answers_by_color_masks, :codeunits_pair, :answers_tuple, answers_by_color_masks)
@assert is_acyclic(DAG)

# Tune once at load time, in memory; no plan files are written to the repo.
const TRAIN_LINES = readlines(joinpath(@__DIR__, "..", "data", "day04.txt"))
const TEST_LINES = readlines(joinpath(@__DIR__, "..", "data", "day04_test.txt"))
const TUNED = AlgoDAG.tune!(
    DAG,
    :answers_tuple,
    TRAIN_LINES;
    test_input = TEST_LINES,
    expected_test = (16, 29),
    seconds_per_edge = 0.01,
)
const PLAN = compile_plan(DAG, best_plan(TUNED))

function solve(lines; part1 = false)
    p1, p2 = PLAN(lines)
    return part1 ? p1 : p2
end

@test solve(TEST_LINES; part1 = true) == 16
@test solve(TEST_LINES) == 29

println(solve(TRAIN_LINES; part1 = true))
println(solve(TRAIN_LINES))
