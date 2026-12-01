using Test

include("utils.jl")

function solve(lines; part1=false)
    n = length(lines)
    l = Vector{Int}(undef, n)

    for (i, line) in enumerate(lines)
        l[i] = parse_int(codeunits(line))
    end


    counts = [(x, count(==(x), l)) for x in unique(l)]
    return prod(map(t -> t[1], sort(counts; by=t -> t[2], rev=part1)[1:3]))
end

@test solve(readlines("data/day01_test.txt"); part1=true) == 186276
@test solve(readlines("data/day01_test.txt")) == 193050

lines = readlines("data/day01.txt")
println(solve(lines; part1=true))
println(solve(lines))

@profview @btime solve($lines; part1=true)
@profview @btime solve($lines)
