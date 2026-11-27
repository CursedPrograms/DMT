# DMT: the Julia set explorer, all in Julia (GLMakie). Sets up its packages the first time.
Set-Location -LiteralPath $PSScriptRoot
$jl = (Get-Command julia -ErrorAction SilentlyContinue).Source
if (-not $jl) {
    $jl = Get-ChildItem "$env:LOCALAPPDATA\Programs\Julia-*\bin\julia.exe" -ErrorAction SilentlyContinue |
          Sort-Object FullName | Select-Object -Last 1 -ExpandProperty FullName
}
if (-not $jl -and (Test-Path "$env:USERPROFILE\.juliaup\bin\julia.exe")) { $jl = "$env:USERPROFILE\.juliaup\bin\julia.exe" }
if (-not $jl) { Write-Host "DMT needs Julia 1.9 or newer: https://julialang.org/downloads/"; exit 1 }
if (-not (Test-Path ".instantiated")) {
    Write-Host "Setting up DMT's Julia packages, once. GLMakie takes a few minutes the first time..."
    & $jl --project=. -e "using Pkg; Pkg.instantiate(); Pkg.precompile()"
    if ($LASTEXITCODE -ne 0) { Write-Host "Setup failed."; exit 1 }
    "done" | Out-File ".instantiated"
}
& $jl --project=. -t auto dmt.jl @args
