using Test
using AlgoDAG

include("utils.jl")

# Day 4: a barcode's cost is the length of the shortest instruction string S
# such that S[i % L] matches every legible color at position i. L is valid iff
# no two legible positions with the same residue mod L have different colors.
#
# Brute-force baseline: for each L, walk every residue class (residue table,
# O(n^2) per barcode). Efficient approach: a period divides the distance between
# two known positions of different colors, so collect those distances (O(K^2)
# for K legible positions) and test divisors; p = L always works.
#
# Part 1 and part 2 are separate DAG targets with their own verified plans:
#   part 1: residue table, color masks, conflict difference
#   part 2: residue table, color masks (on the newline-joined barcode)
# AlgoDAG verifies all alternatives on the test input and compiles the winner.

const QMARK = codeunits("?")[1]
const COLORS = Tuple(codeunits("roygbv"))
const COLOR_ID = Dict{UInt8,Int}(c => i for (i, c) in enumerate(COLORS))
# Byte -> single-bit color tag; `?` maps to 0 so it is skipped with one test.
const COLOR_BIT = let t = zeros(UInt8, 256)
    for (i, byte) in enumerate(codeunits("roygbv"))
        t[Int(byte) + 1] = UInt8(1) << (i - 1)
    end
    t
end

const CodeUnitsVec = Base.CodeUnits{UInt8,String}
const PerLineCodeUnits = Vector{CodeUnitsVec}

function lines_to_perline(lines::Vector{String})
    return codeunits.(lines)
end

function lines_to_joined(lines::Vector{String})
    return codeunits(join(lines))
end

function period_by_residue_table(s::AbstractVector{UInt8})
    n = length(s)
    for L in 1:n
        ok = true
        # Walk each residue class by stride: no modulus, no scratch array.
        @inbounds for r in 0:(L - 1)
            first_color = 0x00
            i = r + 1
            while i <= n
                c = s[i]
                if c != QMARK
                    if first_color == 0x00
                        first_color = c
                    elseif first_color != c
                        ok = false
                        break
                    end
                end
                i += L
            end
            ok || break
        end
        ok && return L
    end
    return n
end

function period_by_color_masks(s::AbstractVector{UInt8})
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

part1_by_residue_table(per_line::PerLineCodeUnits) = sum(period_by_residue_table, per_line)
part1_by_color_masks(per_line::PerLineCodeUnits) = sum(period_by_color_masks, per_line)

# Reused scratch: known positions, their color tags, conflicting distances.
function part1_by_conflict_diff(lines::Vector{String})
    maxlen = 0
    for line in lines
        n = ncodeunits(line)
        n > maxlen && (maxlen = n)
    end
    pos = Vector{Int}(undef, maxlen)
    cols = Vector{UInt8}(undef, maxlen)
    diffs = Vector{Int}(undef, maxlen * maxlen)
    total = 0
    @inbounds for line in lines
        L = ncodeunits(line)
        K = 0
        first = 0x00
        mixed = false
        for i in 1:L
            bit = COLOR_BIT[Int(codeunit(line, i)) + 1]
            if bit != 0
                K += 1
                pos[K] = i
                cols[K] = bit
                if first == 0x00
                    first = bit
                elseif bit != first
                    mixed = true
                end
            end
        end
        # One known color (or none) always fits a one-instruction period.
        if !mixed
            total += 1
            continue
        end
        # A period p fails exactly when it divides the distance between two
        # known positions carrying different colors.
        nd = 0
        for a in 1:K-1
            pa = pos[a]
            ca = cols[a]
            for b in a+1:K
                if cols[b] != ca
                    nd += 1
                    diffs[nd] = pos[b] - pa
                end
            end
        end
        # p = 1 is impossible once two colors differ.
        for p in 2:L
            ok = true
            for k in 1:nd
                if diffs[k] % p == 0
                    ok = false
                    break
                end
            end
            if ok
                total += p
                break
            end
        end
    end
    return total
end

part2_by_residue_table(joined::CodeUnitsVec) = period_by_residue_table(joined)
part2_by_color_masks(joined::CodeUnitsVec) = period_by_color_masks(joined)

const DAG = ChoiceDAG(:lines_text)
add_edge!(DAG, :lines_to_perline, :lines_text, :per_line_codeunits, lines_to_perline)
add_edge!(DAG, :lines_to_joined, :lines_text, :joined_codeunits, lines_to_joined)
add_edge!(DAG, :part1_residue_table, :per_line_codeunits, :part1_answer, part1_by_residue_table)
add_edge!(DAG, :part1_color_masks, :per_line_codeunits, :part1_answer, part1_by_color_masks)
add_edge!(DAG, :part1_conflict_diff, :lines_text, :part1_answer, part1_by_conflict_diff)
add_edge!(DAG, :part2_residue_table, :joined_codeunits, :part2_answer, part2_by_residue_table)
add_edge!(DAG, :part2_color_masks, :joined_codeunits, :part2_answer, part2_by_color_masks)
@assert is_acyclic(DAG)

# Tune each target once at load time, in memory; no plan files are written.
const TRAIN_LINES = readlines(joinpath(@__DIR__, "..", "data", "day04.txt"))
const TEST_LINES = readlines(joinpath(@__DIR__, "..", "data", "day04_test.txt"))
const TUNED_PART1 = AlgoDAG.tune!(
    DAG,
    :part1_answer,
    TRAIN_LINES;
    test_input = TEST_LINES,
    expected_test = 16,
    seconds_per_edge = 0.01,
)
const TUNED_PART2 = AlgoDAG.tune!(
    DAG,
    :part2_answer,
    TRAIN_LINES;
    test_input = TEST_LINES,
    expected_test = 29,
    seconds_per_edge = 0.01,
)
const PLAN_PART1 = compile_plan(DAG, best_plan(TUNED_PART1))
const PLAN_PART2 = compile_plan(DAG, best_plan(TUNED_PART2))

function solve(lines; part1 = false)
    return part1 ? PLAN_PART1(lines) : PLAN_PART2(lines)
end

@test solve(TEST_LINES; part1 = true) == 16
@test solve(TEST_LINES) == 29

println(solve(TRAIN_LINES; part1 = true))
println(solve(TRAIN_LINES))
