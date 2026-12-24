function @main(ARGS)
    options = try
        parse_options(ARGS)
    catch e
        _showerror(e)
        return 1
    end
    return main_loop(options)
end

function main_loop(options)
    (; check, diff, help, inplace, lines, output, stdin_filename, verbose,
     version, self_compile, self_uncompile, files) = options

    # Ignore all other command line arguments if --version is present.
    if version
        version = pkgversion(@__MODULE__)
        println("gossamer version $(version), julia version $(VERSION)")
        return 0
    end

    # Likewise for --help.
    if help
        println(stdout, usage_help)
        return 0
    end

    # And finally --self-compile and --self-uncompile.
    if self_compile && self_uncompile
        return fatal("--self-compile and --self-uncompile can not be run at the same time")
    end
    if self_compile
        return Gossamer.self_compile()
    end
    if self_uncompile
        return Gossamer.self_uncompile()
    end

    parsed_lines, error_message = parse_lines(lines)
    isempty(error_message) || return fatal(error_message)

    inplace && !isnothing(output) && return(fatal("options `--inplace` and `--output` are mutually exclusive"))

    filenames, use_stdin_input = locate_input_files(files)

    use_stdin_input && inplace && return fatal("option `--inplace` can not be used together with stdin input")

    number_of_files = length(filenames) + use_stdin_input

    if number_of_files > 1
        inplace || check || return fatal("option `--inplace` or `--check` required with multiple input files")
        isnothing(output) || return fatal("option `--output` can not be used with multiple input files")
        isempty(parsed_lines) || return fatal("option `--lines` can not be used with multiple input files")
    end

    line_ranges = simplify_ranges(parsed_lines)

    success = true
    index = 1

    for filename in filenames
        success &= format_file(filename, read(filename, String), index,
                               number_of_files, options, line_ranges)
        index += 1
    end

    if use_stdin_input
        name = isnothing(stdin_filename) ? "<stdin>" : stdin_filename
        success &= format_file(name, read(stdin, String), index,
                               number_of_files, options, line_ranges)
    end

    return success ? 0 : 1
end

function fatal(message)
    printstyled(stderr, "ERROR: ", color = :red)
    println(message)
    return 1
end

function format_file(filename, content, index, number_of_files, options,
                     line_ranges)
    (; check, diff, inplace, lines, output, verbose) = options

    if verbose
        message = string("[", lpad(index, length(string(number_of_files))),
                         "/", number_of_files, "] Checking `$(filename)` ")
        printstyled(rpad(message, 78, "."), " ", color = :blue)
    end

    node = nothing
    try
        node = parse_string(content)
    catch e
        _showerror(e)
    end

    if isnothing(node)
        verbose && printstyled("✖\n", color = :red)
        return false
    end

    format_node!(node)
    success = true
    if check || verbose
        success = content == write_node(node, line_ranges, content)
    end

    if verbose
        success || printstyled("✖\n", color = :red)
        success && printstyled("✔\n", color = :green)
    end

    if !check
        if inplace
            success && write_node(filename, node, line_ranges, content)
        elseif isnothing(output) || output == "-"
            write_node(stdout, node, line_ranges, content)
        else
            write_node(output, node, line_ranges, content)
        end
    end

    if diff
        show_diff(filename, node, line_ranges, content)
    end

    return success | !check
end

function show_diff(filename, node, line_ranges, content)
    mktempdir() do tmpdir
        a_dir = mkdir(joinpath(tmpdir, "a"))
        b_dir = mkdir(joinpath(tmpdir, "b"))
        name = basename(filename)
        a_file = joinpath(a_dir, name)
        b_file = joinpath(b_dir, name)
        write(a_file, content)
        write_node(b_file, node, line_ranges, content)
        rel_a_file = relpath(a_file, tmpdir)
        rel_b_file = relpath(b_file, tmpdir)
        cmd = `git -C $tmpdir --no-pager diff --color=auto --no-index --no-prefix $rel_a_file $rel_b_file`
        run(pipeline(ignorestatus(cmd), stdout = stderr))
    end
end

function _showerror(e)
    showerror(stderr, e)
    println(stderr)
end

function locate_input_files(files)
    # Investigate input files.
    filenames = String[]
    use_stdin_input = isempty(files)
    for file in files
        if file == "-"
            use_stdin_input = true
        elseif isfile(file)
            push!(filenames, file)
        elseif isdir(file)
            add_jl_files_recursively!(filenames, file)
        end
    end
    return filenames, use_stdin_input
end

function add_jl_files_recursively!(filenames, dir)
    for (root, _, files) in walkdir(dir)
        for file in files
            endswith(file, ".jl") && push!(filenames, joinpath(root, file))
        end
    end
    return
end

function self_compile()
    if VERSION < v"1.14-" || VERSION >= v"1.15-"
        @error("Self compile is only supported when the Gossamer App is installed with Julia 1.14. Detected Julia version is $VERSION.")
        return 1
    end

    app_location = joinpath(first(DEPOT_PATH), "bin", "gossamer")
    suffix = Sys.iswindows() ? ".bat" : ""
    if !isfile(app_location * suffix)
        @error("Expected the Gossamer App to be installed at $(app_location) but there is no file there.")
        return 1
    end

    if !Sys.iswindows()
        mv(app_location, app_location * ".sh", force = true)
    end

    static_dir = abspath(@__DIR__, "../staticcompiler")
    script = joinpath(static_dir, "static_compile.jl")
    println("Compiling Gossamer. This might take a while.")
    try
        run(`$(Base.julia_cmd()) --project=$(static_dir) $(script) $(app_location)`)
    catch e
        @error("Failed to build static binary.")
        return 1
    end

    return 0
end

function self_compile_is_compiled()
    println(stderr,  "Gossamer is already compiled.")
    return 0
end

function self_uncompile()
    println(stderr,  "Gossamer is not compiled.")
    return 0
end

function self_uncompile_is_compiled()
    app_location = joinpath(first(DEPOT_PATH), "bin", "gossamer")
    if Sys.iswindows()
        mv(app_location * ".exe", app_location * ".old.exe", force = true)
    else
        if !isfile(app_location * ".sh")
            @error "Could not find backup copy of App from before compilation. You need to reinstall the App to stop using the compiled version."
            return 1
        end
        mv(app_location * ".sh", app_location, force = true)
    end
    return 0
end
