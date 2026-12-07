using Test

include("utils.jl")
function eval_line!(known_positions, line, lines)
    label, _, rest = split(line; limit=3)

    if label in keys(known_positions)
        return known_positions[label]
    end
    if rest[1] == 'a'  # at
        _, coords = split(rest)
        x_, y_ = split(coords, ',')
        x, y = parse(Int, x_), parse(Int, y_)
    elseif rest[1] == 'b'  # between
        _, label1, _, label2 = split(rest)
        i1 = searchsortedfirst(lines, label1)
        x1, y1 = eval_line!(known_positions, lines[i1], lines)
        i2 = searchsortedfirst(lines, label2)
        x2, y2 = eval_line!(known_positions, lines[i2], lines)
        x, y = (x1+x2)>>1, (y1+y2)>>1
    else  # from
        coords, _, label1 = split(rest)
        dx_, dy_ = split(coords, ',')
        dx, dy = parse(Int, dx_), parse(Int, dy_)
        i1 = searchsortedfirst(lines, label1)
        x1, y1 = eval_line!(known_positions, lines[i1], lines)
        x, y = x1+dx, y1+dy
    end
    known_positions[label] = (x, y)
    return (x, y)
end

function solve1(lines)
    sort!(lines)
    known_positions = Dict{String,Tuple{Int,Int}}()
    eval_line!(known_positions, "_ is +0,-0 from SHOVEL", lines)
    x, y = known_positions["SHOVEL"]
    return "$x,$y"
end

function solve(lines; part1=false)
    part1 && return solve1(lines)
    part1 || throw_not_implemented(part1)
end

@test solve(readlines("data/day07_test.txt"); part1=true) == "10185,13797"
# @test solve(readlines("data/day07_test.txt")) == 0

lines = readlines("data/day07.txt")
println(solve(lines; part1=true))
# println(solve(lines))

# @profview @btime solve($lines; part1=true)
# @profview @btime solve($lines)

#=
readlines once and build the index, then work with numbers only
label[label_index] (sorted), assign a number to each label

eqs : between/from, pars
eq_ids_of[label_index]

To be updated:
n_unknown[eq]
pos[label_index] (at statements directly land there)

while pos[X][1] == typemax(Int)
    for (eq_id, n) in enumerate(n_unknown)
        n != 1 && continue
        match between, from, at
            solve for last unknown
            pos[last_unknwn] = solution
            n_unknowns[eq_ids_of[last unknown]] .-= 1
=#