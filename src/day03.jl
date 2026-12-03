using Test

include("utils.jl")

function istree(lines, i, j)
    @inbounds codeunits(lines[i])[j] == UInt8('#')
end

function solve1(lines)
    n = length(lines)
    @assert length(lines) == length(first(lines))
    n_squares = 0
    for (i, line) in enumerate(lines)
        for j in eachindex(line)
            istree(lines, i, j) || continue
            for side in 1:min(n-i, n-j)
                istree(lines, i, j+side) || continue
                istree(lines, i+side, j+side) || continue
                istree(lines, i+side, j) || continue
                n_squares += 1
            end
        end
    end
    return n_squares
end

# AB    A
# DC   D B
#       C
function solve2(lines)
    n = length(lines)
    @assert length(lines) == length(first(lines))
    n_squares = 0
    for (Ai, line) in enumerate(lines)
        for Aj in eachindex(line)
            # println("$(Ai) $(Aj)")
            istree(lines, Ai, Aj) || continue
            for Bi in (Ai+1):n
                for Bj in Aj:n
                    δi = Bi - Ai
                    δj = Bj - Aj
                    # println("    $Bi, $Bj, δi=$δi, δj=$δj")
                    istree(lines, Bi, Bj) || continue
                    # @show 1
                    1 <= Bi + δj <= n || continue
                    # @show 2.1
                    1 <= Bj - δi <= n || continue
                    # @show 2.2
                    istree(lines, Bi + δj, Bj - δi) || continue
                    # @show 2
                    1 <= Ai + δj <= n || continue
                    # @show 3.1
                    1 <= Aj - δi <= n || continue
                    # @show 3.2
                    istree(lines, Ai + δj, Aj - δi) || continue
                    # @show 3
                    n_squares += 1
                end
            end
        end
    end
    return n_squares
end

# Solving only one part? In the other branch call
# `part1 || throw_not_implemented(part1)` (or `part1 && ...` for part 2 only).
function solve(lines; part1=false)
    part1 && return solve1(lines)
    part1 || return solve2(lines)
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

tests2 = [
    ("""#...#
        .....
        .....
        .....
        #...#
        """, 1),
    (""".#...
        ....#
        .....
        #....
        ...#.
        """, 1),
    ("""..#..
        .....
        #...#
        .....
        ..#..
        """, 1),
    ("""....#..
        .......
        #......
        .......
        ......#
        .......
        ..#....
        """, 1),
    ("""#..#..#
        .......
        .......
        #..#..#
        .......
        .......
        #..#..#
        """, 6),
    ("""..#....
        ....#..
        .#....#
        ...#...
        #....#.
        ..#....
        ....#..
        """, 6),
    ("""#.###
        .##.#
        ##.##
        .#.#.
        .##.#
        """, 5),
    ("""#######
        #######
        #######
        #######
        #######
        #######
        #######
        """, 196)]

for (lines, expected) in tests1
    @test solve(split(lines); part1=true) == expected
end

for (i, (lines, expected)) in enumerate(tests2)
    println("test $i")
    @test solve(split(lines)) == expected
end

lines = readlines("data/day03.txt")
println(solve(lines; part1=true))
println(solve(lines))

# @profview @btime solve(lines; part1=true)
# @profview @btime solve(lines)

#=
p1:
 - go through line once to record all trees, then check tree by tree
=#