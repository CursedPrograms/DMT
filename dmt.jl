# DMT: a Julia set explorer by Cursed Entertainment, all in Julia (GLMakie).
#
#   julia --project=. -t auto dmt.jl          (or run.bat / run.ps1 / run.sh)
#
# Drag to move, mouse wheel to zoom at the pointer. Every setting is a slider; Save renders the
# picture at full size with every CPU thread.

using GLMakie
using NativeFileDialog
using PNGFiles
include("fractal.jl")

const NAME = "DMT"
const GITHUB = "https://github.com/CursedPrograms/DMT"
const KOFI = "https://ko-fi.com/cursedentertainment"

# The Changeling greys with Cursed pink (every program UI), in Futura when it's installed
const BG, PANEL, PANEL2, LINE = colorant"#1a1a1a", colorant"#242424", colorant"#2b2b2b", colorant"#3a3a3a"
const TEXT, MUTED, PINK, PINK_BTN = colorant"#e6e6e6", colorant"#9a9a9a", colorant"#e0408a", colorant"#c2186b"

function futura(file)
    for dir in (joinpath(get(ENV, "LOCALAPPDATA", ""), "Microsoft", "Windows", "Fonts"), raw"C:\Windows\Fonts",
                joinpath(homedir(), ".local", "share", "fonts"), joinpath(@__DIR__, "fonts"))
        p = joinpath(dir, file)
        isfile(p) && return p
    end
    return nothing
end
const FONT_BOOK = something(futura("Futura Book font.ttf"), "TeX Gyre Heros Makie")
const FONT_HEAVY = something(futura("Futura Heavy font.ttf"), "TeX Gyre Heros Makie Bold")

openurl(url) = Sys.iswindows() ? run(`cmd /c start "" $url`; wait = false) :
               Sys.isapple() ? run(`open $url`; wait = false) : run(`xdg-open $url`; wait = false)

# Scene size in pixels, across Makie versions (viewport is the newer name)
area(scene) = hasproperty(scene, :viewport) ? scene.viewport[] : scene.px_area[]

