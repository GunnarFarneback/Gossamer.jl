if VERSION < v"1.14-" || VERSION >= v"1.15-"
    error("Only Julia 1.14 is supported, not $VERSION")
end

# When called from the App's --self-compile, the LOAD_PATH is too
# restricted for what we need to do.
if !("@" in LOAD_PATH && "@stdlib" in LOAD_PATH)
    empty!(LOAD_PATH)
    push!(LOAD_PATH, "@", "@stdlib")
end

using Pkg
Pkg.activate(@__DIR__, io = devnull)
Pkg.instantiate()

import Gossamer
import JuliaSyntax
using StaticRuntime: compile_executable, @device_override
# When Automa is loaded, StaticRuntime can replace some calls to
# libpcre2 with Julia code. Specifically it can replace all uses in
# OptParse.
import Automa

# Only show parse errors from JuliaSyntax. General `showerror` is too
# dynamic for static compilation.
@device_override function Gossamer._showerror(e)
    if e isa JuliaSyntax.ParseError
        showerror(stderr, e)
        println(stderr)
    end
end

@device_override Gossamer.self_compile() = Gossamer.self_compile_is_compiled()
@device_override Gossamer.self_uncompile() = Gossamer.self_uncompile_is_compiled()

exe_path = get(ARGS, 1, joinpath(@__DIR__, "gossamer"))
suffix = Sys.iswindows() ? ".exe" : ""

mktempdir() do tmpdir
    compile_executable(Gossamer.main, (Vector{String},), tmpdir, "gossamer",
                       libraries = :replace, small = true)
    mv(joinpath(tmpdir, "gossamer" * suffix), exe_path * suffix, force = true)
end
