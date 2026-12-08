using Test
using AlgoDAG

include("utils.jl")

# Day 7: each instruction is a linear equation in doubled coordinates: `at`
# fixes a variable, `N is +dx,+dy from M` is N-M=d, `N is between A and B` is
# 2N-A-B=0. SHOVEL is reachable by propagating known values; X is not, so part
# 2 solves the linear system modulo a large prime.
#
# Brute force: repeated full sweeps, O(P*N) for P sweeps over N instructions.
# Efficient part 1: a worklist with per-equation unknown counts and a reverse
# index, O(N + total degree of solved variables). Part 2: sparse Gaussian
# elimination with a reverse index, O(nnz * fill-in). AlgoDAG verifies and
# times two parsers, two propagations and two linear solvers.

struct Rule
    tag::Int8  # 0 at, 1 from, 2 between
    a::Int32
    b::Int32
    c::Int32
    dx::Int32
    dy::Int32
end

struct Problem
    rules::Vector{Rule}
    ids::Dict{UInt64,Int}
end

Base.:(==)(a::Problem, b::Problem) = a.rules == b.rules && a.ids == b.ids

@inline function namehash(b::AbstractVector{UInt8}, lo::Int, hi::Int)
    h = UInt64(1469598103934665603)
    @inbounds for i in lo:hi
        h = (h ⊻ UInt64(b[i])) * UInt64(1099511628211)
    end
    h
end

@inline function namehash(s::AbstractString)
    b = codeunits(s)
    namehash(b, firstindex(b), lastindex(b))
end

@inline function readint(b::AbstractVector{UInt8}, i::Int, stop::UInt8)
    s = 1
    @inbounds if b[i] == UInt8('-')
        s = -1
        i += 1
    elseif b[i] == UInt8('+')
        i += 1
    end
    v = 0
    @inbounds while i <= length(b) && b[i] != stop
        v = v * 10 + Int(b[i] - UInt8('0'))
        i += 1
    end
    s * v, i
end

function parse_byte(lines::Vector{String})
    ids = Dict{UInt64,Int}()
    sizehint!(ids, 2length(lines))
    rules = Rule[]
    sizehint!(rules, length(lines))
    for line in lines
        b = codeunits(line)
        n = length(b)
        i = 1
        while b[i] != 0x20; i += 1; end
        h = namehash(b, 1, i-1)
        i += 4  # " is "
        if b[i] == UInt8('a')  # "at "
            i += 3
            x, i = readint(b, i, UInt8(','))
            y, _ = readint(b, i+1, UInt8(0))
            t = get!(ids, h, length(ids)+1)
            push!(rules, Rule(0, t, 0, 0, 2x, 2y))
        elseif b[i] == UInt8('b')  # "between "
            i += 8
            j = i
            while b[j] != 0x20; j += 1; end
            ha = namehash(b, i, j-1)
            i = j + 5  # " and "
            j = i
            while j <= n; j += 1; end
            hb = namehash(b, i, j-1)
            t = get!(ids, h, length(ids)+1)
            a = get!(ids, ha, length(ids)+1)
            c = get!(ids, hb, length(ids)+1)
            push!(rules, Rule(2, t, a, c, 0, 0))
        else  # "+dx,+dy from "
            dx, i = readint(b, i, UInt8(','))
            dy, i = readint(b, i+1, UInt8(0x20))
            i += 6  # " from "
            j = i
            while j <= n; j += 1; end
            hs = namehash(b, i, j-1)
            t = get!(ids, h, length(ids)+1)
            a = get!(ids, hs, length(ids)+1)
            push!(rules, Rule(1, t, a, 0, 2dx, 2dy))
        end
    end
    return Problem(rules, ids)
end