function main(args = ARGS)
    # --capture shot.png [--preset Name] [--palette name]: draw once, save the window as a picture, quit (tests, README)
    capture = (i = findfirst(==("--capture"), args)) === nothing ? nothing : args[i + 1]
    want(flag) = (i = findfirst(==(flag), args)) === nothing ? nothing : args[i + 1]
    set_theme!(Theme(
        backgroundcolor = BG, textcolor = TEXT,
        fonts = (; regular = FONT_BOOK, bold = FONT_HEAVY),
        Label = (; color = TEXT),
        Slider = (; color_active = PINK, color_active_dimmed = PINK_BTN, color_inactive = LINE),
        Toggle = (; framecolor_active = PINK, framecolor_inactive = LINE, buttoncolor = TEXT),
        Button = (; buttoncolor = PANEL2, buttoncolor_hover = LINE, buttoncolor_active = PINK_BTN,
                  labelcolor = TEXT, labelcolor_hover = TEXT, cornerradius = 6),
        Menu = (; cell_color_inactive_even = PANEL2, cell_color_inactive_odd = PANEL2,
                cell_color_hover = LINE, cell_color_active = PINK_BTN, dropdown_arrow_color = TEXT,
                textcolor = TEXT, selection_cell_color_inactive = PANEL2),
        Textbox = (; boxcolor = PANEL2, boxcolor_hover = LINE, boxcolor_focused = PANEL2,
                   bordercolor = LINE, bordercolor_hover = PINK, bordercolor_focused = PINK,
                   textcolor = TEXT, textcolor_placeholder = MUTED, cornerradius = 6),
    ))

    # ---- the state ----
    c = Observable(-0.8 + 0.156im)
    center = Observable((0.0, 0.0))
    zoom = Observable(1.0)
    iters = Observable(200)
    gamma = Observable(0.5)
    cycles = Observable(1.0)
    palette = Observable("cursed")
    animate = Observable(false)
    dirty = Ref(true)
    moving = Ref(false)            # dragging or animating: a half-size preview keeps it smooth
    table = Ref(lut(palette_stops("cursed")))

    fig = Figure(size = (1440, 880), figure_padding = 14)
    ax = Axis(fig[1, 1], aspect = nothing, backgroundcolor = BG)
    hidedecorations!(ax); hidespines!(ax)
    for name in (:rectanglezoom, :scrollzoom, :dragpan, :limitreset)
        try deregister_interaction!(ax, name) catch end
    end
    picture = Observable(fill(RGB{Float32}(0, 0, 0), 4, 4))
    image!(ax, picture, interpolate = true)
    status = Label(fig[2, 1], "", color = MUTED, halign = :left, fontsize = 13, tellwidth = false)

    # ---- the side panel ----
    side = GridLayout(fig[1:2, 2], width = 330, valign = :top, alignmode = Outside(10))
    Box(fig[1:2, 2], color = PANEL, strokecolor = LINE, cornerradius = 12)
    row = Ref(0)
    put!(x) = (row[] += 1; side[row[], 1] = x)
    section(t) = put!(Label(fig, uppercase(t), color = MUTED, fontsize = 11, font = :bold, halign = :left,
                            padding = (0, 0, 0, 6)))

    put!(Label(fig, "CURSED ENTERTAINMENT", color = MUTED, fontsize = 11, font = :bold, halign = :left))
    put!(Label(fig, NAME, color = PINK, fontsize = 36, font = :bold, halign = :left))
    put!(Label(fig, "a Julia set explorer: z² + c, forever", color = MUTED, fontsize = 13, halign = :left))

    section("The set")
    preset = put!(Menu(fig, options = first.(PRESETS), default = "Classic", width = 300))
    # a slider with its value in an editable box beside it
    # one line each: the name, the slider, its value in an editable box
    function slider_row(label, range, start, fmt, set)
        g = GridLayout(tellwidth = false)
        g[1, 1] = Label(fig, label, halign = :left, fontsize = 12, width = 104, justification = :left)
        s = Slider(fig, range = range, startvalue = start, width = 140)
        t = Textbox(fig, stored_string = fmt(start), width = 62, height = 26, fontsize = 12,
                    validator = Float64, reset_on_defocus = true)
        g[1, 2] = s; g[1, 3] = t
        colgap!(g, 8)
        on(s.value) do v
            t.displayed_string[] = fmt(v)
            set(v)
        end
        on(t.stored_string) do str
            v = tryparse(Float64, str)
            v === nothing || set_close_to!(s, v)
        end
        put!(g)
        return s
    end
    c_re = slider_row("c, real", -1.5:0.0005:1.5, real(c[]), v -> string(round(v, digits = 4)),
                      v -> (c[] = complex(v, imag(c[]))))
    c_im = slider_row("c, imaginary", -1.5:0.0005:1.5, imag(c[]), v -> string(round(v, digits = 4)),
                      v -> (c[] = complex(real(c[]), v)))
    anim_row = GridLayout(halign = :left, tellwidth = false)
    anim_toggle = Toggle(fig, active = false)
    anim_row[1, 1] = anim_toggle
    anim_row[1, 2] = Label(fig, "Animate: c walks a slow circle", halign = :left, fontsize = 12)
    put!(anim_row)
    radius = slider_row("Circle", 0.3:0.005:1.2, 0.7885, v -> string(round(v, digits = 3)), v -> nothing)
    speed = slider_row("Speed", 0.1:0.05:4.0, 1.0, v -> string(round(v, digits = 2)), v -> nothing)

    section("The look  (gamma brings out the slow edge)")
    pal_menu = put!(Menu(fig, options = PALETTE_NAMES, default = "cursed", width = 300))
    slider_row("Iterations", 20:10:2000, iters[], v -> string(round(Int, v)), v -> (iters[] = round(Int, v)))
    slider_row("Gamma", 0.15:0.01:1.5, gamma[], v -> string(round(v, digits = 2)),
               v -> (gamma[] = v))
    slider_row("Colour cycles", 1:0.5:12, cycles[], v -> string(v), v -> (cycles[] = v))

    section("The view")
    put!(Label(fig, "Drag to move, mouse wheel to zoom.", color = MUTED, fontsize = 12, halign = :left))
    zoom_s = slider_row("Zoom", 0:0.01:12, 0.0, v -> string(round(2.0^v, sigdigits = 4)),
                        v -> (zoom[] = 2.0^v))
    reset_btn = put!(Button(fig, label = "Reset the view", width = 300))

    section("Save")
    sizes = ["1920x1080", "2560x1440", "3840x2160", "2048x2048", "7680x4320"]
    size_menu = put!(Menu(fig, options = sizes, default = "1920x1080", width = 300))
    save_btn = put!(Button(fig, label = "Save the picture", width = 300, height = 42,
                           buttoncolor = PINK_BTN, buttoncolor_hover = PINK, font = :bold))
    save_note = put!(Label(fig, "Full size, rendered on $(Threads.nthreads()) thread(s).", color = MUTED,
                           fontsize = 12, halign = :left, word_wrap = true, width = 300))
    links = GridLayout()
    gh = Button(fig, label = "GitHub", buttoncolor = PANEL, labelcolor = colorant"#f29cc0")
    kf = Button(fig, label = "Ko-fi", buttoncolor = PANEL, labelcolor = colorant"#f29cc0")
    links[1, 1] = gh; links[1, 2] = kf
    section("")
    put!(links)
    put!(Label(fig, "© Cursed Entertainment 2026", color = colorant"#6f6f6f", fontsize = 11, halign = :left))
    on(_ -> openurl(GITHUB), gh.clicks); on(_ -> openurl(KOFI), kf.clicks)
    colsize!(fig.layout, 2, Fixed(350))
    rowgap!(side, 5)

    # ---- wiring ----
    for o in (c, center, zoom, iters, gamma, cycles)
        on(_ -> (dirty[] = true), o)
    end
    on(preset.selection) do name
        v = Dict(PRESETS)[name]
        set_close_to!(c_re, real(v)); set_close_to!(c_im, imag(v))
    end
    on(pal_menu.selection) do name
        palette[] = name
        table[] = lut(palette_stops(name))
        dirty[] = true
    end
    on(anim_toggle.active) do a
        animate[] = a
        dirty[] = true
    end
    on(reset_btn.clicks) do _
        center[] = (0.0, 0.0)
        set_close_to!(zoom_s, 0.0)
    end

    # mouse: drag moves, the wheel zooms at the pointer
    scene = ax.scene
    on(_ -> (dirty[] = true), hasproperty(scene, :viewport) ? scene.viewport : scene.px_area)   # resized
    pixel_to_plane(p) = begin
        r = area(scene); w, h = widths(r)
        half_w = 2 / zoom[]; half_h = half_w * h / w
        (center[][1] + (p[1] / w - 0.5) * 2half_w, center[][2] + (p[2] / h - 0.5) * 2half_h)
    end
    drag = Ref{Union{Nothing,Tuple{Point2f,Tuple{Float64,Float64}}}}(nothing)
    on(events(scene).mousebutton, priority = 2) do e
        if e.button == Mouse.left
            if e.action == Mouse.press && is_mouseinside(scene)
                drag[] = (Point2f(mouseposition_px(scene)), center[]); moving[] = true
                return Consume(true)
            elseif e.action == Mouse.release && drag[] !== nothing
                drag[] = nothing; moving[] = false; dirty[] = true
                return Consume(true)
            end
        end
        return Consume(false)
    end
    on(events(scene).mouseposition, priority = 2) do _
        drag[] === nothing && return Consume(false)
        start, c0 = drag[]
        r = area(scene); w, h = widths(r)
        d = Point2f(mouseposition_px(scene)) - start
        half_w = 2 / zoom[]; half_h = half_w * h / w
        center[] = (c0[1] - d[1] / w * 2half_w, c0[2] - d[2] / h * 2half_h)
        return Consume(true)
    end
    on(events(scene).scroll, priority = 2) do (_, dy)
        is_mouseinside(scene) || return Consume(false)
        p = mouseposition_px(scene)
        before = pixel_to_plane(p)
        k = dy > 0 ? 1.25 : 0.8
        set_close_to!(zoom_s, clamp(log2(zoom[] * k), 0, 12))
        after = pixel_to_plane(p)
        center[] = (center[][1] + before[1] - after[1], center[][2] + before[2] - after[2])
        return Consume(true)
    end

    # ---- saving at full size ----
    on(save_btn.clicks) do _
        path = save_file(; filterlist = "png")
        isempty(path) && return
        endswith(lowercase(path), ".png") || (path *= ".png")
        w, h = parse.(Int, split(size_menu.selection[], 'x'))
        cc, cen, z, it, g, cy, tb = c[], center[], zoom[], iters[], gamma[], cycles[], table[]
        save_btn.label[] = "Rendering ..."
        Threads.@spawn begin
            msg = try
                t = @elapsed PNGFiles.save(path, to_rows(colour(escapes(w, h, cc, cen, z, it), it, tb;
                                                                gamma = g, cycles = cy)))
                "Saved $(basename(path)) ($(w)x$(h), $(round(t, digits = 1)) s)."
            catch err
                "Couldn't save: $(sprint(showerror, err))"
            end
            save_note.text[] = msg
            save_btn.label[] = "Save the picture"
        end
    end

    # ---- the render loop: only when something changed (or while animating) ----
    want("--preset") === nothing || (preset.i_selected[] = findfirst(==(want("--preset")), first.(PRESETS)))
    want("--palette") === nothing || (pal_menu.i_selected[] = findfirst(==(want("--palette")), PALETTE_NAMES))
    screen = display(fig)
    angle = 0.0
    while isopen(screen)
        if animate[]
            angle += 0.012 * speed.value[]
            r = radius.value[]
            set_close_to!(c_re, r * cos(angle)); set_close_to!(c_im, r * sin(angle))
            moving[] = true
        end
        if dirty[]
            dirty[] = false
            w, h = Int.(widths(area(scene)))
            if w > 8 && h > 8
                k = (moving[] || animate[]) ? 0.5 : 1.0
                rw, rh = max(round(Int, w * k), 16), max(round(Int, h * k), 16)
                it = animate[] ? min(iters[], 250) : iters[]
                t = @elapsed (picture[] = colour(escapes(rw, rh, c[], center[], zoom[], it), it, table[];
                                                gamma = gamma[], cycles = cycles[]))
                limits!(ax, 0.5, rw + 0.5, 0.5, rh + 0.5)
                z = c[]
                status.text = "c = $(round(real(z), digits = 4)) $(imag(z) < 0 ? '-' : '+') $(round(abs(imag(z)), digits = 4))i" *
                              "   ·   zoom $(round(zoom[], sigdigits = 4))×   ·   centre $(round(center[][1], digits = 5)), " *
                              "$(round(center[][2], digits = 5))   ·   $(rw)x$(rh) in $(round(Int, t * 1000)) ms"
            end
            animate[] || drag[] !== nothing || (moving[] = false)
            if capture !== nothing
                sleep(0.3)
                save(capture, fig)
                println("Saved $capture")
                close(screen)
                break
            end
        end
        sleep(1 / 60)
    end
end

main()
