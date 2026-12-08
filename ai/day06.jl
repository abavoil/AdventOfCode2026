using Test
using AlgoDAG

include("utils.jl")

# Day 6: reconstruct the square grid from an undirected adjacency list.
#
# Brute-force oracle: Dict/Set adjacency, BFS from every light, pick the unique
# light with minimum total distance (O(V*(V+E))).
# Efficient approach: byte-level parse into CSR arrays, BFS from one corner and
# an adjacent corner; d1+d2 and d1-d2 give (row, col) in O(L + V + E).
# AlgoDAG compares two parsers, two BFS implementations and two center kernels.
# Offsets can be flipped/swapped freely, so part 2 fits the 8 grid symmetries
# to the three anchored coordinates and applies the match to light 2026.

const ANCHORS = (1, 2, 3)
const TARGETS = ((47, 30), (29, 59), (56, 35))
const TARGET_ID = 2026

# A graph is (src, starts, nb, maxid, degree, off, adj): CSR adjacency.
function build_graph(src, starts, nb, maxid)
    degree = zeros(Int, maxid)
    @inbounds for i in eachindex(src)
        degree[src[i]] += starts[i + 1] - starts[i]
    end
    @inbounds for v in nb
        degree[v] += 1
    end
    off = Vector{Int}(undef, maxid + 1)
    off[1] = 0
    @inbounds for i in 1:maxid
        off[i + 1] = off[i] + degree[i]
    end
    adj = Vector{Int}(undef, off[maxid + 1])
    cur = copy(off)
    @inbounds for i in eachindex(src)
        s = src[i]
        for k in starts[i]:starts[i + 1] - 1
            v = nb[k]
            cur[s] += 1
            adj[cur[s]] = v
            cur[v] += 1
            adj[cur[v]] = s
        end
    end
    return (src, starts, nb, maxid, degree, off, adj)
end

function parse_bytes(input)
    lines = input.lines
    nl = length(lines)
    src = Vector{Int}(undef, nl)
    starts = Vector{Int}(undef, nl + 1)
    nb = Int[]
    sizehint!(nb, 4nl)
    maxid = 0
    @inbounds for (i, line) in enumerate(lines)
        b = codeunits(line)
        L = length(b)
        p = 1
        v = 0
        while b[p] != 0x2d
            v = v * 10 + Int(b[p]) - 0x30
            p += 1
        end
        src[i] = v
        v > maxid && (maxid = v)
        p += 1
        starts[i] = length(nb) + 1
        while p <= L
            v = 0
            while p <= L && b[p] != 0x2c
                v = v * 10 + Int(b[p]) - 0x30
                p += 1
            end
            push!(nb, v)
            v > maxid && (maxid = v)
            p += 1
        end
    end
    starts[nl + 1] = length(nb) + 1
    return build_graph(src, starts, nb, maxid), input
end

function parse_split(input)
    lines = input.lines
    nl = length(lines)
    src = Vector{Int}(undef, nl)
    starts = Vector{Int}(undef, nl + 1)
    nb = Int[]
    sizehint!(nb, 4nl)
    maxid = 0
    @inbounds for (i, line) in enumerate(lines)
        id_text, rest = split(line, '-'; limit=2)
        id = parse(Int, id_text)
        src[i] = id
        id > maxid && (maxid = id)
        starts[i] = length(nb) + 1
        for text in split(rest, ',')
            v = parse(Int, text)
            push!(nb, v)
            v > maxid && (maxid = v)
        end
    end
    starts[nl + 1] = length(nb) + 1
    return build_graph(src, starts, nb, maxid), input
end

function bfs_queue(g, s)
    src, starts, nb, maxid, degree, off, adj = g
    d = fill(-1, maxid)
    q = Vector{Int}(undef, count(!iszero, degree))
    d[s] = 0
    q[1] = s
    head = 1
    tail = 1
    @inbounds while head <= tail
        v = q[head]
        head += 1
        nd = d[v] + 1
        for k in off[v] + 1:off[v + 1]
            w = adj[k]
            if d[w] < 0
                d[w] = nd
                tail += 1
                q[tail] = w
            end
        end
    end
    return d
end

function bfs_layered(g, s)
    src, starts, nb, maxid, degree, off, adj = g
    d = fill(-1, maxid)
    d[s] = 0
    frontier = [s]
    while !isempty(frontier)
        next = Int[]
        sizehint!(next, 2length(frontier))
        @inbounds for v in frontier
            nd = d[v] + 1
            for k in off[v] + 1:off[v + 1]
                w = adj[k]
                if d[w] < 0
                    d[w] = nd
                    push!(next, w)
                end
            end
        end
        frontier = next
    end
    return d
end

# A placement is (coords, side, input), with coords indexed by light ID.
function embed(g, input, bfs)
    degree = g[5]
    maxid = g[4]
    corners = Int[]
    for id in 1:maxid
        degree[id] == 2 && push!(corners, id)
    end
    side = isqrt(count(!iszero, degree)) - 1
    a = corners[1]
    da = bfs(g, a)
    b = corners[findfirst(c -> da[c] == side, corners)]
    db = bfs(g, b)
    coords = fill((-1, -1), maxid)
    @inbounds for v in 1:maxid
        iszero(degree[v]) && continue
        coords[v] = ((da[v] + db[v] - side) ÷ 2, (da[v] - db[v] + side) ÷ 2)
    end
    return (coords, side, input)
end

coords_two_bfs(state) = embed(first(state), last(state), bfs_queue)
coords_layered_bfs(state) = embed(first(state), last(state), bfs_layered)

function center_by_scan(placement)
    coords, side, input = placement
    mid = side ÷ 2
    @inbounds for (id, rc) in enumerate(coords)
        rc == (mid, mid) && return id
    end
    error("no light at the grid center")
