using Test

include("utils.jl")

lines = readlines("data/day06.txt")

function solve1(lines)
    N = 2026
    # pairs = [(light1, light2), (light2, light1)]  -> a lot of searchsorted
    neighbors = [[N+1, N+1, N+1, N+1] for _ in 1:N]  # At most, each light is connected to 4 lights, there are at least 2026 lights
    is_light = falses(N+1)
    n_connections = zeros(Int, N+1)
    for line in lines
        light1_s, lights2s = split(line, '-')
        light1 = parse_int(Int, codeunits(light1_s))

        is_light[light1] = true
        for light2_s in split(lights2s, ',')
            light2 = parse_int(Int, codeunits(light2_s))

            is_light[light2] = true
            n_connections[light1] += 1
            n_connections[light2] += 1

            neighbors[light1][n_connections[light1]] = light2
            neighbors[light2][n_connections[light2]] = light1
        end
    end

    nb_lights = sum(is_light)
    side_length = Int(sqrt(nb_lights))
    n_coronas = side_length÷2  # center at (c, c)

    curr_light = findfirst(i -> is_light[i] && n_connections[i] <= 2, eachindex(is_light))

    coronas = Array{Array{Int}}[]  # part 2
    for corona_i in reverse(1:n_coronas)
        corona = Array{Int}[]
        for side_i in 1:4
            side = zeros(Int, 2corona_i)
            for pos_i in 1:(side_i<4 ? 2corona_i : (2corona_i-1))
                side[pos_i] = curr_light
                is_light[curr_light] = false
                # println(neighbors[curr_light])
                # println(is_light[neighbors[curr_light]])
                # println(n_connections[neighbors[curr_light]])
                neighbor_i = findfirst(n -> is_light[n] && n_connections[n] <= 3, neighbors[curr_light])
                # println("$((2corona_i) * (side_i-1) + pos_i)\t$curr_light\t$(neighbors[curr_light])")
                curr_light = neighbors[curr_light][neighbor_i]
            end
            push!(corona, side)
        end
        corona[end][end] = curr_light
        is_light[curr_light] = false
        # println("$(8corona_i)\t$curr_light\t$(neighbors[curr_light])")

        i = findfirst(i -> is_light[i], neighbors[corona[1][2]])
        curr_light = neighbors[corona[1][2]][i]
        for side in corona
            for light in side
                n_connections[neighbors[light]] .-= 1
            end
        end
        push!(coronas, corona)
    end
    curr_light
end

function solve(lines; part1=false)
    part1 && return solve1(lines)
    part1 || throw_not_implemented(part1)
end

@test solve(readlines("data/day06_test.txt"); part1=true) == 6
@test solve(readlines("data/day06_test2.txt"); part1=true) == 25

lines = readlines("data/day06.txt")
println(solve(lines; part1=true))
# println(solve(lines))

# @profview @btime solve($lines; part1=true)
# @profview @btime solve($lines)
