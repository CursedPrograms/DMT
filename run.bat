@echo off
setlocal
cd /d "%~dp0"
rem DMT: the Julia set explorer, all in Julia (GLMakie). Sets up its packages the first time.
set "JL="
where julia >nul 2>&1 && set "JL=julia"
if not defined JL for /d %%D in ("%LOCALAPPDATA%\Programs\Julia-*") do if exist "%%D\bin\julia.exe" set "JL=%%D\bin\julia.exe"
if not defined JL if exist "%USERPROFILE%\.juliaup\bin\julia.exe" set "JL=%USERPROFILE%\.juliaup\bin\julia.exe"
if not defined JL (
    echo DMT needs Julia 1.9 or newer: https://julialang.org/downloads/
    pause
    exit /b 1
)
if not exist ".instantiated" (
    echo Setting up DMT's Julia packages, once. GLMakie takes a few minutes the first time...
    "%JL%" --project=. -e "using Pkg; Pkg.instantiate(); Pkg.precompile()" || goto :error
    echo done> .instantiated
)
"%JL%" --project=. -t auto dmt.jl %*
exit /b %ERRORLEVEL%
:error
echo Setup failed.
pause
exit /b 1
