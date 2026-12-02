using Test

include(joinpath(@__DIR__, "..", "src", "utils.jl"))
include(joinpath(@__DIR__, "..", "bench", "update_benchmarks.jl"))

const BEST = Dict{String,Any}(
    "01" => Dict{String,Any}(
        "part1" => Dict("time_ns" => 1_000.0, "bytes" => 512.0, "version" => "ai/day01_v1.jl"),
        "part2" => Dict("time_ns" => 2_345.0, "bytes" => 2_048.0, "version" => "src/day01_sparse.jl"),
    ),
    "11" => Dict{String,Any}(
        "part1" => Dict("time_ns" => 3_456.0, "bytes" => 4_096.0, "version" => "src/day11.jl"),
        "part2" => Dict("time_ns" => 4_567.0, "bytes" => 8_192.0, "version" => "src/day11.jl"),
    ),
)

const VERSIONS = Dict{String,Any}(
    "ai/day01_v1.jl" => Dict("part1" => Dict("time_ns" => 1_000.0, "bytes" => 512.0),
                             "part2" => Dict("time_ns" => 3_000.0, "bytes" => 768.0)),
    "src/day01_sparse.jl" => Dict("part1" => Dict("time_ns" => 1_234.0, "bytes" => 1_024.0),
                                  "part2" => Dict("time_ns" => 2_345.0, "bytes" => 2_048.0)),
    "src/day11.jl" => Dict("part1" => Dict("time_ns" => 3_456.0, "bytes" => 4_096.0),
                           "part2" => Dict("time_ns" => 4_567.0, "bytes" => 8_192.0)),
)

const RESULTS = Dict{String,Any}("best" => BEST, "versions" => VERSIONS)

const PARTIAL_BEST = Dict{String,Any}(
    "21" => Dict{String,Any}(
        "part1" => Dict("time_ns" => 5_678.0, "bytes" => 12_288.0, "version" => "src/day21.jl"),
    ),
)
const PARTIAL_VERSIONS = Dict{String,Any}(
    "src/day21.jl" => Dict("sha" => "abc", "part1" => Dict("time_ns" => 5_678.0, "bytes" => 12_288.0)),
)
const PARTIAL_RESULTS = Dict{String,Any}("best" => PARTIAL_BEST, "versions" => PARTIAL_VERSIONS)

@testset "one-part sentinel" begin
    p1 = try
        throw_not_implemented(true)
    catch e
        e
    end
    p2 = try
        throw_not_implemented(false)
    catch e
        e
    end
    boom = try
        error("boom")
    catch e
        e
    end
    @test p1 isa ErrorException && occursin("part 1", p1.msg)
    @test p2 isa ErrorException && occursin("part 2", p2.msg)
    @test is_not_implemented(p1)
    @test is_not_implemented(p2)
    @test !is_not_implemented(boom)
end

@testset "best runs table" begin
    lines = split(best_runs_table(RESULTS), "\n")
    @test lines[1] == "| Day-part | Time | Memory | File |"
    @test lines[2] == "|:---|:---|:---|:---|"

    for (day, parts) in BEST
        for (i, part) in enumerate(("part1", "part2"))
            b = parts[part]
            cell = "$day-$i"
            rows = filter(l -> occursin("| $cell |", l), lines)
            @test length(rows) == 1
            isempty(rows) && continue
            row = rows[1]
            @test occursin(BenchmarkTools.prettytime(b["time_ns"]), row)
            @test occursin(Base.format_bytes(round(Int, b["bytes"])), row)
            @test occursin(b["version"], row)
            @test length(split(row, "|")) == 6
        end
    end

    total_time = sum(b["time_ns"] for parts in values(BEST) for b in values(parts))
    total_bytes = sum(b["bytes"] for parts in values(BEST) for b in values(parts))
    total_rows = filter(l -> occursin("**Total**", l), lines)
    @test length(total_rows) == 1
    if !isempty(total_rows)
        @test occursin(BenchmarkTools.prettytime(total_time), total_rows[1])
        @test occursin(Base.format_bytes(round(Int, total_bytes)), total_rows[1])
    end
end

@testset "html tables" begin
    src = html_table(RESULTS, "src")
    lines = split(src, "\n")
    @test lines[1] == "<table>"
    @test lines[2] == "<tr><th>File</th><th>Part</th><th>Time</th><th>Memory</th></tr>"
    @test lines[end] == "</table>"
    @test all(l -> !occursin("ai/", l), lines)
    @test occursin("<a href=\"src/day01_sparse.jl\"><code>src/day01_sparse.jl</code></a>", src)
    @test count(l -> occursin("rowspan=\"2\"", l), lines) == 2
    @test !occursin("<strong>Part", src)

    # The two rows of a file: the first carries the file cell, the second does not.
    rows_for(table, file) = begin
        ls = split(table, "\n")
        i = findfirst(l -> occursin("href=\"$file\"", l), ls)
        (ls[i], ls[i + 1])
    end

    p1, p2 = rows_for(src, "src/day01_sparse.jl")
    @test occursin("rowspan=\"2\"", p1) && occursin("background:#fff", p1)
    @test !occursin("rowspan", p2)
    @test occursin("style=\"background:#e7f1ff\"", p1)
    @test occursin("style=\"background:#ffe3e3\"", p2)
    @test occursin(">Part 1</td>", p1) && occursin(">Part 2</td>", p2)
    @test !occursin("<strong>", p1)  # day 01 part 1 is won by the AI file
    @test count("<strong>", p2) == 2  # winning time and memory only
    @test occursin(BenchmarkTools.prettytime(2_345.0), p2)
    @test occursin(Base.format_bytes(2_048), p2)

    d1, d2 = rows_for(src, "src/day11.jl")
    @test count("<strong>", d1) == 2 && count("<strong>", d2) == 2

    ai = html_table(RESULTS, "ai")
    @test all(l -> !occursin("src/", l), split(ai, "\n"))
    @test !occursin("<strong>Part", ai)
    a1, a2 = rows_for(ai, "ai/day01_v1.jl")
    @test count("<strong>", a1) == 2  # different file wins part 1
    @test !occursin("<strong>", a2)

    empty = html_table(Dict{String,Any}(), "src")
    @test occursin("<td colspan=\"4\">No benchmarks yet</td>", empty)
end

@testset "partial version tables" begin
    partial_lines = split(html_table(PARTIAL_RESULTS, "src"), "\n")
    i = findfirst(l -> occursin("href=\"src/day21.jl\"", l), partial_lines)
    missing_row = partial_lines[i + 1]
    @test occursin("style=\"background:#eef0f2\"", missing_row)
    @test occursin("— not implemented", missing_row)
    @test !occursin("<strong>", missing_row)

    lines = split(best_runs_table(PARTIAL_RESULTS), "\n")
    @test length(filter(l -> occursin("| 21-1 |", l), lines)) == 1
    @test isempty(filter(l -> occursin("| 21-2 |", l), lines))

    daybest = deepcopy(BEST["01"])
    record!(daybest, "ai/day01_partial.jl",
            Dict("sha" => "abc", "part1" => Dict("time_ns" => 10.0, "bytes" => 32.0)))
    @test daybest["part1"]["version"] == "ai/day01_partial.jl"
    @test daybest["part1"]["time_ns"] == 10.0
    @test daybest["part2"] == BEST["01"]["part2"]
end
