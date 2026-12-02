using Test

include("utils.jl")

# Template for an AI version: copy to ai/dayNN_vM.jl and fill in the two parts.
# Solving only one part? In the other branch call
# `part1 || throw_not_implemented(part1)` (or `part1 && ...` for part 2 only).
function solve(lines; part1=false)
    return 0
end

@test solve(readlines("data/dayXY_test.txt"); part1=true) == 0
@test solve(readlines("data/dayXY_test.txt")) == 0

lines = readlines("data/dayXY.txt")
println(solve(lines; part1=true))
println(solve(lines))