function parse_split(lines::Vector{String})
    ids = Dict{UInt64,Int}()
    sizehint!(ids, 2length(lines))
    rules = Rule[]
    sizehint!(rules, length(lines))
    for line in lines
        w = split(line)
        h = namehash(w[1])
        if w[3] == "at"
            xy = split(w[4], ",")
            x = parse(Int, xy[1]); y = parse(Int, xy[2])
            t = get!(ids, h, length(ids)+1)
            push!(rules, Rule(0, t, 0, 0, 2x, 2y))
        elseif w[3] == "between"
            t = get!(ids, h, length(ids)+1)
            a = get!(ids, namehash(w[4]), length(ids)+1)
            c = get!(ids, namehash(w[6]), length(ids)+1)
            push!(rules, Rule(2, t, a, c, 0, 0))
        else
            xy = split(w[3], ",")
            dx = parse(Int, xy[1]); dy = parse(Int, xy[2])
            t = get!(ids, h, length(ids)+1)
            a = get!(ids, namehash(w[5]), length(ids)+1)
            push!(rules, Rule(1, t, a, 0, 2dx, 2dy))
        end
    end
    return Problem(rules, ids)
end

# Brute force: rescan every equation until no new value can be derived.
function p1_sweep(p::Problem)
    target = get(p.ids, namehash("SHOVEL"), 0)
    target == 0 && return nothing
    vx = zeros(Int, length(p.ids))
    vy = zeros(Int, length(p.ids))
    known = falses(length(p.ids))
    for _ in 1:1000
        changed = false
        for r in p.rules
            if r.tag == 0
                if !known[r.a]
                    vx[r.a] = r.dx; vy[r.a] = r.dy; known[r.a] = true; changed = true
                end
            elseif r.tag == 1
                if known[r.b] && !known[r.a]
                    vx[r.a] = vx[r.b] + r.dx; vy[r.a] = vy[r.b] + r.dy; known[r.a] = true; changed = true
                end
                if known[r.a] && !known[r.b]
                    vx[r.b] = vx[r.a] - r.dx; vy[r.b] = vy[r.a] - r.dy; known[r.b] = true; changed = true
                end
            else
                if known[r.b] && known[r.c] && !known[r.a]
                    vx[r.a] = (vx[r.b] + vx[r.c]) ÷ 2; vy[r.a] = (vy[r.b] + vy[r.c]) ÷ 2
                    known[r.a] = true; changed = true
                elseif known[r.a] && known[r.c] && !known[r.b]
                    vx[r.b] = 2vx[r.a] - vx[r.c]; vy[r.b] = 2vy[r.a] - vy[r.c]
                    known[r.b] = true; changed = true
                elseif known[r.a] && known[r.b] && !known[r.c]
                    vx[r.c] = 2vx[r.a] - vx[r.b]; vy[r.c] = 2vy[r.a] - vy[r.b]
                    known[r.c] = true; changed = true
                end
            end
        end
        known[target] && return (vx[target] ÷ 2, vy[target] ÷ 2)
        changed || break
    end
    return nothing
end

