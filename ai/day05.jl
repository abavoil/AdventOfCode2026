using Test
using AlgoDAG

include("utils.jl")

# Day 5: buttons transform a displayed integer; part 1 enumerates all values
# reachable in at most three presses, part 2 all values reachable at all with a
# four-digit screen (a button whose result would overflow is a no-op).
#
# Brute-force baseline: BFS over a Set with string-based button application,
# O(B^4) for part 1 (B buttons, depth three) and O(10000*B) for part 2.
# Efficient approach: parse buttons once into a tagged struct, then BFS over a
# dense Bool visited array with O(1) arithmetic transitions; same asymptotics
# but no string or hashing per edge. AlgoDAG verifies and picks the fastest
# parsing and traversal alternatives on the test input.

struct Button
    tag::Int8 # 0 append, 1 multiply, 2 divide, 3 replace digits, 4 oct, 5 bksp
    a::Int
    b::Int
end

@inline function button_from_token(s::AbstractString)
    s == "oct" && return Button(4, 0, 0)
    s == "bksp" && return Button(5, 0, 0)
    c = first(s)
    c == '*' && return Button(1, parse(Int, s[2:end]), 0)
    c == '/' && return Button(2, parse(Int, s[2:end]), 0)
    if occursin("->", s)
        k = findfirst("->", s)
        return Button(3, parse(Int, s[1:k.start-1]), parse(Int, s[k.stop+1:end]))
    end
    return Button(0, parse(Int, s), 0)
end

function parse_buttons_split(lines::Vector{String})
    return Button[button_from_token(t[2:end-1]) for t in split(lines[1])]
end

function parse_buttons_scan(lines::Vector{String})
    s = lines[1]
    bs = Button[]
    i = firstindex(s)
    n = lastindex(s)
    while i <= n
        if s[i] == '['
            j = i + 1
            while s[j] != ']'
                j += 1
            end
            push!(bs, button_from_token(SubString(s, i + 1, j - 1)))
            i = j + 1
        else
            i += 1
        end
    end
    return bs
end

# Octal digits are 0-7, so the decimal number spelled by them is just the
# base-8 digits written into decimal places.
@inline function oct_value(v::Int)
    v == 0 && return 0
    r = 0
    p = 1
    while v > 0
        r += (v % 8) * p
        p *= 10
        v ÷= 8
    end
    return r
end

@inline function replace_digits(v::Int, a::Int, b::Int)
    v == 0 && return a == 0 ? b : 0
    r = 0
    p = 1
    while v > 0
        d = v % 10
        r += (d == a ? b : d) * p
        p *= 10
        v ÷= 10
    end
    return r
end

@inline function apply_button(v::Int, btn::Button, cap::Bool)::Int
    t = btn.tag
    r::Int = if t == 0
        iszero(v) ? btn.a : v * 10 + btn.a
    elseif t == 1
        v * btn.a
    elseif t == 2
        v ÷ btn.a
    elseif t == 3
        replace_digits(v, btn.a, btn.b)
    elseif t == 4
        oct_value(v)
    else
        v ÷ 10
    end
    return cap && r > 9999 ? v : r
end

function part1_dense(buttons::Vector{Button})
    seen = zeros(Bool, 10000)
    seen[1] = true
    frontier = [0]
    nxt = Int[]
    for _ in 1:3
        empty!(nxt)
        for v in frontier, b in buttons
            r = apply_button(v, b, false)
            r >= length(seen) && resize!(seen, r + 1)
            if !seen[r+1]
                seen[r+1] = true
                push!(nxt, r)
            end
        end
        frontier, nxt = nxt, frontier
    end
    total = 0
    @inbounds for i in eachindex(seen)
        seen[i] && (total += i - 1)
    end
    return total
end

function part1_set(buttons::Vector{Button})
    seen = Set([0])
    for _ in 1:3
        new = Set{Int}()
        for v in seen, b in buttons
            push!(new, apply_button(v, b, false))
        end
        union!(seen, new)
    end
    return sum(seen)
end

function part2_dense(buttons::Vector{Button})
    seen = zeros(Bool, 10000)
    seen[1] = true
    stack = [0]
    total = 0
    while !isempty(stack)
        v = pop!(stack)
        total += v
        for b in buttons
            r = apply_button(v, b, true)
            if !seen[r+1]
                seen[r+1] = true
                push!(stack, r)
            end
        end
    end
    return total
end

function build_table(b::Button)
    t = Vector{Int}(undef, 10000)
    @inbounds for v in 0:9999
        t[v+1] = apply_button(v, b, true)
    end
    return t
end

function part2_tables(buttons::Vector{Button})
    tables = [build_table(b) for b in buttons]
    seen = zeros(Bool, 10000)
    seen[1] = true
    stack = [0]
    total = 0
    while !isempty(stack)
        v = pop!(stack)
        total += v
        for t in tables
            r = @inbounds t[v+1]
            if !seen[r+1]
                seen[r+1] = true
                push!(stack, r)
            end
        end
    end
    return total
end

function part2_set(buttons::Vector{Button})
    seen = Set([0])
    stack = [0]
    while !isempty(stack)
        v = pop!(stack)
        for b in buttons
            r = apply_button(v, b, true)
            if !(r in seen)
                push!(seen, r)
                push!(stack, r)
            end
        end
    end
    return sum(seen)
end

const DAG = ChoiceDAG(:lines_text)
add_edge!(DAG, :parse_split, :lines_text, :buttons, parse_buttons_split)
add_edge!(DAG, :parse_scan, :lines_text, :buttons, parse_buttons_scan)
add_edge!(DAG, :part1_dense, :buttons, :part1_answer, part1_dense)
add_edge!(DAG, :part1_set, :buttons, :part1_answer, part1_set)
add_edge!(DAG, :part2_dense, :buttons, :part2_answer, part2_dense)
add_edge!(DAG, :part2_tables, :buttons, :part2_answer, part2_tables)
add_edge!(DAG, :part2_set, :buttons, :part2_answer, part2_set)
@assert is_acyclic(DAG)

const TEST_LINES = readlines(joinpath(@__DIR__, "..", "data", "day05_test.txt"))
const TRAIN_LINES = readlines(joinpath(@__DIR__, "..", "data", "day05.txt"))
const TUNED_PART1 = AlgoDAG.tune!(
    DAG,
    :part1_answer,
    TRAIN_LINES;
    test_input = TEST_LINES,
    expected_test = 4268,
    seconds_per_edge = 0.01,
)
const TUNED_PART2 = AlgoDAG.tune!(
    DAG,
    :part2_answer,
    TRAIN_LINES;
    test_input = TEST_LINES,
    expected_test = 35332647,
    seconds_per_edge = 0.01,
)
const PLAN_PART1 = compile_plan(DAG, best_plan(TUNED_PART1))
const PLAN_PART2 = compile_plan(DAG, best_plan(TUNED_PART2))

function solve(lines; part1 = false)
    return part1 ? PLAN_PART1(lines) : PLAN_PART2(lines)
end

@test solve(TEST_LINES; part1 = true) == 4268
@test solve(TEST_LINES) == 35332647

println(solve(TRAIN_LINES; part1 = true))
println(solve(TRAIN_LINES))
