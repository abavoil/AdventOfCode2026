# Helpers useful across multiple days.
# Include with `include("utils.jl")` from a solution in src/.

"""Parse an integer from bytes/codeunits: `parse_int(UInt8, codeunits("123")) == 0x7b`."""
function parse_int(::Type{T}, bytes; base::T=T(10)) where {T}
    n = zero(T)
    for byte in bytes
        n = base * n + byte - UInt8('0')
    end
    return n
end
parse_int(bytes) = parse_int(Int, bytes)

"Center `s` in a field of `len` characters; return it unchanged if already long enough."
function cpad(s::AbstractString, len::Integer)
    pad = len - length(s)
    pad <= 0 && return String(s)
    left = div(pad, 2)
    return ' '^left * s * ' '^(pad - left)
end

"""
    arr2str(arr, f=identity)

Compact grid printing. `Bool` grids become `#`/`.`, numeric grids use `#` for
large values (the usual puzzle "infinity" marker) and `.` for zero, and tuples
of all zeros become `.`.
"""
function arr2str(arr, f=identity)
    strs = map(string ∘ f, arr)
    width = maximum(length, strs)
    map!(s -> cpad(s, width), strs)
    return join((join(row) for row in eachrow(strs)), "\n")
end
arr2str(arr::AbstractArray{<:Tuple}) = arr2str(arr, x -> all(iszero, x) ? "." : string(x))
arr2str(arr::AbstractArray{<:Number}) =
    arr2str(arr, x -> x >= typemax(typeof(x)) ÷ 3 ? "#" : (iszero(x) ? "." : string(x)))
arr2str(arr::AbstractArray{Bool}) = arr2str(arr, x -> x ? "#" : ".")

"Next integer with the same number of set bits (Gosper's hack)."
function gospers_hack(n::Integer)
    c = n & -n
    r = n + c
    return (((r ⊻ n) >> 2) ÷ c) | r
end

"""
    throw_not_implemented(part1::Bool)

Signal an unimplemented part from a one-part solution: a part-1-only file calls
`part1 || throw_not_implemented(part1)`, a part-2-only file calls
`part1 && throw_not_implemented(part1)`.
"""
throw_not_implemented(part1::Bool) = error("Part $(part1 ? 1 : 2) not implemented.")