# Efficient part 1: only revisit equations that mention a newly solved name.
function p1_worklist(p::Problem)
    target = get(p.ids, namehash("SHOVEL"), 0)
    target == 0 && return nothing
    nr = length(p.rules)
    unknown = Vector{Int8}(undef, nr)
    occ = [Int[] for _ in 1:length(p.ids)]
    for (i, r) in enumerate(p.rules)
        if r.tag == 0
            unknown[i] = 1
            push!(occ[r.a], i)
        elseif r.tag == 1
            unknown[i] = 2
            push!(occ[r.a], i); push!(occ[r.b], i)
        else
            unknown[i] = 3
            push!(occ[r.a], i); push!(occ[r.b], i); push!(occ[r.c], i)
        end
    end
    vx = zeros(Int, length(p.ids))
    vy = zeros(Int, length(p.ids))
    known = falses(length(p.ids))
    queue = Int[]
    sizehint!(queue, nr)
    for i in 1:nr
        p.rules[i].tag == 0 && push!(queue, i)
    end
    head = 1
    while head <= length(queue)
        i = queue[head]; head += 1
        r = p.rules[i]
        if r.tag == 0
            v = r.a; x = r.dx; y = r.dy
            if known[v]; continue; end
        elseif r.tag == 1
            if !known[r.a] && known[r.b]
                v = r.a; x = vx[r.b] + r.dx; y = vy[r.b] + r.dy
            elseif known[r.a] && !known[r.b]
                v = r.b; x = vx[r.a] - r.dx; y = vy[r.a] - r.dy
            else
                continue
            end
        else
            if !known[r.a] && known[r.b] && known[r.c]
                v = r.a; x = (vx[r.b] + vx[r.c]) ÷ 2; y = (vy[r.b] + vy[r.c]) ÷ 2
            elseif !known[r.b] && known[r.a] && known[r.c]
                v = r.b; x = 2vx[r.a] - vx[r.c]; y = 2vy[r.a] - vy[r.c]
            elseif !known[r.c] && known[r.a] && known[r.b]
                v = r.c; x = 2vx[r.a] - vx[r.b]; y = 2vy[r.a] - vy[r.b]
            else
                continue
            end
        end
        known[v] && continue
        known[v] = true; vx[v] = x; vy[v] = y
        v == target && return (x ÷ 2, y ÷ 2)
        for j in occ[v]
            unknown[j] -= 1
            unknown[j] == 1 && push!(queue, j)
        end
    end
    return nothing
end

mutable struct Row
    v::Vector{Int32}
    c::Vector{Int}
    rx::Int
    ry::Int
    active::Bool
end

@inline function modval(x, p)
    x > p ÷ 2 ? x - p : x
end

