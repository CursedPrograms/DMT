#!/usr/bin/env sh
# DMT: the Julia set explorer, all in Julia (GLMakie). Sets up its packages the first time.
cd "$(dirname "$0")" || exit 1
JL=$(command -v julia || true)
[ -z "$JL" ] && [ -x "$HOME/.juliaup/bin/julia" ] && JL="$HOME/.juliaup/bin/julia"
if [ -z "$JL" ]; then echo "DMT needs Julia 1.9 or newer: https://julialang.org/downloads/"; exit 1; fi
if [ ! -f .instantiated ]; then
    echo "Setting up DMT's Julia packages, once. GLMakie takes a few minutes the first time..."
    "$JL" --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.precompile()' || { echo "Setup failed."; exit 1; }
    echo done > .instantiated
fi
exec "$JL" --project=. -t auto dmt.jl "$@"
