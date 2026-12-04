
using Test

include("utils.jl")

function ind(b)::Int
    findfirst(==(b), codeunits("roygbv"))
end

function len_works(len, line_b, seq_buffer)
    seq = seq_buffer
    seq[1:len] .= 0
    for block_start in 1:len:length(line_b)
        block = @view line_b[block_start:min(block_start+len-1, end)]
        for (j, b) in enumerate(block)
            b == UInt8('?') && continue
            seq[j] == 0 && (seq[j] = b)
            seq[j] != b && return false
        end
    end
    return true
end

function solve_line(line_b, seq_buffer)::Int
    for len in 1:length(line_b)
        if len_works(len, line_b, seq_buffer)
            return len
        end
    end
end

function solve(lines; part1=false)
    seq_buffer = zeros(UInt8, part1 ? 8 : 2000)
    if part1
        total_len = 0
        for line in lines
            len = solve_line(codeunits(line), seq_buffer)
            total_len += len
        end
    else
        return solve_line(codeunits(join(lines)), seq_buffer)
    end
    return total_len
end

@test solve(readlines("data/day04_test.txt"); part1=true) == 16
@test solve(readlines("data/day04_test.txt")) == 29

lines = readlines("data/day04.txt")
println(solve(lines; part1=true))
println(solve(lines))

# @profview @btime solve($lines; part1=true)
# @profview @btime solve($lines)


#=
Optimizations:
 - part2: go through lines more efficiently without building the whole string

 - test on highly composite numbers -> it eliminates all its divisors
A way to not start again from scratch but to double/triple/quintuple etc the sequence recursively
 -> To candidates, add seq^(block_start-1) * (failed_block)
 -> then BFS


eg: if not 6 then not any of its divisors
4 -> 2 1
6 -> 3
5
7
else 8 (don't need to test)

something like

if 4
    if 2
        if 1
            return 1
        end
        return 2
    end
    if 6
        if 3
            return 3
        end
        return 6
    end
    return 4
end

if 5
    return 5
end
if 7
    return 7
end
return 8

test all lengths at once (huge memory, triangular matrix)
=#
