using Test

include("../src/utils.jl")

@testset "utils" begin
    @test parse_int(UInt8, codeunits("123")) == 0x7b
    @test parse_int(codeunits("42")) == 42
    @test cpad("ab", 6) == "  ab  "
    @test arr2str([true false; false true]) == "#.\n.#"
    @test arr2str([1 2; 3 4]) == "12\n34"
    @test arr2str([0 typemax(Int); typemax(Int) 0]) == ".#\n#."
    @test gospers_hack(1) == 2
    @test gospers_hack(2) == 4
    @test gospers_hack(4) == 8
end
