using Test

include("utils.jl")

function solve1(lines)
    seed = lines[1][7:end]
    start = parse(Int, lines[2][17:end])
    len = parse(Int, lines[3][18:end])
    rng = seed
    step = 1
    while length(rng) < start + len
        rng *= reverse(rng[step:(2step-1)])
        step+=1
    end
    return rng[start:(start+len-1)]
end


function solve(lines; part1=false)
    part1 || throw_not_implemented(part1)
    solve1(lines)
end

@test solve(readlines("data/day08_test.txt"); part1=true) == "dceacbed"

lines = readlines("data/day08.txt")
println(solve(lines; part1=true))

# @profview @btime solve($lines; part1=true)