# Part 2: sparse Gaussian elimination; eliminate one variable per pivot and
# back-substitute the recorded definitions in reverse order.
function p2_sparse(p::Problem; pprime::Int = 1_000_000_007)
    target = get(p.ids, namehash("X"), 0)
    target == 0 && return nothing
    n = length(p.ids)
    rows = Row[]
    occ = [Int[] for _ in 1:n]
    for r in p.rules
        if r.tag == 0
            v = Int32[r.a]; c = [1]; rx = modval(r.dx, pprime); ry = modval(r.dy, pprime)
        elseif r.tag == 1
            v = Int32[r.a, r.b]; c = [1, pprime-1]
            rx = modval(r.dx, pprime); ry = modval(r.dy, pprime)
        else
            v = Int32[r.a, r.b, r.c]; c = [2, pprime-1, pprime-1]; rx = 0; ry = 0
        end
        idx = length(rows) + 1
        push!(rows, Row(v, c, rx, ry, true))
        for u in v
            push!(occ[u], idx)
        end
    end
    solx = Dict{Int32,Int}()
    soly = Dict{Int32,Int}()
    defs = Tuple{Int32,Vector{Int32},Vector{Int},Int,Int}[]
    while true
        cand = 0
        best = typemax(Int)
        for i in eachindex(rows)
            rows[i].active || continue
            k = length(rows[i].v)
            if k < best
                best = k; cand = i
            end
        end
        cand == 0 && break
        row = rows[cand]
        if isempty(row.v)
            (row.rx != 0 || row.ry != 0) && error("inconsistent instructions")
            row.active = false
            continue
        end
        if length(row.v) == 1
            v = row.v[1]
            inv = invmod(row.c[1], pprime)
            valx = row.rx * inv % pprime
            valy = row.ry * inv % pprime
            solx[v] = valx; soly[v] = valy
            if v == target
                return (modval(valx, pprime) ÷ 2, modval(valy, pprime) ÷ 2)
            end
            row.active = false
            for j in copy(occ[v])
                rows[j].active || continue
                rr = rows[j]
                k = findfirst(==(v), rr.v)
                k === nothing && continue
                f = rr.c[k]
                deleteat!(rr.v, k); deleteat!(rr.c, k)
                rr.rx = (rr.rx - f*valx) % pprime
                rr.ry = (rr.ry - f*valy) % pprime
                rr.rx < 0 && (rr.rx += pprime)
                rr.ry < 0 && (rr.ry += pprime)
                filter!(x -> x != j, occ[v])
            end
            empty!(occ[v])
        else
            pv = Int32(0)
            bestcnt = typemax(Int)
            for u in row.v
                u == target && continue
                cnt = length(occ[u])
                if cnt < bestcnt
                    bestcnt = cnt; pv = u
                end
            end
            pv == 0 && error("no pivot available")
            inv = invmod(row.c[findfirst(==(pv), row.v)], pprime)
            for i in eachindex(row.v)
                row.c[i] = row.c[i] * inv % pprime
            end
            row.rx = row.rx * inv % pprime
            row.ry = row.ry * inv % pprime
            nv = copy(row.v); nc = copy(row.c); nrx = row.rx; nry = row.ry
            dv = Int32[]; dc = Int[]
            for i in eachindex(nv)
                nv[i] == pv && continue
                push!(dv, nv[i]); push!(dc, (pprime - nc[i]) % pprime)
            end
            push!(defs, (pv, dv, dc, nrx, nry))
            row.active = false
            empty!(row.v); empty!(row.c)
            for j in eachindex(rows)
                rows[j].active || continue
                rr = rows[j]
                k = findfirst(==(pv), rr.v)
                k === nothing && continue
                f = rr.c[k]
                deleteat!(rr.v, k); deleteat!(rr.c, k)
                for a in eachindex(nv)
                    u = nv[a]
                    u == pv && continue
                    kk = findfirst(==(u), rr.v)
                    if kk === nothing
                        push!(rr.v, u); push!(rr.c, (pprime - f*nc[a] % pprime) % pprime)
                        push!(occ[u], j)
                    else
                        rr.c[kk] = (rr.c[kk] - f*nc[a]) % pprime
                        rr.c[kk] < 0 && (rr.c[kk] += pprime)
                        if rr.c[kk] == 0
                            deleteat!(rr.v, kk); deleteat!(rr.c, kk)
                            filter!(x -> x != j, occ[u])
                        end
                    end
                end
                rr.rx = (rr.rx - f*nrx) % pprime
                rr.ry = (rr.ry - f*nry) % pprime
                rr.rx < 0 && (rr.rx += pprime)
                rr.ry < 0 && (rr.ry += pprime)
                filter!(x -> x != j, occ[pv])
            end
            empty!(occ[pv])
        end
    end
    for (v, dv, dc, rx, ry) in Iterators.reverse(defs)
        haskey(solx, v) && continue
        sx, sy = rx, ry
        for i in eachindex(dv)
            u = dv[i]; c = dc[i]
            sx = (sx + c*solx[u]) % pprime
            sy = (sy + c*soly[u]) % pprime
        end
        solx[v] = sx; soly[v] = sy
    end
    if haskey(solx, target)
        return (modval(solx[target], pprime) ÷ 2, modval(soly[target], pprime) ÷ 2)
    end
    return nothing
end

