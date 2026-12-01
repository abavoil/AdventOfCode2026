using Test

include("utils.jl")

const ROOT = normpath(@__DIR__, "..")

@testset "day solutions" begin
    for file in sort(readdir(joinpath(ROOT, "src")))
        m = match(r"^day(\d{2})(?:_.*)?\.jl$", file)
        m === nothing && continue
        day = m[1]
        all(isfile, (joinpath(ROOT, "data", "day$(day)_test.txt"),
                     joinpath(ROOT, "data", "day$(day).txt"))) || continue
        @testset "$file" begin
            mod = Module()
            # A bare Module has no `include`; solutions use it to load src/utils.jl.
            Core.eval(mod, :(include(path::AbstractString) = Base.include($mod, path)))
            Base.include(mod, joinpath(ROOT, "src", file))
        end
    end
end
