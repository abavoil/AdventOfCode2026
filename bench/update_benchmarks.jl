# Discovers `dayNN[_anything].jl` in src/ and ai/, benchmarks `solve(lines; part1=...)`
# with @btime, keeps the best time/memory/allocations per day and part, and regenerates the README tables.
# Adapted from AdventOfCode2025/update_benchmarks.jl: SHA256 caching avoids
# re-benchmarking unchanged files; best results are persisted in results.toml so
# they survive source changes, and the memory cell comes from the winning run.
#
# Julia 1.12+ note: fetch `solve` with Core.eval into a fresh module, then define
# the @btime driver in Main at that world age. One invokelatest enters the driver
# outside the timed expression, so `solve` itself is measured without boxing.

using BenchmarkTools
using TOML
using SHA

const ROOT = normpath(@__DIR__, "..")
const DATA_DIR = joinpath(ROOT, "data")
const README_FILE = joinpath(ROOT, "README.md")
const RESULTS_FILE = joinpath(@__DIR__, "results.toml")

const DAY_RE = r"^day(\d{2})(?:_.*)?\.jl$"
const EXCLUDED_DAYS = Set(["00"])  # day00.jl is the kept example, not a puzzle
const SRC_TABLE_OPEN = "<!-- SRC_TABLE_START -->"
const SRC_TABLE_CLOSE = "<!-- SRC_TABLE_END -->"
const AI_TABLE_OPEN = "<!-- AI_TABLE_START -->"
const AI_TABLE_CLOSE = "<!-- AI_TABLE_END -->"

const TIME_MULT = Dict("ns" => 1.0, "μs" => 1e3, "µs" => 1e3, "ms" => 1e6, "s" => 1e9)
const MEM_MULT = Dict("bytes" => 1.0, "KiB" => 1024.0, "MiB" => 1024.0^2, "GiB" => 1024.0^3)
const BTIME_RE = r"([\d.]+)\s*(ns|μs|µs|ms|s)\s+\((\d+)\s+allocations?:\s*([\d.]+)\s*(bytes|KiB|MiB|GiB)\)"

sha256_file(path) = bytes2hex(open(sha256, path))

"Version keys are repo-relative paths so src/ and ai/ versions cannot collide."
function target_files()
    files = String[]
    for dir in ("src", "ai")
        isdir(joinpath(ROOT, dir)) || continue
        for f in readdir(joinpath(ROOT, dir))
            m = match(DAY_RE, f)
            (m !== nothing && !(m[1] in EXCLUDED_DAYS)) || continue
            push!(files, "$dir/$f")
        end
    end
    return sort(files)
end

function parse_btime(text)
    m = match(BTIME_RE, text)
    m === nothing && return (Inf, Inf, Inf)
    return (parse(Float64, m[1]) * TIME_MULT[m[2]],
            parse(Float64, m[4]) * MEM_MULT[m[5]], parse(Int, m[3]))
end

"Run one @btime and return (time_ns, bytes, allocations) parsed from its single output line."
function measure(f, lines, part1::Bool)
    # Define the driver after the solution module is loaded: its world age then
    # sees solve's method, so the timed call itself needs no invokelatest boxing.
    # It lives in Main so @btime is BenchmarkTools', not the module's println shim.
    driver = Core.eval(Main, Meta.parse("""
        function driver_a(f, lines, part1::Bool)
            if part1
                @btime \$f(\$lines; part1=true)
            else
                @btime \$f(\$lines; part1=false)
            end
        end
    """))
    pipe = Pipe()
    redirect_stdout(pipe) do
        # One world-age entry, outside the timed expression.
        Base.invokelatest(driver, f, lines, part1)
    end
    close(pipe.in)
    return parse_btime(read(pipe.out, String))
end

"True for the sentinel thrown by `throw_not_implemented`."
is_not_implemented(e) = e isa ErrorException && occursin("not implemented", e.msg)

"Cached results need an allocation count for every recorded part, or they are stale."
function has_allocs(record)
    parts = [p for p in ("part1", "part2") if haskey(record, p)]
    return !isempty(parts) && all(p -> haskey(record[p], "allocs"), parts)
end

