using Test

# Last year's Day 1, kept as the worked example for the 2026 solution contract.
function solve(lines; part1=false)
    n = length(lines)
    l1 = Vector{Int}(undef, n)
    l2 = Vector{Int}(undef, n)

    for (i, line) in enumerate(lines)
        l1[i], l2[i] = parse.(Int, split(line))
    end

    if part1
        return sum(abs.(sort(l1) .- sort(l2)))
    else
        return sum(x * count(==(x), l1) * count(==(x), l2) for x in intersect(unique(l1), unique(l2)))
    end
end

@test solve(readlines("data/day00_test.txt"); part1=true) == 11
@test solve(readlines("data/day00_test.txt")) == 31

lines = readlines("data/day00.txt")
println(solve(lines; part1=true))
println(solve(lines))

# @profview @btime solve(lines; part1=true)
# @profview @btime solve(lines)
