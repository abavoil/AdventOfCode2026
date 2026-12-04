using Test
using AlgoDAG

include("utils.jl")

# Day 1: multiply the three most / least frequent container IDs.
# The two `*_freq` edges below are genuinely different implementations of the
# same transition (direct bucket increments vs sorting + run-length scan);
# AlgoDAG times them on the real input and compiles the winner into `PLAN`.

"Parse the unsigned decimal IDs into a vector."
function parse_ids(lines)
    ids = Vector{Int}(undef, length(lines))
    @inbounds for (i, line) in enumerate(lines)
        n = 0
        for byte in codeunits(line)
            n = n * 10 + Int(byte) - 0x30
        end
        ids[i] = n
    end
    return ids
end

"Count IDs into buckets indexed by ID + 1."
function bump_freq(ids::Vector{Int})
    counts = zeros(Int, maximum(ids) + 1)
    @inbounds for id in ids
        counts[id + 1] += 1
    end
    return counts
end

"Sort the IDs, then collapse equal runs into the same buckets."
function sortscan_freq(ids::Vector{Int})
    ordered = sort(ids)
    counts = zeros(Int, maximum(ordered) + 1)
    i = firstindex(ordered)
    last = lastindex(ordered)
    @inbounds while i <= last
        value = ordered[i]
        j = i + 1
        while j <= last && ordered[j] == value
            j += 1
        end
        counts[value + 1] = j - i
        i = j
    end
    return counts
end

"Multiply the three largest and three smallest counts; ties break by ID."
function multiply_extremes(counts::Vector{Int})
    top = fill((typemin(Int), typemin(Int)), 3)
    bottom = fill((typemax(Int), typemax(Int)), 3)
    @inbounds for index in eachindex(counts)
        count = counts[index]
        count == 0 && continue
        pair = (count, index - 1)
        if pair > top[1]
            top[1] = pair
            sort!(top)
        end
        if pair < bottom[3]
            bottom[3] = pair
            sort!(bottom)
        end
    end
    return top[3][2] * top[2][2] * top[1][2], bottom[1][2] * bottom[2][2] * bottom[3][2]
end

const DAG = ChoiceDAG(:lines_text)
add_edge!(DAG, :parse_to_ids_vec, :lines_text, :ids_vec, parse_ids)
add_edge!(DAG, :freq_by_bump, :ids_vec, :counts_vec, bump_freq)
add_edge!(DAG, :freq_by_sort_scan, :ids_vec, :counts_vec, sortscan_freq)
add_edge!(DAG, :multiply_extremes, :counts_vec, :answer_tuple, multiply_extremes)

# Tune once at load time; never write plan files into the repo.
const TRAIN_LINES = readlines(joinpath(@__DIR__, "..", "data", "day01.txt"))
const TEST_LINES = readlines(joinpath(@__DIR__, "..", "data", "day01_test.txt"))
const TUNED = AlgoDAG.tune!(
    DAG,
    :answer_tuple,
    TRAIN_LINES;
    test_input = TEST_LINES,
    expected_test = (186276, 193050),
    seconds_per_edge = 0.01,
)
const PLAN = compile_plan(DAG, best_plan(TUNED))

function solve(lines; part1 = false)
    most, least = PLAN(lines)
    return part1 ? most : least
end

@test solve(TEST_LINES; part1 = true) == 186276
@test solve(TEST_LINES) == 193050

println(solve(TRAIN_LINES; part1 = true))
println(solve(TRAIN_LINES))
