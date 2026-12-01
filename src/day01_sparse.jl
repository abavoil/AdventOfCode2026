using Test

include("utils.jl")

function solve(lines; part1=false)
    occurences = zeros(UInt, 1_000)
    for line in lines
        occurences[parse_int(codeunits(line))] += 1
    end

    compare = if part1
        (x, y) -> x > y
    else
        (x, y) -> x < y
    end

    num1 = num2 = num3 = 0
    count1 = count2 = count3 = part1 ? 0 : length(lines)
    for (num, count) in enumerate(occurences)
        count == 0 && continue
        if compare(count, count1)
            num1, count1 = num, count
            if compare(count1, count2)
                num1, num2 = num2, num1
                count1, count2 = count2, count1
                if compare(count2, count3)
                    num2, num3 = num3, num2
                    count2, count3 = count3, count2
                end
            end
        end
    end
    return num1 * num2 * num3
end

@test solve(readlines("data/day01_test.txt"); part1=true) == 186276
@test solve(readlines("data/day01_test.txt")) == 193050

lines = readlines("data/day01.txt")
println(solve(lines; part1=true))
println(solve(lines))

# @profview @btime solve(lines; part1=true)
# @profview @btime solve(lines)
