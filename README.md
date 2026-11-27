<div align="center">
  <img alt="Julia" src="https://img.shields.io/badge/julia%20-%23323330.svg?&style=for-the-badge&logo=julia&logoColor=white"/>
</div>

# DMT

**A Julia set explorer by Cursed Entertainment.**

<div align="center">
  <img src="images/julia-cursed.png" alt="Galaxies (c = 0.285 + 0.01i) in the cursed palette: Cursed Entertainment's corDMT draws Julia sets: fractals that are close cousins of the Mandelbrot set. It's written entirely in
[Julia](https://julialang.org): the window (GLMakie), the maths and the full-size renders, on every CPU thread. Its
**cursed** palette is Cursed Entertainment's corporate colours: shadow navy, the blues, then the pink.

**How it works.** Every pixel is a point *z* on the complex plane. DMT applies *f(z) = z² + c* to it over and over.
Some points stay close to the middle forever: those are the Julia set, drawn in the darkest colour. Others fly off to
infinity: those are coloured by how many steps it took them to leave the circle |z| ≤ 2, smoothed so the colours
blend instead of forming bands. Each value of the constant *c* gives a different shape.

| Galaxies, `cursed` | Douady rabbit, `cursed pink` |
| --- | --- |
| ![Galaxies in the cursed palette](images/julia-cursed.png) | ![The Douady rabbit in cursed pink](images/julia-cursed-pink.png) |
| **Seahorses, `cursed neon`, 3 colour cycles** | **Classic, zoomed in, `inferno`** |
| ![Seahorses in cursed neon](images/julia-cursed-neon.png) | ![The classic set, zoomed in](images/julia-zoom.png) |

## The window

![DMT's window: the Douady rabbit in the cursed palette](images/window.png)

Start `run.bat` (or `run.ps1`, `run.sh`). You need [Julia](https://julialang.org/downloads/) 1.9 or newer. The first
time, the launcher installs DMT's Julia packages (GLMakie and a few small ones) and compiles them, which takes a few
minutes. After that it starts in seconds.

- **Drag** to move, **mouse wheel** to zoom (towards the pointer).
- **The set:**
  - **Presets:** Classic, Dendrite, Douady rabbit, San Marco, Siegel disk, Galaxies, Seahorses, Lightning,
    Cursed spiral.
  - **c:** move it yourself with its two sliders, or type an exact value in the box next to each.
- **Animate:** c walks a circle and the fractal breathes and morphs. The circle's size and the speed are sliders.
- **The look:**
  - **Palettes:** cursed, cursed pink, cursed neon, hot, inferno, magma, viridis, bone.
  - **Iterations:** finer detail.
  - **Gamma:** brings out the slow edge.
  - **Colour cycles:** goes round the palette more than once.
- **The view:** a zoom slider, and Reset.
- **Save:** 1920x1080, 2560x1440, 3840x2160 (4K), 2048x2048 or 7680x4320 (8K), with the window's settings exactly.
- Every setting is a slider with its value in a box you can type in. The window uses the Changeling greys with
  Cursed pink, and Futura when it's installed.

While you drag or animate, the window draws at half size so it stays smooth. When you stop, it redraws at full
size.

## The command line

`Main.jl` renders straight to a PNG, with the same maths and palettes:

```bash
julia --project=. -e "using Pkg; Pkg.instantiate()"      # once (run.bat does this for you)
julia --project=. -t auto Main.jl                        # writes julia.png
```

Options (all optional):

| Option | Default | What it does |
| --- | --- | --- |
| `--c=` | `-0.8+0.156im` | The constant c in z² + c |
| `--palette=` | `cursed` | `cursed`, `cursed pink`, `cursed neon`, `hot`, `inferno`, `magma`, `viridis`, `bone`, or any [ColorSchemes](https://juliagraphics.github.io/ColorSchemes.jl/stable/catalogue/) name |
| `--zoom=` | `1` | 1 shows x from -2 to 2; 4 is four times closer |
| `--center=` | `0,0` | The point the view is centred on |
| `--iter=` | `200` | Maximum iterations: more shows finer detail and takes longer |
| `--gamma=` | `0.5` | Below 1 brings out the slow edge |
| `--cycles=` | `1` | How many times to go round the palette |
| `--size=` | `800x600` | Image size in pixels |
| `--out=` | `julia.png` | The PNG to write |

Example: `julia --project=. -t auto Main.jl --c=0.285+0.01im --palette=cursed --iter=300 --out=galaxies.png`

`-t auto` lets Julia use every CPU core.

`julia --project=. -t auto dmt.jl --capture shot.png --preset "Douady rabbit"` opens the window, draws once, saves a
screenshot and quits. The README's window picture is made this way.

puted column by column in parallel.

## License

MIT, see [LICENSE](LICENSE).

<br>
<div align="center">
© Cursed Entertainment 2026
</div>
<br>
<div align="center">
<a href="https://cursed-entertainment.itch.io/" target="_blank">
    <img src="https://raw.githubusercontent.com/CursedPrograms/cursedentertainment/main/images/logos/logo-wide-grey.png"
        alt="CursedEntertainment Logo" style="width:250px;">
</a>
</div>
