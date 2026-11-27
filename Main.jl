# DMT on the command line: render a Julia set (z -> z^2 + c) to a PNG.
#
#   julia --project=. -t auto Main.jl                                  # the classic c = -0.8 + 0.156im
#   julia --project=. -t auto Main.jl --c=0.285+0.01im --palette=inferno --iter=300
#   julia --project=. -t auto Main.jl --zoom=4 --center=-0.2,0.1 --size=1200x900 --out=zoom.png
#
# Options: --c  --palette (cursed, cursed pink, ..., or any ColorSchemes name)  --zoom  --center=x,y
#          --iter (max iterations)  --gamma  --cycles  --size=WxH  --out (PNG file)

using PNGFiles
include("fractal.jl")

function options(args)
    o = Dict("c" => "-0.8+0.156im", "palette" => "cursed", "zoom" => "1", "center" => "0,0", "iter" => "200",
             "gamma" => "0.5", "cycles" => "1", "size" => "800x600", "out" => "julia.png")
    for a in args
        k, v = split(lstrip(a, '-'), '='; limit = 2)
        haskey(o, k) || error("unknown option --$k (options: $(join(sort(collect(keys(o))), ", ")))")
        o[k] = v
    end
    return o
end

# DMT's own palettes first; any other name is looked up in ColorSchemes (loaded only then)
function palette_table(name)
    name in PALETTE_NAMES && return lut(palette_stops(name))
    @eval using ColorSchemes
    scheme = Base.invokelatest(() -> ColorSchemes.colorschemes[Symbol(name)])
    return [RGB{Float32}(Base.invokelatest(get, scheme, t)) for t in range(0, 1; length = 1024)]
end

function main(args)
    o = options(args)
    c = parse(ComplexF64, o["c"])
    w, h = parse.(Int, split(o["size"], 'x'))
    cx, cy = parse.(Float64, split(o["center"], ','))
    iters = parse(Int, o["iter"])
    esc = escapes(w, h, c, (cx, cy), parse(Float64, o["zoom"]), iters)
    img = colour(esc, iters, palette_table(o["palette"]);
                 gamma = parse(Float64, o["gamma"]), cycles = parse(Float64, o["cycles"]))
    PNGFiles.save(o["out"], to_rows(img))
    println("Saved $(o["out"]): c = $c, $(w)x$(h), $iters iterations, zoom $(o["zoom"]), palette $(o["palette"])")
end

abspath(PROGRAM_FILE) == (@__FILE__) && main(ARGS)
