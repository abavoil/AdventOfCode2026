using Test

include("utils.jl")

const ROOT = normpath(@__DIR__, "..")

@testset "day solutions" begin
    for dir in ("src", "ai")
        isdir(joinpath(ROOT, dir)) || continue
        for file in sort(readdir(joinpath(ROOT, dir)))
            file == "day01DAVID.jl" && continue  # different API; never benchmarked
            m = match(r"^day(\d{2})(?:_.*)?\.jl$", file)
            m === nothing && continue
            day = m[1]
            all(isfile, (joinpath(ROOT, "data", "day$(day)_test.txt"),
                         joinpath(ROOT, "data", "day$(day).txt"))) || continue
            @testset "$dir/$file" begin
                mod = Module()
                # A bare Module has no `include`; solutions use it to load the helpers.
                Core.eval(mod, :(include(path::AbstractString) = Base.include($mod, path)))
                Base.include(mod, joinpath(ROOT, dir, file))
            end
        end
    end
end
