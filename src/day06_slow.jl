using Test

include("utils.jl")

lines = readlines("data/day06.txt")

# function insert_sorted(arr, x, unique=true)
#     pos = searchsorted(arr, x)
#     a, b = first(pos), last(pos)
# end

function solve(lines; part1=false)
    part1 || throw_not_implemented(part1)

    connections = Tuple{Int,Int}[]
    lights = Int[]
    max_light_id = 0
    for line in lines
        light1_s, lights2s = split(line, '-')
        light1 = parse(Int, light1_s)

        if !(light1 in lights)
            push!(lights, light1)
        end

        for light2_s in split(lights2s, ',')
            light2 = parse(Int, light2_s)
            max_light_id = max(max_light_id, light1, light2)

            if !(light2 in lights)
                push!(lights, light2)
            end
            push!(connections, (light1, light2))
        end
    end
    # sort!(connections)
    # @show max_light_id, length(lights)

    not_popped = falses(max_light_id)
    for light in lights
        not_popped[light] = true
    end
    zz = 1
    while zz < 44
        # @show zz, sum(not_popped)
        zz += 1
        # @show not_popped
        if sum(not_popped) == 1
            return findfirst(not_popped)
        end

        connections_inside = copy(connections)
        for light in lights
            l_connections = [c for c in connections if light in c]
            # println("$light $(length(l_connections) < 4)")
            if length(l_connections) < 4
                not_popped[light] = false
                for c in l_connections
                    i = findfirst(==(c), connections_inside)
                    isnothing(i) && continue
                    deleteat!(connections_inside, i)
                end
            end
            # @show connections_inside
        end
        connections = connections_inside
    end
    return 0
end

# @btime solve(lines)