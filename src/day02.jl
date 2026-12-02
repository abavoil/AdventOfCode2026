using Test

const PATTERN = codeunits("rvbgyo")

function pos2num(pos)
    for (num, p) in enumerate(codeunits("roygbv"))
        if p == pos
            return num
        end
    end
    return -1
end

function _solve1(instructions)
    d = 0
    prev_num = 1
    for pos in instructions
        num = pos2num(pos)
        if num <= prev_num
            d += 6
        end
        d += (num - prev_num)
        prev_num = num
    end
    return d
end

function _solve2(instructions)
    counts = zeros(Int, length(PATTERN))
    for b in instructions
        for (i, pat_b) in enumerate(PATTERN)
            if b == pat_b
                counts[i] += 1
                continue
            end
        end
    end

    dist = 0
    gap = 0
    for c in counts
        if c == 0
            gap += 1
        else
            dist += 6c - gap
            gap = 1
        end
    end
    dist
end

function solve(lines; part1=false)
    part1 && return _solve1(codeunits(only(lines)))
    return _solve2(codeunits(only(lines)))
end

tests_p1 = [("obbvb", 16), ("roygbv", 11), ("vbgyor", 30), ("vvvvvv", 35)]
tests_p2 = [("rybryb", 32), ("vrvbvg", 33), ("groovyyoyo", 55), ("roygbvroygbvroygbv", 103)]

@testset begin
    for (input, expected) in tests_p1
        @test solve([input]; part1=true) == expected
    end

    for (input, expected) in tests_p2
        @test solve([input]) == expected
    end
end

lines = readlines("data/day02.txt")
println(solve(lines; part1=true))
println(solve(lines))

# @profview @btime solve(lines; part1=true)
# @profview @btime solve(lines)
