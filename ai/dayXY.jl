using Test

include("utils.jl")

# Template for an AI version: copy to ai/dayNN_vM.jl and fill in the two parts.
function solve(lines; part1=false)
    return 0
end

@test solve(readlines("data/dayXY_test.txt"); part1=true) == 0
@test solve(readlines("data/dayXY_test.txt")) == 0

lines = readlines("data/dayXY.txt")
println(solve(lines; part1=true))
println(solve(lines))
