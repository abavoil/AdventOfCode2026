using Test

include("utils.jl")

function solve1(lines)
    n = length(lines)
    @assert length(lines) == length(first(lines))
    n_squares = 0
    tests = 0
    for (i, line) in enumerate(lines)
        for j in eachindex(line)
            @inbounds for side in 1:min(n-i, n-j)
                tests += 1
                codeunits(lines[i])[j] != UInt8('#') && continue
                codeunits(lines[i])[j+side] != UInt8('#') && continue
                codeunits(lines[i+side])[j+side] != UInt8('#') && continue
                codeunits(lines[i+side])[j] != UInt8('#') && continue
                n_squares += 1
            end
        end
    end
    return n_squares
end

# Solving only one part? In the other branch call
# `part1 || throw_not_implemented(part1)` (or `part1 && ...` for part 2 only).
function solve(lines; part1=false)
    part1 && return solve1(lines)
    part1 || throw_not_implemented(part1)
end

tests1 = [
    ("""#...#
        .....
        .....
        .....
        #...#
        """, 1),
    (""".#..#
        .....
        .....
        .#..#
        .....
        """, 1),
    (""".....
        .....
        .##..
        .##..
        .....
        """, 1),
    ("""#.###
        .##.#
        ##.##
        .#.#.
        .##.#
        """, 1),
    ("""#..#
        .##.
        .##.
        #..#
        """, 2),
    ("""#...#
        .....
        ..#.#
        .....
        #.#.#
        """, 2),
    ("""#...#..
        .......
        ..#...#
        .......
        #...#..
        .......
        ..#...#
        """, 2),
    (""".##..
        .##.#
        .....
        #.##.
        ..##.
        """, 2),
    ("""#.#.#
        .....
        #.#.#
        .....
        #.#.#
        """, 5),
    ("""#####
        #####
        #####
        #####
        #####
        """, 30),
]

for (lines, expected) in tests1
    @test solve(split(lines); part1=true) == expected
end

lines = readlines("data/day03.txt")
println(solve(lines; part1=true))
println(solve(lines))

# @profview @btime solve(lines; part1=true)
# @profview @btime solve(lines)
