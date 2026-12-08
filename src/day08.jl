using Test

include("utils.jl")

T(n) = (n * (n+1)) >> 1

function char_at(i, seed, l0)
    i <= l0 && return seed[i]
    step = ceil(Int, (sqrt(1 + 8 * (i - l0)) - 1) / 2)  # l0 + x*(x+1)/2 = i, step = ceil(x)
    k = l0 + T(step) - i                                # gap between i and last symbol generated at that step
    prev_i = step + k                                   # symbol at i came from this position
    return char_at(prev_i, seed, l0)
end
char_at(i, seed) = char_at(i, seed, length(seed))

function solve(seed, start, len)
    l0 = length(seed)
    return join([char_at(i, seed, l0) for i in start:(start+len-1)])
end

function solve(lines; part1=false)
    seed = lines[1][7:end]
    start = parse(Int, lines[2][17:end])
    len = parse(Int, lines[3][18:end])
    solve(seed, part1 ? start : start + 100000000000000, len)
end

@test solve(readlines("data/day08_test.txt"); part1=true) == "dceacbed"
@test solve(readlines("data/day08_test.txt")) == "edebcaac"

lines = readlines("data/day08.txt")
println(solve(lines; part1=true))
println(solve(lines))

# kkddhjrdhjkddkjd

@profview @btime solve($lines; part1=true)
@profview @btime solve($lines)

# println("i\tstep\tprev_i")
l0 = length(seed)
join([char_at(i, seed, l0) for i in start:(start+len-1)])
char_at(30, seed)