function bench_file(file)
    day = day_of(file)
    isnothing(day) && return nothing
    datafile = joinpath(DATA_DIR, "day$(day).txt")
    isfile(datafile) || return nothing

    lines = readlines(datafile)
    mod = Module()
    Core.eval(mod, :(println(args...) = nothing))
    # A bare Module has no `include`; solutions use it to load src/utils.jl.
    Core.eval(mod, :(include(path::AbstractString) = Base.include($mod, path)))
    solve_fn = nothing
    try
        Base.include(mod, joinpath(ROOT, file))
        solve_fn = Core.eval(mod, :solve)
    catch e
        is_not_implemented(e) || @warn "Could not benchmark $file" exception = e
        return nothing
    end

    parts = Dict{String,Any}()
    for (part, part1) in (("part1", true), ("part2", false))
        try
            t, b, a = measure(solve_fn, lines, part1)
            all(isfinite, (t, b, a)) || continue
            parts[part] = Dict("time_ns" => t, "bytes" => b, "allocs" => a)
        catch e
            is_not_implemented(e) || @warn "Could not benchmark $file ($part)" exception = e
        end
    end
    return isempty(parts) ? nothing : parts
end

load_results() = isfile(RESULTS_FILE) ? TOML.parsefile(RESULTS_FILE) : Dict{String,Any}()

save_results(results) = open(RESULTS_FILE, "w") do io
    TOML.print(io, results; sorted=true)
end

function record!(daybest, file, record)
    for part in ("part1", "part2")
        haskey(record, part) || continue
        cand = record[part]
        if haskey(daybest, part) && daybest[part]["time_ns"] <= cand["time_ns"]
            continue
        end
        daybest[part] = Dict("time_ns" => cand["time_ns"], "bytes" => cand["bytes"],
                             "allocs" => cand["allocs"], "version" => file)
    end
end

# Decimal units for bytes, k/M/G for counts; values below 1000 stay integers,
# scaled values are rounded to one decimal place.
format_memory(bytes) = bytes < 1000 ? "$(round(Int, bytes)) B" :
                       bytes < 1000^2 ? "$(round(bytes / 1000; digits=1)) kB" :
                       bytes < 1000^3 ? "$(round(bytes / 1000^2; digits=1)) MB" :
                                        "$(round(bytes / 1000^3; digits=1)) GB"
format_allocs(n) = n < 1000 ? string(n) :
                   n < 1000^2 ? "$(round(n / 1000; digits=1))k" :
                   n < 1000^3 ? "$(round(n / 1000^2; digits=1))M" :
                                "$(round(n / 1000^3; digits=1))G"

format_value(::Val{:time}, best) = BenchmarkTools.prettytime(best["time_ns"])
format_value(::Val{:memory}, best) = "$(format_memory(best["bytes"])) ($(format_allocs(best["allocs"])))"

day_of(file) = (m = match(DAY_RE, basename(file))) === nothing ? nothing : m[1]
bold_cell(cell, bold) = bold ? "<strong>$cell</strong>" : cell

const PART_STYLE = Dict("part1" => "background:#e7f1ff", "part2" => "background:#ffe3e3",
                        "missing" => "background:#eef0f2")

"Fastest `src/` run of a day-part as `(file, record)`, or `nothing`."
function best_human_run(results, day, part)
    winner = nothing
    for (file, record) in get(results, "versions", Dict())
        (startswith(file, "src/") && day_of(file) == day && haskey(record, part)) || continue
        b = record[part]
        if winner === nothing || b["time_ns"] < winner[2]["time_ns"]
            winner = (file, b)
        end
    end
    return winner
end

"Sums the fastest human time, memory and allocation count over every day-part."
function human_total(results)
    versions = get(results, "versions", Dict())
    days = sort(unique(day_of(f) for f in keys(versions) if startswith(f, "src/") && day_of(f) !== nothing))
    total_time, total_bytes, total_allocs = 0.0, 0.0, 0
    for day in days, part in ("part1", "part2")
        w = best_human_run(results, day, part)
        w === nothing && continue
        total_time += w[2]["time_ns"]
        total_bytes += w[2]["bytes"]
        total_allocs += w[2]["allocs"]
    end
    return (total_time, total_bytes, total_allocs)
end

rowspan_attr(n) = n > 1 ? " rowspan=\"$n\"" : ""

