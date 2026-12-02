using Test

include("utils.jl")

@inline function parse_num(line)
    n = 0
    for b in codeunits(line)
        n = 10n + (b - 0x30)
    end
    return n
end

function solve(lines; part1=false)
    counts = zeros(UInt8, 1000)
    @inbounds for line in lines
        counts[parse_num(line)] += 0x01
    end

    n1 = n2 = n3 = 0
    if part1
        c1 = c2 = c3 = 0x00
        @inbounds for num in 1:1000
            cnt = counts[num]
            cnt == 0 && continue
            if cnt > c1
                n1, c1 = num, cnt
                if cnt > c2
                    n1, n2 = n2, n1
                    c1, c2 = c2, c1
                    if cnt > c3
                        n2, n3 = n3, n2
                        c2, c3 = c3, c2
                    end
                end
            end
        end
    else
        c1 = c2 = c3 = typemax(UInt8)
        @inbounds for num in 1:1000
            cnt = counts[num]
            cnt == 0 && continue
            if cnt < c1
                n1, c1 = num, cnt
                if cnt < c2
                    n1, n2 = n2, n1
                    c1, c2 = c2, c1
                    if cnt < c3
                        n2, n3 = n3, n2
                        c2, c3 = c3, c2
                    end
                end
            end
        end
    end
    return n1 * n2 * n3
end

@test solve(readlines("data/day01_test.txt"); part1=true) == 186276
@test solve(readlines("data/day01_test.txt")) == 193050

lines = readlines("data/day01.txt")
println(solve(lines; part1=true))
println(solve(lines))
