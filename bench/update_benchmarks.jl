# Discovers `dayNN[_anything].jl` in src/ and ai/, benchmarks `solve(lines; part1=...)`
# with @btime, keeps the best time/memory per day and part, and regenerates the README tables.
# Adapted from AdventOfCode2025/update_benchmarks.jl: SHA256 caching avoids
# re-benchmarking unchanged files; best results are persisted in results.toml so
# they survive source changes, and the memory cell comes from the winning run.
#
# Julia 1.12+ note: fetch `solve` with Core.eval and call it through
# Base.invokelatest, otherwise the module's world age hides the new method.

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
const BEST_OPEN = "<!-- BEST_START -->"
const BEST_CLOSE = "<!-- BEST_END -->"

const TIME_MULT = Dict("ns" => 1.0, "μs" => 1e3, "µs" => 1e3, "ms" => 1e6, "s" => 1e9)
const MEM_MULT = Dict("bytes" => 1.0, "KiB" => 1024.0, "MiB" => 1024.0^2, "GiB" => 1024.0^3)
const BTIME_RE = r"([\d.]+)\s*(ns|μs|µs|ms|s)\s+\(\d+\s+allocations?:\s*([\d.]+)\s*(bytes|KiB|MiB|GiB)\)"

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
    m === nothing && return (Inf, Inf)
    return (parse(Float64, m[1]) * TIME_MULT[m[2]], parse(Float64, m[3]) * MEM_MULT[m[4]])
end

"Run one @btime and return (time_ns, bytes) parsed from its single output line."
function measure(f, lines, part1::Bool)
    pipe = Pipe()
    redirect_stdout(pipe) do
        if part1
            @btime Base.invokelatest($f, $lines; part1=true)
        else
            @btime Base.invokelatest($f, $lines; part1=false)
        end
    end
    close(pipe.in)
    return parse_btime(read(pipe.out, String))
end

"True for the sentinel thrown by `throw_not_implemented`."
is_not_implemented(e) = e isa ErrorException && occursin("not implemented", e.msg)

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
            t, b = measure(solve_fn, lines, part1)
            all(isfinite, (t, b)) || continue
            parts[part] = Dict("time_ns" => t, "bytes" => b)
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
        daybest[part] = Dict("time_ns" => cand["time_ns"], "bytes" => cand["bytes"], "version" => file)
    end
end

format_value(::Val{:time}, best) = BenchmarkTools.prettytime(best["time_ns"])
format_value(::Val{:memory}, best) = Base.format_bytes(round(Int, best["bytes"]))

day_of(file) = (m = match(DAY_RE, basename(file))) === nothing ? nothing : m[1]
bold_cell(cell, bold) = bold ? "<strong>$cell</strong>" : cell

const PART_STYLE = Dict("part1" => "background:#e7f1ff", "part2" => "background:#ffe3e3",
                        "missing" => "background:#eef0f2")

"One HTML table for `dir`'s versions; bold marks the best measured run of each day-part."
function html_table(results, dir)
    versions = get(results, "versions", Dict())
    best = get(results, "best", Dict())
    out = ["<table>", "<tr><th>File</th><th>Part</th><th>Time</th><th>Memory</th></tr>"]
    files = sort(filter(f -> startswith(f, "$dir/"), collect(keys(versions))))
    isempty(files) && push!(out, "<tr><td colspan=\"4\">No benchmarks yet</td></tr>")
    for file in files
        day, record = day_of(file), versions[file]
        link = "<a href=\"$file\"><code>$file</code></a>"
        first = true
        for (i, part) in enumerate(("part1", "part2"))
            label = "Part $i"
            b = get(record, part, nothing)
            if b === nothing
                style = PART_STYLE["missing"]
                time_cell = memory_cell = "<td style=\"$style\">— not implemented</td>"
            else
                style = PART_STYLE[part]
                winner = get(get(best, day, Dict()), part, Dict())
                is_best = get(winner, "version", nothing) == file
                time_cell = "<td style=\"$style\">$(bold_cell(format_value(Val(:time), b), is_best))</td>"
                memory_cell = "<td style=\"$style\">$(bold_cell(format_value(Val(:memory), b), is_best))</td>"
            end
            file_cell = first ? "<td rowspan=\"2\" style=\"background:#fff\">$link</td>" : ""
            push!(out, "<tr>$file_cell<td style=\"$style\">$label</td>$time_cell$memory_cell</tr>")
            first = false
        end
    end
    push!(out, "</table>")
    return join(out, "\n")
end

"Old results stored bare filenames; resolve them to the folder that still has the file."
function version_link(version)
    isempty(version) && return "—"
    path = if isfile(joinpath(ROOT, version))
        version
    elseif isfile(joinpath(ROOT, "src", version))
        "src/$version"
    elseif isfile(joinpath(ROOT, "ai", version))
        "ai/$version"
    else
        version
    end
    return "[`$version`]($path)"
end

"Only the fastest run of each day and part, with allocations from that same run."
function best_runs_table(results)
    out = ["| Day-part | Time | Memory | File |", "|:---|:---|:---|:---|"]
    best = get(results, "best", Dict())
    isempty(best) && return join([out..., "| _No benchmarks yet_ | — | — | — |"], "\n")
    total_time, total_bytes = 0.0, 0.0
    for day in sort(collect(keys(best)))
        for (i, part) in enumerate(("part1", "part2"))
            b = get(best[day], part, nothing)
            b === nothing && continue
            link = version_link(get(b, "version", ""))
            push!(out, "| $day-$i | $(BenchmarkTools.prettytime(b["time_ns"])) | " *
                        "$(Base.format_bytes(round(Int, b["bytes"]))) | $link |")
            total_time += b["time_ns"]
            total_bytes += b["bytes"]
        end
    end
    push!(out, "| **Total** | $(BenchmarkTools.prettytime(total_time)) | " *
                "$(Base.format_bytes(round(Int, total_bytes))) | — |")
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
            if cached !== nothing && get(cached, "sha", "") == sha &&
               (haskey(cached, "part1") || haskey(cached, "part2"))
                println("[skip] $file (unchanged)")
                continue
            end
            print("[bench] $file ... ")
            r = bench_file(file)
            if r === nothing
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
    content = replace_block(content, BEST_OPEN, BEST_CLOSE, best_runs_table(results))
    write(README_FILE, content)
    println("README.md updated.")
end

abspath(PROGRAM_FILE) == abspath(@__FILE__) && main()