"One HTML table for `dir`'s versions; columns Day | Part | File | Time | Memory (allocations)."
function html_table(results, dir)
    versions = get(results, "versions", Dict())
    out = ["<table>", "<tr><th>Day</th><th>Part</th><th>File</th><th>Time</th><th>Memory (allocations)</th></tr>"]
    files = sort(filter(f -> startswith(f, "$dir/"), collect(keys(versions))))
    isempty(files) && push!(out, "<tr><td colspan=\"5\">No benchmarks yet</td></tr>")
    for day in sort(unique(day_of(f) for f in files if day_of(f) !== nothing))
        dayfiles = filter(f -> day_of(f) == day, files)
        day_first = true
        for (i, part) in enumerate(("part1", "part2"))
            label = "Part $i"
            part_style = any(f -> haskey(versions[f], part), dayfiles) ? PART_STYLE[part] : PART_STYLE["missing"]
            part_first = true
            for file in dayfiles
                b = get(versions[file], part, nothing)
                if b === nothing
                    style = PART_STYLE["missing"]
                    time_cell = memory_cell = "<td style=\"$style\">— not implemented</td>"
                    is_best = false
                else
                    style = PART_STYLE[part]
                    human = best_human_run(results, day, part)
                    is_best = if dir == "src"
                        human !== nothing && human[1] == file
                    else
                        # No human run to compare against also counts as a win.
                        human === nothing || b["time_ns"] < human[2]["time_ns"]
                    end
                    time_cell = "<td style=\"$style\">$(bold_cell(format_value(Val(:time), b), is_best))</td>"
                    memory_cell = "<td style=\"$style\">$(bold_cell(format_value(Val(:memory), b), is_best))</td>"
                end
                day_cell = day_first ? "<td$(rowspan_attr(2 * length(dayfiles))) style=\"background:#fff\">$day</td>" : ""
                part_cell = part_first ? "<td$(rowspan_attr(length(dayfiles))) style=\"$part_style\">$label</td>" : ""
                link = "<a href=\"$file\"><code>$(basename(file))</code></a>"
                push!(out, "<tr>$day_cell$part_cell<td style=\"background:#fff\">$(bold_cell(link, is_best))</td>$time_cell$memory_cell</tr>")
                day_first, part_first = false, false
            end
        end
    end
    if dir == "src" && !isempty(files)
        total_time, total_bytes, total_allocs = human_total(results)
        push!(out, "<tr><td colspan=\"3\" style=\"background:#fff\"><strong>Total</strong></td>" *
                   "<td style=\"background:#fff\">$(BenchmarkTools.prettytime(total_time))</td>" *
                   "<td style=\"background:#fff\">$(format_memory(total_bytes)) ($(format_allocs(total_allocs)))</td></tr>")
    end
    push!(out, "</table>")
    return join(out, "\n")
end

function replace_block(content, open_marker, close_marker, body)
    pattern = Regex("(?s)($open_marker).*?($close_marker)")
    if occursin(pattern, content)
        return replace(content, pattern => "$(open_marker)\n$(body)\n$(close_marker)")
    end
    return content * "\n\n$(open_marker)\n$(body)\n$(close_marker)\n"
end

function main()
    results = load_results()
    if !("--readme" in ARGS)
        versions = get(results, "versions", Dict{String,Any}())
        files = target_files()
        for file in files
            sha = sha256_file(joinpath(ROOT, file))
            cached = get(versions, file, nothing)
            if !("--force" in ARGS) && cached !== nothing && get(cached, "sha", "") == sha && has_allocs(cached)
                println("[skip] $file (unchanged)")
                continue
            end
            print("[bench] $file ... ")
            r = bench_file(file)
            if r === nothing
                # A failed re-measure leaves no usable record (no allocation count).
                delete!(versions, file)
                println("FAILED")
                continue
            end
            record = Dict{String,Any}("sha" => sha)
            labels = String[]
            for part in ("part1", "part2")
                haskey(r, part) || continue
                record[part] = r[part]
                push!(labels, "$part=$(BenchmarkTools.prettytime(r[part]["time_ns"]))")
            end
            println(join(labels, ", "))
            versions[file] = record
        end
        for file in collect(keys(versions))
            file in files || delete!(versions, file)
        end
        results["versions"] = versions

        best = get(results, "best", Dict{String,Any}())
        for day in EXCLUDED_DAYS
            delete!(best, day)
        end
        for file in files
            haskey(versions, file) || continue
            day = day_of(file)
            isnothing(day) && continue
            haskey(best, day) || (best[day] = Dict{String,Any}())
            record!(best[day], file, versions[file])
        end
        results["best"] = best
        save_results(results)
    end

    content = isfile(README_FILE) ? read(README_FILE, String) : ""
    content = replace_block(content, SRC_TABLE_OPEN, SRC_TABLE_CLOSE, html_table(results, "src"))
    content = replace_block(content, AI_TABLE_OPEN, AI_TABLE_CLOSE, html_table(results, "ai"))
    write(README_FILE, content)
    println("README.md updated.")
end

abspath(PROGRAM_FILE) == abspath(@__FILE__) && main()
