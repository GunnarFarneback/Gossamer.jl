# This file is intentionally not included from runtests.jl since it
# takes quite a long time to do the static compilation and it only
# works with Julia 1.14.
#
# Moreover it will mess with your Gossamer App installation, so
# running this file is only advised for CI use.
using Pkg, Test

script_name = joinpath(first(DEPOT_PATH), "bin", "gossamer")
exe_name = joinpath(first(DEPOT_PATH), "bin", "gossamer")
if Sys.iswindows()
    script_name = script_name * ".bat"
    exe_name = exe_name * ".exe"
end

function gossamer_cmd(args)
    if isfile(exe_name)
        return `$(exe_name) $args`
    elseif isfile(script_name)
        return `cmd /c $(script_name) $args`
    end
    error("Neither script nor binary found.")
end

function read_stderr(cmd)
    err = IOBuffer()
    run(pipeline(cmd, stderr = err))
    String(take!(err))
end

rm(exe_name, force = true)
rm(script_name, force = true)

gossamer_src_dir = abspath(@__DIR__, "../src")

@testset "App installation" begin
    @test !isfile(exe_name)
    @test !isfile(script_name)
    Pkg.Apps.develop(path = dirname(@__DIR__))
    @test isfile(script_name)
    @test !isempty(readchomp(gossamer_cmd(["--version"])))
    @test read_stderr(gossamer_cmd(["--self-uncompile"])) == "Gossamer is not compiled.\n"
    @test success(run(gossamer_cmd(["-vc", gossamer_src_dir])))
end

@testset "Self compile" begin
    @test success(run(gossamer_cmd(["--self-compile"])))
    @test isfile(exe_name)
    @test !isempty(readchomp(gossamer_cmd(["--version"])))
    @test read_stderr(gossamer_cmd(["--self-compile"])) == "Gossamer is already compiled.\n"
    @test success(run(gossamer_cmd(["-vc", gossamer_src_dir])))
end

@testset "Self uncompile" begin
    @test success(run(gossamer_cmd(["--self-uncompile"])))
    @test !isempty(readchomp(gossamer_cmd(["--version"])))
    @test read_stderr(gossamer_cmd(["--self-uncompile"])) == "Gossamer is not compiled.\n"
    @test success(run(gossamer_cmd(["-vc", gossamer_src_dir])))
end