# Genuinely different part-2 alternative: dense column-pivot RREF over all
# names, also modulo a prime. Slower, but an independent cross-check.
function p2_dense(p::Problem; pprime::Int = 1_000_000_007)
    target = get(p.ids, namehash("X"), 0)
    target == 0 && return nothing
    n = length(p.ids)
    rows = Vector{Vector{Int}}()
    rhsx = Int[]; rhsy = Int[]
    for r in p.rules
        row = zeros(Int, n)
        if r.tag == 0
            row[Int(r.a)] = 1
        elseif r.tag == 1
            row[Int(r.a)] = 1; row[Int(r.b)] = pprime-1
        else
            row[Int(r.a)] = 2; row[Int(r.b)] = pprime-1; row[Int(r.c)] = pprime-1
        end
        push!(rows, row)
        push!(rhsx, r.tag == 2 ? 0 : mod(Int(r.dx), pprime))
        push!(rhsy, r.tag == 2 ? 0 : mod(Int(r.dy), pprime))
    end
    piv = Int[]
    for col in 1:n
        pp = 0
        for i in (length(piv)+1):length(rows)
            if rows[i][col] != 0
                pp = i; break
            end
        end
        pp == 0 && continue
        k = length(piv) + 1
        rows[k], rows[pp] = rows[pp], rows[k]
        rhsx[k], rhsx[pp] = rhsx[pp], rhsx[k]
        rhsy[k], rhsy[pp] = rhsy[pp], rhsy[k]
        inv = invmod(rows[k][col], pprime)
        @inbounds for j in 1:n
            rows[k][j] = rows[k][j] * inv % pprime
        end
        rhsx[k] = rhsx[k]*inv % pprime
        rhsy[k] = rhsy[k]*inv % pprime
        for i in 1:length(rows)
            i == k && continue
            f = rows[i][col]
            f == 0 && continue
            for j in 1:n
                rows[i][j] = (rows[i][j] - f*rows[k][j]) % pprime
                rows[i][j] < 0 && (rows[i][j] += pprime)
            end
            rhsx[i] = (rhsx[i] - f*rhsx[k]) % pprime
            rhsy[i] = (rhsy[i] - f*rhsy[k]) % pprime
            rhsx[i] < 0 && (rhsx[i] += pprime)
            rhsy[i] < 0 && (rhsy[i] += pprime)
        end
        push!(piv, col)
        length(piv) == n && break
    end
    k = findfirst(==(target), piv)
    k === nothing && return nothing
    return (modval(rhsx[k], pprime) ÷ 2, modval(rhsy[k], pprime) ÷ 2)
end

const DAG = ChoiceDAG(:lines_text)
add_edge!(DAG, :parse_byte, :lines_text, :parsed, parse_byte)
add_edge!(DAG, :parse_split, :lines_text, :parsed, parse_split)
add_edge!(DAG, :p1_sweep, :parsed, :part1_answer, p1_sweep)
add_edge!(DAG, :p1_worklist, :parsed, :part1_answer, p1_worklist)
add_edge!(DAG, :p2_sparse, :parsed, :part2_answer, p2_sparse)
add_edge!(DAG, :p2_dense, :parsed, :part2_answer, p2_dense)
@assert is_acyclic(DAG)

const TEST_LINES = readlines(joinpath(@__DIR__, "..", "data", "day07_test.txt"))
const REAL_LINES = readlines(joinpath(@__DIR__, "..", "data", "day07.txt"))
# The statement's example has no X; this tiny cycle needs elimination, not
# propagation, so it exercises part 2 with a known answer.
const X_LINES = [
    "P is at 0,0", "Q is at 30,30", "R is between P and S",
    "S is between R and Q", "X is between R and S",
]

const T1 = AlgoDAG.tune!(
    DAG, :part1_answer, REAL_LINES;
    test_input = TEST_LINES, expected_test = (10185, 13797),
    seconds_per_edge = 0.01,
)
const T2 = AlgoDAG.tune!(
    DAG, :part2_answer, REAL_LINES;
    test_input = X_LINES, expected_test = (15, 15),
    seconds_per_edge = 0.01,
)
const PLAN1 = compile_plan(DAG, best_plan(T1))
const PLAN2 = compile_plan(DAG, best_plan(T2))

function solve(lines; part1=false)
    return part1 ? PLAN1(lines) : PLAN2(lines)
end

@test solve(TEST_LINES; part1=true) == (10185, 13797)
@test solve(TEST_LINES) === nothing
@test solve(X_LINES; part1=true) === nothing
@test solve(X_LINES) == (15, 15)

# Brute-force and independent dense-oracle cross-checks on the real input.
const REAL_PROBLEM = parse_byte(REAL_LINES)
@test p1_sweep(REAL_PROBLEM) == p1_worklist(REAL_PROBLEM)
@test p2_sparse(REAL_PROBLEM) == p2_dense(REAL_PROBLEM)

println(solve(REAL_LINES; part1=true))
println(solve(REAL_LINES))
