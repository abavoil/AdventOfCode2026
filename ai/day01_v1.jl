using Test
using AlgoDAG

include("utils.jl")

# Day 1: multiply the three most / least frequent container IDs.
# The two `*_freq` edges below are genuinely different implementations of the
# same transition (hash counting vs sorting + run-length scan); AlgoDAG tunes
# them against the real input and compiles the winning path into `PLAN`.

parse_ids(lines) = [parse(Int, line) for line in lines]

"Hash map ID -> count."
function hash_freq(ids::Vector{Int})
    counts = Dict{Int,Int}()
    @inbounds for id in ids
        counts[id] = get(counts, id, 0) + 1
    end
    return counts
end

"Sort the IDs, then collapse equal runs into a map ID -> count."
function sortscan_freq(ids::Vector{Int})
    ordered = sort(ids)
    counts = Dict{Int,Int}()
    i = firstindex(ordered)
    last = lastindex(ordered)
    @inbounds while i <= last
        value = ordered[i]
        j = i + 1
        while j <= last && ordered[j] == value
            j += 1
        end
        counts[value] = j - i
        i = j
    end
    return counts
end

"Represent a frequency map as (count, id) pairs ordered by count, then id."
function rank_pairs(freqs::Dict{Int,Int})
    pairs = Tuple{Int,Int}[]
    sizehint!(pairs, length(freqs))
    for (id, count) in freqs
        push!(pairs, (count, id))
    end
    sort!(pairs)
    return pairs
end

"Part 1 is the product of the top three IDs; part 2 of the bottom three."
function multiply_extremes(pairs::Vector{Tuple{Int,Int}})
    most = pairs[end][2] * pairs[end - 1][2] * pairs[end - 2][2]
    least = pairs[1][2] * pairs[2][2] * pairs[3][2]
    return most, least
end

const DAG = ChoiceDAG(:lines_text)
add_edge!(DAG, :parse_to_ids_vec, :lines_text, :ids_vec, parse_ids)
add_edge!(DAG, :freq_by_hash, :ids_vec, :freq_dict, hash_freq)
add_edge!(DAG, :freq_by_sort_scan, :ids_vec, :freq_dict, sortscan_freq)
add_edge!(DAG, :rank_to_pairs, :freq_dict, :ranked_pairs, rank_pairs)
add_edge!(DAG, :multiply_extremes, :ranked_pairs, :answer_tuple, multiply_extremes)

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
