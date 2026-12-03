using Test

include("utils.jl")

function istree(lines, i, j)
    return @inbounds istree(lines[i], j)
end

function istree(line, j)
    return @inbounds istree(codeunits(line)[j])
end

function istree(b)
    return b == UInt8('#')
end

# AB
# DC
function solve1(lines)
    n = length(lines)
    @assert length(lines) == length(first(lines))

    j_trees_mem = zeros(Int, n)

    n_squares = 0
    @views for (i, line) in enumerate(lines)

        n_trees = 0
        for (j, c) in enumerate(codeunits(line))
            if istree(c)
                n_trees += 1
                j_trees_mem[n_trees] = j
            end
        end
        j_trees = j_trees_mem[1:n_trees]
        # j_trees = [j for j in eachindex(line) if istree(line, j)]  # is slower

        for (first_ind, Aj) in enumerate(j_trees)
            # last j whose square still fits
            last_ind = searchsortedlast(j_trees, n-i+Aj)  # Search only on (a view of) the tail of the array
            # last_ind = searchsortedlast(j_trees[(first_ind+1):end], n-i+Aj)+first_ind  # Search only on (a view of) the tail of the array, not faster and more complicated
            for Bj in j_trees[(first_ind+1):last_ind]
                δ = Bj - Aj
                n_squares += istree(lines, i + δ, Aj) && istree(lines, i + δ, Bj)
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
        # for Aj in eachindex(line)
        #     istree(lines, Ai, Aj) || continue
        for (Aj, b) in enumerate(codeunits(line))
            istree(b) || continue
            # println("A=$((Ai, Aj)), 0 <= δi <= ($Aj-1) = $(Aj-1)")
            for δi in 0:(Aj-1)
                # println("\tδi=$δi, 0 <= δj <= $n-max($Aj, $Ai + $δi) = $(n-max(Aj, Ai + δi))")
                for δj in 1:(n-max(Aj, Ai+δi))
                    Bi, Bj = Ai+δi, Aj+δj
                    # println("\t\tδj=$δj, B=$((Bi, Bj))")
                    istree(lines, Bi, Bj) || continue
                    istree(lines, Bi + δj, Bj - δi) || continue
                    istree(lines, Ai + δj, Aj - δi) || continue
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
    @test solve(split(lines)) == expected
end

lines = readlines("data/day03.txt")
println(solve(lines; part1=true))
println(solve(lines))

# @profview @btime solve($lines; part1=true)
# @profview @btime solve($lines)