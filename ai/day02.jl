using Test
using AlgoDAG

include("utils.jl")

const CYCLE = "roygbv"
const CYCLE2 = CYCLE * CYCLE
const COLOR_IDX = let t = fill(UInt8(0xff), 256)
    for (i, c) in enumerate(CYCLE)
        t[Int(UInt8(c)) + 1] = UInt8(i - 1)
    end
    t
end
const DIST = UInt8[mod(t - p - 1, 6) + 1 for p in 0:5, t in 0:5]

program(lines) = length(lines) == 1 ? lines[1] : join(lines)

# Three independent ways to turn the program into part 1 plus color counts.
function scan_modular(lines)
    pos = 0
    total = 0
    counts = zeros(Int, 6)
    for c in program(lines)
        t = findfirst(==(c), CYCLE) - 1
        total += mod(t - pos - 1, 6) + 1
        pos = t
        counts[t + 1] += 1
    end
    return (p1=total, counts=counts)
end

function scan_string_search(lines)
    pos = 0
    total = 0
    counts = zeros(Int, 6)
    for c in program(lines)
        k = findnext(==(c), CYCLE2, mod(pos, 6) + 2)
        d = k - (mod(pos, 6) + 1)
        total += d
        pos += d
        counts[mod(k - 1, 6) + 1] += 1
    end
    return (p1=total, counts=counts)
end

function scan_bytes(lines)
    pos = 0
    total = 0
    counts = zeros(Int, 6)
    for b in codeunits(program(lines))
        t = Int(COLOR_IDX[Int(b) + 1])
        total += Int(DIST[t*6 + pos + 1])
        pos = t
        counts[t + 1] += 1
    end
    return (p1=total, counts=counts)
end

# Two independent ways to do the rearrangement. Greedy dumps every instruction
# of the current color (distance 6), then moves to the farthest remaining color;
# the gaps telescope, so only the last color in preference order matters.
function p2_closed(x)
    last = 0
    for k in 0:5
        x.counts[mod(-k, 6) + 1] > 0 && (last = k)
    end
    return (x.p1, 6 * sum(x.counts) - last)
end

function p2_greedy(x)
    counts = copy(x.counts)
    pos = 0
    total = 0
    remaining = sum(counts)
    while remaining > 0
        best_t = 0
        best_d = -1
        for t in 0:5
            iszero(counts[t + 1]) && continue
            d = mod(t - pos - 1, 6) + 1
            if d > best_d
                best_d = d
                best_t = t
            end
        end
        total += best_d
        pos = best_t
        counts[best_t + 1] -= 1
        remaining -= 1
    end
    return (x.p1, total)
end

const DAG = let
    dag = ChoiceDAG(:lines)
    add_edge!(dag, :scan_modular, :lines, :counts, scan_modular)
    add_edge!(dag, :scan_string_search, :lines, :counts, scan_string_search)
    add_edge!(dag, :scan_bytes, :lines, :counts, scan_bytes)
    add_edge!(dag, :p2_closed, :counts, :answers, p2_closed)
    add_edge!(dag, :p2_greedy, :counts, :answers, p2_greedy)
    @assert is_acyclic(dag)
    dag
end

const REAL_LINES = readlines("data/day02.txt")

const PLAN = let
    # Tune once at load time, outside solve. The plan file lives outside the repo
    # and is only used to exercise load_plan's round trip.
    path = joinpath(homedir(), ".config", "opencode", "tmp", "day02_v1_plan.toml")
    res = AlgoDAG.tune!(
        DAG,
        :answers,
        REAL_LINES;
        test_input=["obbvb"],
        expected_test=(16, 25),
        seconds_per_edge=0.01,
        plan_path=path,
    )
    plan = compile_plan(DAG, best_plan(res))
    loaded = load_plan(DAG, path)
    rm(path; force=true)
    @assert loaded(["obbvb"]) == plan(["obbvb"])
    plan
end

function solve(lines; part1=false)
    p1, p2 = PLAN(lines)
    return part1 ? p1 : p2
end

@test solve(["obbvb"]; part1=true) == 16
@test solve(["obbvb"]) == 25
@test solve(["roygbv"]; part1=true) == 11
@test solve(["vbgyor"]; part1=true) == 30
@test solve(["vvvvvv"]; part1=true) == 35
@test solve(["rybryb"]) == 32
@test solve(["vrvbvg"]) == 33
@test solve(["groovyyoyo"]) == 55
@test solve(["roygbvroygbvroygbv"]) == 103

# data/day02_test.txt is absent in this checkout; cross-check it when it appears.
if isfile("data/day02_test.txt")
    test_lines = readlines("data/day02_test.txt")
    @test scan_modular(test_lines) == scan_string_search(test_lines)
    @test p2_closed(scan_modular(test_lines)) == p2_greedy(scan_modular(test_lines))
    @test solve(test_lines; part1=true) == scan_modular(test_lines).p1
    @test solve(test_lines) == p2_closed(scan_modular(test_lines))[2]
end

println(solve(REAL_LINES; part1=true))
println(solve(REAL_LINES))
