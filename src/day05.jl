using Test

include("utils.jl")

function dec2oct(num10)
    num8 = 0
    while num10 > 0
        num10, d = fldmod(num10, 10)
        num8 = 8num8 + d
    end
    return num8
end

function replace_digits(num, from, to)
    bytes = codeunits(string(num))
    num = 0
    for byte in bytes
        d = byte - UInt8('0')
        num = 10num + (d == from ? to : d)
    end
    return num
end

function button2function(button)
    n = length(button)
    if n == 3
        return num -> 10num + button[2] - UInt8('0')
    elseif n == 4
        if button[2] == UInt8('*')
            return num -> num * (button[3] - UInt8('0'))
        else
            return num -> num ÷ (button[3] - UInt8('0'))
        end
    elseif n == 5
        return num -> parse_int(codeunits(string(num; base=8)))
    elseif button[3] == UInt8('-')
        return num -> replace_digits(num, UInt8(button[2]) - UInt8('0'), UInt8(button[5]) - UInt8('0'))
    else
        return num -> num ÷ 10
    end
end
button2function(s::String) = button2function(codeunits(s))

function press_buttons!(reached, n, functions)
    n >= 10_000 && return
    reached[n+1] && return
    reached[n+1] = true
    for f in functions
        press_buttons!(reached, f(n), functions)
    end
end

function solve1(lines)
    functions = [button2function(codeunits(s)) for s in split(only(lines))]
    reached = falses(1000)
    n = 0
    for f1 in functions
        n1 = f1(n)
        for f2 in functions
            n2 = f2(n1)
            for f3 in functions
                n3 = f3(n2)
                reached[n3+1] = true
            end
        end
    end
    sum(i-1 for (i, v) in enumerate(reached) if v)
end

function solve2(lines)
    functions = [button2function(codeunits(s)) for s in split(only(lines))]
    reached = falses(10000)
    press_buttons!(reached, 0, functions)
    sum(i-1 for (i, v) in enumerate(reached) if v)
end

function solve(lines; part1=false)
    part1 && return solve1(lines)
    part1 || return solve2(lines)
end

@test button2function("[3]")(0) == 3
@test button2function("[3]")(3) == 33
@test button2function("[*9]")(0) == 0
@test button2function("[*9]")(123) == 1107
@test button2function("[/7]")(118) == 16
@test button2function("[/7]")(16) == 2
@test button2function("[1->8]")(101) == 808
@test button2function("[8->0]")(808) == 0
@test button2function("[oct]")(123) == 173
@test button2function("[oct]")(173) == 255
@test button2function("[bksp]")(26) == 2
@test button2function("[bksp]")(2) == 0

@test solve(readlines("data/day05_test.txt"); part1=true) == 4268
@test solve(readlines("data/day05_test.txt")) == 35332647

lines = readlines("data/day05.txt")
println(solve(lines; part1=true))
println(solve(lines))

# @profview @btime solve($lines; part1=true)
# @profview @btime solve($lines)



#=
0. Write more atomic test cases
1. do not do strings
2. buffer for digits
3. recursion bad ?
=#