end

# Independent center rule: in an odd square grid the center uniquely minimizes
# the total Manhattan distance to every light.
function center_by_sumdist(placement)
    coords, side, input = placement
    best = 0
    bestsum = typemax(Int)
    @inbounds for (i, ri) in enumerate(coords)
        ri[1] < 0 && continue
        total = 0
        for rj in coords
            rj[1] < 0 && continue
            total += abs(ri[1] - rj[1]) + abs(ri[2] - rj[2])
        end
        if total < bestsum
            bestsum = total
            best = i
        end
    end
    return best
end

function part2_apply_transform(placement)
    coords, side, input = placement
    ids = input.anchors
    targets = input.targets
    (ra, ca) = coords[ids[1]]
    (rb, cb) = coords[ids[2]]
    (rc, cc) = coords[ids[3]]
    (r, c) = coords[input.id]
    for swap in (false, true), sr in (1, -1), sc in (1, -1)
        A = swap ? (ca, ra) : (ra, ca)
        B = swap ? (cb, rb) : (rb, cb)
        C = swap ? (cc, rc) : (rc, cc)
        X = swap ? (c, r) : (r, c)
        tr = targets[1][1] - sr * A[1]
        tc = targets[1][2] - sc * A[2]
        if (sr * B[1] + tr, sc * B[2] + tc) == targets[2] &&
           (sr * C[1] + tr, sc * C[2] + tc) == targets[3]
            return (sr * X[1] + tr, sc * X[2] + tc)
        end
    end
    error("anchors do not determine a grid orientation")
end

const DAG = let
    dag = ChoiceDAG(:input)
    add_edge!(dag, :parse_bytes, :input, :graph, parse_bytes)
    add_edge!(dag, :parse_split, :input, :graph, parse_split)
    add_edge!(dag, :coords_two_bfs, :graph, :coords, coords_two_bfs)
    add_edge!(dag, :coords_layered_bfs, :graph, :coords, coords_layered_bfs)
    add_edge!(dag, :center_by_scan, :coords, :part1_answer, center_by_scan)
    add_edge!(dag, :center_by_sumdist, :coords, :part1_answer, center_by_sumdist)
    add_edge!(dag, :part2_apply_transform, :coords, :part2_answer, part2_apply_transform)
    @assert is_acyclic(dag)
    dag
end

const TEST1_LINES = readlines(joinpath(@__DIR__, "..", "data", "day06_test.txt"))
const TEST2_LINES = readlines(joinpath(@__DIR__, "..", "data", "day06_test2.txt"))
const TRAIN_LINES = readlines(joinpath(@__DIR__, "..", "data", "day06.txt"))
const REAL_INPUT = (lines=TRAIN_LINES, anchors=ANCHORS, targets=TARGETS, id=TARGET_ID)
# The statement's small coordinates belong to the 3x3 example.
const TEST_INPUT = (
    lines=TEST1_LINES,
    anchors=(1, 2, 3),
    targets=((11, 20), (10, 22), (12, 20)),
    id=7,
)

function tuned_plan(target, expected)
    path = joinpath(homedir(), ".config", "opencode", "tmp", "day06_$(target)_plan.toml")
    res = AlgoDAG.tune!(
        DAG,
        target,
        REAL_INPUT;
        test_input=TEST_INPUT,
        expected_test=expected,
        seconds_per_edge=0.01,
        plan_path=path,
    )
    plan = compile_plan(DAG, best_plan(res))
    loaded = load_plan(DAG, path)
    @assert loaded(TEST_INPUT) == expected
    rm(path; force=true)
    return plan
end

const PLAN_PART1 = tuned_plan(:part1_answer, 6)
const PLAN_PART2 = tuned_plan(:part2_answer, (12, 22))

function solve2(lines, anchors=ANCHORS, targets=TARGETS, id=TARGET_ID)
    return PLAN_PART2((lines=lines, anchors=anchors, targets=targets, id=id))
end

function solve(lines; part1=false)
    return part1 ? PLAN_PART1((lines=lines, anchors=ANCHORS, targets=TARGETS, id=TARGET_ID)) : solve2(lines)
end

# Slow oracle used only for verification, never in solve.
function brute_center(lines)
    adj = Dict{Int,Set{Int}}()
    for line in lines
        id_text, rest = split(line, '-'; limit=2)
        id = parse(Int, id_text)
        nbrs = get!(adj, id, Set{Int}())
        for text in split(rest, ',')
            v = parse(Int, text)
            push!(nbrs, v)
            push!(get!(adj, v, Set{Int}()), id)
        end
    end
    best = 0
    bestsum = typemax(Int)
    for s in keys(adj)
        dist = Dict(s => 0)
        q = [s]
        head = 1
        while head <= length(q)
            v = q[head]
            head += 1
            for w in adj[v]
                if !haskey(dist, w)
                    dist[w] = dist[v] + 1
                    push!(q, w)
                end
            end
        end
        total = sum(values(dist))
        if total < bestsum
            bestsum = total
            best = s
        end
    end
    return best
end

@test brute_center(TEST1_LINES) == 6
@test brute_center(TEST2_LINES) == 25
@test solve(TEST1_LINES; part1=true) == 6
@test solve(TEST2_LINES; part1=true) == 25
@test solve2(TEST1_LINES, (1, 2, 3), ((11, 20), (10, 22), (12, 20)), 7) == (12, 22)
@test solve2(TEST2_LINES, (1, 2, 3), ((11, 20), (11, 21), (11, 22)), 7) == (13, 24)

println(solve(TRAIN_LINES; part1=true))
println(solve(TRAIN_LINES))
