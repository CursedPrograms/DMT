# DMT: the maths and the colours, shared by the window (dmt.jl) and the command line (Main.jl).
#
# Every pixel is a point z on the complex plane; z -> z^2 + c over and over. Points that never leave the
# circle |z| <= 2 are the Julia set (the darkest colour). The rest are coloured by how fast they leave,
# smoothed so the colours blend instead of banding.

using Colors

const HEX = s -> parse(RGB{Float32}, s)

# Palettes: colour stops, dark to light. "cursed" is Cursed Entertainment's corporate colours
# (CursedPrograms/CORPORATE_IDENTITY.MD): shadow navy, the blues, the pink, white.
const PALETTES = [
    "cursed"      => ["#001725", "#004067", "#005184", "#007ab7", "#34A9E3", "#f088e9", "#ffffff"],
    "cursed pink" => ["#121217", "#005285", "#e0408a", "#ffffff"],
    "cursed neon" => ["#001725", "#34A9E3", "#f088e9", "#39ff6a", "#ffffff"],
    "hot"         => ["#0b0000", "#e60000", "#ffd200", "#ffffff"],
    "inferno"     => ["#000004", "#57106e", "#bc3754", "#f98e09", "#fcffa4"],
    "magma"       => ["#000004", "#51127c", "#b73779", "#fc8961", "#fcfdbf"],
    "viridis"     => ["#440154", "#3b528b", "#21918c", "#5ec962", "#fde725"],
    "bone"        => ["#000000", "#545474", "#a7c7c7", "#ffffff"],
]
const PALETTE_NAMES = first.(PALETTES)
palette_stops(name) = HEX.(Dict(PALETTES)[name])

# Famous values of c, by name
const PRESETS = [
    "Classic"       => -0.8 + 0.156im,
    "Dendrite"      => 0.0 + 1.0im,
    "Douady rabbit" => -0.123 + 0.745im,
    "San Marco"     => -0.75 + 0.0im,
    "Siegel disk"   => -0.391 - 0.587im,
    "Galaxies"      => 0.285 + 0.01im,
    "Seahorses"     => -0.4 + 0.6im,
    "Lightning"     => -0.7269 + 0.1889im,
    "Cursed spiral" => -0.7 + 0.27015im,
]

"A 1024-colour lookup table from the stops."
function lut(stops::Vector{RGB{Float32}}, n = 1024)
    m = length(stops) - 1
    return [begin
        t = (i - 1) / (n - 1) * m
        k = min(floor(Int, t), m - 1)
        f = Float32(t - k)
        RGB{Float32}((1 - f) * red(stops[k + 1]) + f * red(stops[k + 2]),
                     (1 - f) * green(stops[k + 1]) + f * green(stops[k + 2]),
                     (1 - f) * blue(stops[k + 1]) + f * blue(stops[k + 2]))
    end for i in 1:n]
end

"Smoothed escape count for one point; max_iter when it never leaves."
@inline function escape(z::ComplexF64, c::ComplexF64, max_iter::Int)
    n = 0
    while abs2(z) <= 4.0 && n < max_iter
        z = z * z + c
        n += 1
    end
    n == max_iter && return Float64(max_iter)
    return n + 1 - log2(log2(abs(z)))
end

"""
    escapes(w, h, c, center, zoom, max_iter) -> Matrix{Float64}

Escape values for a w x h view, as `[x, y]` with x left to right and y bottom to top (the way Makie
draws images). Zoom 1 shows x from -2 to 2 around the centre. Runs on every thread Julia was given.
"""
function escapes(w::Int, h::Int, c::ComplexF64, center::Tuple{Float64,Float64}, zoom::Float64, max_iter::Int)
    out = Matrix{Float64}(undef, w, h)
    half_w = 2 / zoom
    half_h = half_w * h / w
    x0, y0 = center[1] - half_w, center[2] - half_h
    dx, dy = 2half_w / max(w - 1, 1), 2half_h / max(h - 1, 1)
    Threads.@threads for j in 1:h
        y = y0 + (j - 1) * dy
        @inbounds for i in 1:w
            out[i, j] = escape(complex(x0 + (i - 1) * dx, y), c, max_iter)
        end
    end
    return out
end

"""
    colour(esc, max_iter, table; gamma = 0.5, cycles = 1) -> Matrix{RGB{Float32}}

Escape values to colours: the set takes the palette's darkest colour; the rest are spread over the
palette by how fast they left (`gamma` < 1 brings out the slow ones), going round it `cycles` times.
"""
function colour(esc::Matrix{Float64}, max_iter::Int, table::Vector{RGB{Float32}}; gamma = 0.5, cycles = 1.0)
    lo, hi = Inf, -Inf
    @inbounds for v in esc
        v < max_iter || continue
        lo = min(lo, v); hi = max(hi, v)
    end
    isfinite(lo) || ((lo, hi) = (0.0, 1.0))
    span = max(hi - lo, eps())
    n = length(table)
    img = similar(esc, RGB{Float32})
    Threads.@threads for k in eachindex(esc)
        @inbounds begin
            v = esc[k]
            if v >= max_iter
                img[k] = table[1]
            else
                t = clamp((v - lo) / span, 0.0, 1.0)^gamma * cycles
                t = cycles > 1 ? (isinteger(t) && t > 0 ? 1.0 : t - floor(t)) : min(t, 1.0)
                img[k] = table[1 + round(Int, t * (n - 1))]
            end
        end
    end
    return img
end

"The [x, y] picture as an image file's rows (top row first)."
to_rows(img) = reverse(permutedims(img), dims = 1)
