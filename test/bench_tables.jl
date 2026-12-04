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

# Synthetic: day 01 part 1 is won by an AI file, two AI files beat the human on
# day 01 part 1, day 05 has no human runs, and day 06 has a tie and a faster AI.
const VERSIONS = Dict{String,Any}(
    "ai/day01_v1.jl" => Dict("part1" => Dict("time_ns" => 1_000.0, "bytes" => 512.0),
                             "part2" => Dict("time_ns" => 3_000.0, "bytes" => 768.0)),
    "ai/day01_v2.jl" => Dict("part1" => Dict("time_ns" => 900.0, "bytes" => 256.0),
                             "part2" => Dict("time_ns" => 4_000.0, "bytes" => 1_024.0)),
    "src/day01_dense.jl" => Dict("part1" => Dict("time_ns" => 7_156.0, "bytes" => 24_000.0),
                                 "part2" => Dict("time_ns" => 9_000.0, "bytes" => 25_000.0)),
    "src/day01_sparse.jl" => Dict("part1" => Dict("time_ns" => 1_234.0, "bytes" => 1_024.0),
                                  "part2" => Dict("time_ns" => 2_345.0, "bytes" => 2_048.0)),
    "src/day11.jl" => Dict("part1" => Dict("time_ns" => 3_456.0, "bytes" => 4_096.0),
                           "part2" => Dict("time_ns" => 4_567.0, "bytes" => 8_192.0)),
    "ai/day05_v1.jl" => Dict("part1" => Dict("time_ns" => 100.0, "bytes" => 10.0),
                             "part2" => Dict("time_ns" => 200.0, "bytes" => 20.0)),
    "src/day06.jl" => Dict("part1" => Dict("time_ns" => 1_000.0, "bytes" => 100.0),
                           "part2" => Dict("time_ns" => 2_000.0, "bytes" => 200.0)),
    "ai/day06_v1.jl" => Dict("part1" => Dict("time_ns" => 500.0, "bytes" => 50.0),
                             "part2" => Dict("time_ns" => 2_500.0, "bytes" => 250.0)),
    "ai/day06_v2.jl" => Dict("part1" => Dict("time_ns" => 1_000.0, "bytes" => 60.0),
                             "part2" => Dict("time_ns" => 1_500.0, "bytes" => 260.0)),
)

const RESULTS = Dict{String,Any}("best" => BEST, "versions" => VERSIONS)

const PARTIAL_RESULTS = Dict{String,Any}("versions" => Dict{String,Any}(
    "src/day21.jl" => Dict("sha" => "abc", "part1" => Dict("time_ns" => 5_678.0, "bytes" => 12_288.0)),
))

# Each file contributes exactly two rows, Part 1 then Part 2; only the first row
# of a part group carries the (spanned) Part cell.
function row_for(table, file, part)
    rows = filter(l -> occursin("href=\"$file\"", l), split(table, "\n"))
    length(rows) == 2 || error("no rows for $file")
    part == "Part 1" ? rows[1] : rows[2]
end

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
    @test p1 isa ErrorException && occursin("Part 1", p1.msg)
    @test p2 isa ErrorException && occursin("Part 2", p2.msg)
    @test is_not_implemented(p1)
    @test is_not_implemented(p2)
    @test !is_not_implemented(boom)
end

@testset "table columns, grouping and rowspans" begin
    src = html_table(RESULTS, "src")
    lines = split(src, "\n")
    @test lines[1] == "<table>"
    @test lines[2] == "<tr><th>Day</th><th>Part</th><th>File</th><th>Time</th><th>Memory</th></tr>"
    @test lines[end] == "</table>"
    @test all(l -> !occursin("ai/", l), lines)
    @test all(l -> !occursin("<code>src/", l), lines)
    @test occursin("<a href=\"src/day01_sparse.jl\"><code>day01_sparse.jl</code></a>", src)
    # 4 files x 2 parts + the Total row.
    @test count(l -> startswith(l, "<tr>") && !occursin("<th>", l), lines) == 9
    # Day 01 has two files: 4 rows for the day, 2 per part.
    @test count(l -> occursin("rowspan=\"4\"", l), lines) == 1
    @test count(l -> occursin("rowspan=\"2\"", l), lines) == 4
    @test occursin("<td rowspan=\"4\" style=\"background:#fff\">01</td>", src)
    @test occursin("<td rowspan=\"2\" style=\"background:#fff\">11</td>", src)
    @test occursin("<td rowspan=\"2\" style=\"background:#fff\">06</td>", src)
    @test occursin("<td rowspan=\"2\" style=\"background:#e7f1ff\">Part 1</td>", src)
    @test occursin("<td rowspan=\"2\" style=\"background:#ffe3e3\">Part 2</td>", src)
    @test occursin("<td style=\"background:#ffe3e3\">Part 2</td>", src)

    ai = html_table(RESULTS, "ai")
    ai_lines = split(ai, "\n")
    @test ai_lines[2] == lines[2]
    @test all(l -> !occursin("src/", l), ai_lines)
    @test !occursin("Total", ai)
