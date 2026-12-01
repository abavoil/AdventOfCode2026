# Shared helpers live in src/utils.jl; this shim lets ai/ solutions `include("utils.jl")`.
include(joinpath(@__DIR__, "..", "src", "utils.jl"))
