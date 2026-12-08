using Test
using AlgoDAG

include("utils.jl")

# Day 8: the extension rule appends, at step k, the k letters at positions
# k..2k-1 in reverse. Position p therefore belongs to the smallest k with
# L0 + k*(k+1)/2 >= p; its source is 2k-j where j = p - (L0 + k*(k-1)/2).
# Each hop maps p ~ k^2/2 to ~2k, so a character costs O(log log p) time and
# O(1) space; materialising the string would need ~10^14 bytes in part 2.

const SHIFT = 100_000_000_000_000

struct Params
    seed::Vector{UInt8}
    start::Int
    len::Int
    part1::Bool
end

# AlgoDAG verifies intermediate edges with value equality.
Base.:(==)(a::Params, b::Params) =
    a.seed == b.seed && a.start == b.start && a.len == b.len && a.part1 == b.part1

# Parse by scanning bytes; the letters in the seed line are its trailing bytes.
function parse_bytes(input)
    lines, part1 = input
    first = codeunits(lines[1])
    off = findfirst(==(UInt8(':')), first) + 1
    while first[off] == 0x20
        off += 1
    end
    seed = Vector{UInt8}(undef, length(first) - off + 1)
    @inbounds for i in eachindex(seed)
        seed[i] = first[off + i - 1]
    end
    start = 0
    for b in codeunits(lines[2])
        0x30 <= b <= 0x39 && (start = start * 10 + Int(b) - 0x30)
    end
    len = 0
    for b in codeunits(lines[3])
        0x30 <= b <= 0x39 && (len = len * 10 + Int(b) - 0x30)
    end
    return Params(seed, start, len, part1)
end

# Same fields via the ordinary string parser (kept as a real alternative).
function parse_split(input)
    lines, part1 = input
    field(line) = strip(split(line, ':'; limit=2)[2])
    seed = Vector{UInt8}(codeunits(field(lines[1])))
    return Params(seed, parse(Int, field(lines[2])), parse(Int, field(lines[3])), part1)
end

# Three genuinely different ways to find the appending step k.
function step_isqrt(m::Int)
    k = isqrt(2m)
    k * (k + 1) < 2m && (k += 1)
    return k
end

function step_float(m::Int)
    k = floor(Int, (sqrt(1 + 8.0m) - 1) / 2)
    while k * (k + 1) < 2m
        k += 1
    end
    while k > 1 && (k - 1) * k >= 2m
        k -= 1
    end
    return k
end

function step_bsearch(m::Int)
    hi = 1
    while hi * (hi + 1) < 2m
        hi *= 2
    end
    lo = hi ÷ 2
    while lo + 1 < hi
        mid = (lo + hi) ÷ 2
        mid * (mid + 1) < 2m ? (lo = mid) : (hi = mid)
    end
    return hi
end

function build_answer(p::Params, step_fn)
    seed = p.seed
    L0 = length(seed)
    pos0 = p.start + (p.part1 ? 0 : SHIFT)
    out = Vector{UInt8}(undef, p.len)
    @inbounds for i in eachindex(out)
        pos = pos0 + i - 1
        while pos > L0
            k = step_fn(pos - L0)
            j = pos - (L0 + (k * (k - 1)) ÷ 2)
            pos = 2k - j
        end
        out[i] = seed[pos]
    end
    return String(out)
end

answer_isqrt(p::Params) = build_answer(p, step_isqrt)
answer_float(p::Params) = build_answer(p, step_float)
answer_bsearch(p::Params) = build_answer(p, step_bsearch)

const DAG = let
    dag = ChoiceDAG(:input)
    add_edge!(dag, :parse_bytes, :input, :params, parse_bytes)
    add_edge!(dag, :parse_split, :input, :params, parse_split)
    add_edge!(dag, :char_isqrt, :params, :answer, answer_isqrt)
    add_edge!(dag, :char_float, :params, :answer, answer_float)
    add_edge!(dag, :char_bsearch, :params, :answer, answer_bsearch)
    @assert is_acyclic(dag)
    dag
end

const TEST_LINES = readlines(joinpath(@__DIR__, "..", "data", "day08_test.txt"))
const REAL_LINES = readlines(joinpath(@__DIR__, "..", "data", "day08.txt"))

# Tune each part separately so solve never computes the unasked-for part.
const P1_PLAN = let
    tuned = AlgoDAG.tune!(
        DAG, :answer, (REAL_LINES, true);
        test_input=(TEST_LINES, true), expected_test="dceacbed",
        seconds_per_edge=0.01,
    )
    compile_plan(DAG, best_plan(tuned))
end

const P2_PLAN = let
    tuned = AlgoDAG.tune!(
        DAG, :answer, (REAL_LINES, false);
        test_input=(TEST_LINES, false), expected_test="edebcaac",
        seconds_per_edge=0.01,
    )
    compile_plan(DAG, best_plan(tuned))
end

function solve(lines; part1=false)
    return (part1 ? P1_PLAN : P2_PLAN)((lines, part1))
end

@test solve(TEST_LINES; part1=true) == "dceacbed"
@test solve(TEST_LINES) == "edebcaac"

println(solve(REAL_LINES; part1=true))
println(solve(REAL_LINES))