end

@testset "human bolding ignores AI results" begin
    src = html_table(RESULTS, "src")
    @test src == html_table(Dict("versions" => VERSIONS), "src")

    # Day 01 part 1 is won by an AI file in `best`; the human row is still bold.
    row = row_for(src, "src/day01_sparse.jl", "Part 1")
    @test count("<strong>", row) == 3
    @test occursin("<strong><a href=\"src/day01_sparse.jl\"><code>day01_sparse.jl</code></a></strong>", row)
    @test occursin("<strong>$(BenchmarkTools.prettytime(1_234.0))</strong>", row)
    @test occursin("<strong>$(Base.format_bytes(1_024))</strong>", row)
    @test count("<strong>", row_for(src, "src/day01_sparse.jl", "Part 2")) == 3
    for part in ("Part 1", "Part 2")
        @test count("<strong>", row_for(src, "src/day01_dense.jl", part)) == 0
    end
    for file in ("src/day11.jl", "src/day06.jl"), part in ("Part 1", "Part 2")
        @test count("<strong>", row_for(src, file, part)) == 3
    end

    total = only(filter(l -> occursin("<strong>Total</strong>", l), split(src, "\n")))
    @test occursin(BenchmarkTools.prettytime(14_602.0), total)
    @test occursin(Base.format_bytes(15_660), total)
end

@testset "AI bolding compares against the best human run" begin
    ai = html_table(RESULTS, "ai")
    @test ai == html_table(Dict("versions" => VERSIONS), "ai")

    # Two AI runs beat the human on day 01 part 1; both get bold, not just the fastest.
    @test count("<strong>", row_for(ai, "ai/day01_v1.jl", "Part 1")) == 3
    @test count("<strong>", row_for(ai, "ai/day01_v2.jl", "Part 1")) == 3
    @test count("<strong>", row_for(ai, "ai/day01_v1.jl", "Part 2")) == 0
    @test count("<strong>", row_for(ai, "ai/day01_v2.jl", "Part 2")) == 0
    # No human result for day 05: nothing is bold.
    @test count("<strong>", row_for(ai, "ai/day05_v1.jl", "Part 1")) == 0
    @test count("<strong>", row_for(ai, "ai/day05_v1.jl", "Part 2")) == 0
    # Strictly faster only: 500 < 1000 is bold, 1000 == 1000 is not.
    @test count("<strong>", row_for(ai, "ai/day06_v1.jl", "Part 1")) == 3
    @test count("<strong>", row_for(ai, "ai/day06_v2.jl", "Part 1")) == 0
    @test count("<strong>", row_for(ai, "ai/day06_v1.jl", "Part 2")) == 0
    fast = row_for(ai, "ai/day06_v2.jl", "Part 2")
    @test count("<strong>", fast) == 3
    @test occursin("<strong>$(BenchmarkTools.prettytime(1_500.0))</strong>", fast)
    @test occursin("<strong>$(Base.format_bytes(260))</strong>", fast)
end

@testset "partial version tables" begin
    lines = split(html_table(PARTIAL_RESULTS, "src"), "\n")
    i = findfirst(l -> occursin("href=\"src/day21.jl\"", l), lines)
    missing_row = lines[i + 1]
    @test occursin("style=\"background:#eef0f2\"", missing_row)
    @test occursin(">Part 2</td>", missing_row)
    @test occursin("— not implemented", missing_row)
    @test !occursin("<strong>", missing_row)
    total = only(filter(l -> occursin("<strong>Total</strong>", l), lines))
    @test occursin(BenchmarkTools.prettytime(5_678.0), total)
    @test occursin(Base.format_bytes(12_288), total)

    empty = html_table(Dict{String,Any}(), "src")
    @test occursin("<td colspan=\"5\">No benchmarks yet</td>", empty)

    daybest = deepcopy(BEST["01"])
    record!(daybest, "ai/day01_partial.jl",
            Dict("sha" => "abc", "part1" => Dict("time_ns" => 10.0, "bytes" => 32.0)))
    @test daybest["part1"]["version"] == "ai/day01_partial.jl"
    @test daybest["part1"]["time_ns"] == 10.0
    @test daybest["part2"] == BEST["01"]["part2"]
end
