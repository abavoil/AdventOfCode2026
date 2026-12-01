using Test

include("utils.jl")

function solve(lines; part1=false)
    occurences = zeros(Int, 1000)
    for line in lines
        occurences[parse_int(codeunits(line))] += 1
    end

    by = if part1
        identity
    else
        x -> iszero(x) ? length(lines) : x
    end

    numbers = partialsortperm(occurences, 1:3; by, rev=part1)
    return prod(numbers)
end

@test solve(readlines("data/day01_test.txt"); part1=true) == 186276
@test solve(readlines("data/day01_test.txt")) == 193050

lines = readlines("data/day01.txt")
println(solve(lines; part1=true))
println(solve(lines))

# @profview @btime solve(lines; part1=true)
# @profview @btime solve(lines)
