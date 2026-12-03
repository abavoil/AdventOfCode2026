# Template for a new day: copy to `dayNN.jl` and fill in the two parts.

using Test

include("utils.jl")

function solve(lines; part1=false)
    part1 && throw_not_implemented(part1)
    part1 || throw_not_implemented(part1)
end

@test solve(readlines("data/dayXY_test.txt"); part1=true) == 0
@test solve(readlines("data/dayXY_test.txt")) == 0

lines = readlines("data/dayXY.txt")
println(solve(lines; part1=true))
println(solve(lines))

# @profview @btime solve($lines; part1=true)
# @profview @btime solve($lines)
