# Calling git remains as an option but generally speaking it's kind of
# silly to depend on git for showing a whitespace only diff.
#
# Note that this diff implementation is not general purpose but
# strongly relies on knowing exactly what kind of changes Gossamer may
# do. Correspondingly changing Gossamer's formatting rules might
# require revising this diff implementation.
#
# Specifically this code assumes that lines match between input and
# output, up to whitespace differences within the lines, with the only
# exception that there may be additional empty lines in the output.
function show_diff(filename, node, line_ranges, content, diff_style,
                   context_lines = 3)
    diff_style == "git" && return show_diff_with_git(filename, node,
                                                     line_ranges, content)
    formatted = write_node(node, line_ranges, content)

    original_lines = split(content, "\n")
    formatted_lines = split(formatted, "\n")

    # Follow git and don't show an empty last line as context.
    num_original_lines = length(original_lines) - isempty(last(original_lines))
    num_formatted_lines = length(formatted_lines) - isempty(last(formatted_lines))

    diffs = find_diffs(original_lines, formatted_lines)
    isempty(diffs) && return
    hunks = split_diffs_into_hunks(diffs, context_lines)

    printstyled(stderr, "--- original/", basename(filename), "\n",
                color = :light_blue)
    printstyled(stderr, "+++ formatted/", basename(filename), "\n",
                color = :light_blue)

    i, j = 1, 1
    hunk_header = ""
    for hunk in hunks
        first_i = max(1, first(first(first(hunk))) - context_lines)
        last_i = min(num_original_lines,
                     last(first(last(hunk))) + context_lines)
        first_j = max(1, first(last(first(hunk))) - context_lines)
        last_j = min(num_formatted_lines,
                     last(last(last(hunk))) + context_lines)

        while i < first_i
            hunk_header = update_hunk_header(hunk_header, original_lines[i])
            i += 1
            j += 1
        end

        printstyled(stderr, "@@ -", first_i, ",", last_i - first_i + 1,
                    " +", first_j, ",", last_j - first_j + 1, " @@",
                    color = :light_green)
        if !isempty(hunk_header)
            print(stderr, " ", hunk_header)
        end
        println(stderr)

        for diff_index in eachindex(hunk)
            i_range, j_range = hunk[diff_index]

            # Print context before the current diff section.
            while i < first(i_range)
                hunk_header = update_hunk_header(hunk_header, original_lines[i])
                println(stderr, " ", original_lines[i])
                i += 1
                j += 1
            end

            if isempty(i_range)
                # Print added empty line.
                print_diff_line(formatted_lines[only(j_range)], "", "+")
            else
                # Print original lines in current diff section.
                for (i′, j′) in zip(i_range, j_range)
                    hunk_header = update_hunk_header(hunk_header, original_lines[i′])
                    if diff_style == "native"
                        print_diff_line(original_lines[i′], formatted_lines[j′],
                                        "-")
                    else
                        print_diff_inline(original_lines[i′], formatted_lines[j′],
                                          "±")
                    end
                end

                # Print formatted lines in current diff section.
                if diff_style == "native"
                    for (i′, j′) in zip(i_range, j_range)
                        print_diff_line(formatted_lines[j′], original_lines[i′],
                                        "+")
                    end
                end
            end
            i += length(i_range)
            j += length(j_range)

            # Print context after the current diff section, but only
            # at end of hunk.
            if diff_index == lastindex(hunk)
                last_context_i = min(last(i_range) + context_lines,
                                     num_original_lines)
                while i <= last_context_i
                    hunk_header = update_hunk_header(hunk_header, original_lines[i])
                    println(stderr, " ", original_lines[i])
                    i += 1
                    j += 1
                end
            end
        end
    end
    return
end

function find_diffs(original_lines, formatted_lines)
    diffs = Tuple{UnitRange{Int}, UnitRange{Int}}[]

    i, j = 1, 1
    i_start, j_start = 0, 0
    while i <= length(original_lines) && j <= length(formatted_lines)
        if i_start == 0
            if original_lines[i] == formatted_lines[j]
                i += 1
                j += 1
                continue
            else
                if (isempty(formatted_lines[j]) || formatted_lines[j] == "\r") && !all(is_space, original_lines[i])
                    push!(diffs, (i:(i - 1), j:j))
                    j += 1
                    continue
                else
                    i_start, j_start = i, j
                    i += 1
                    j += 1
                    continue
                end
            end
        else
            if original_lines[i] == formatted_lines[j]
                push!(diffs, (i_start:(i - 1), j_start:(j - 1)))
                i_start, j_start = 0, 0
                i += 1
                j += 1
                continue
            else
                if (isempty(formatted_lines[j]) || formatted_lines[j] == "\r") && !all(is_space, original_lines[i])
                    push!(diffs, (i_start:(i - 1), j_start:(j - 1)))
                    push!(diffs, (i:(i - 1), j:j))
                    i_start, j_start = 0, 0
                    j += 1
                    continue
                elseif all(is_space, original_lines[i]) ⊻ all(is_space, original_lines[i - 1])
                    push!(diffs, (i_start:(i - 1), j_start:(j - 1)))
                    i_start, j_start = i, j
                    i += 1
                    j += 1
                    continue
                else
                    i += 1
                    j += 1
                    continue
                end
            end
        end
    end
    return diffs
end

function split_diffs_into_hunks(diffs, context_lines)
    hunks = Vector{Tuple{UnitRange{Int}, UnitRange{Int}}}[]
    N = 2 * context_lines + 1
    last_i = -N
    for (i_range, j_range) in diffs
        if first(i_range) - last_i > N
            push!(hunks, [(i_range, j_range)])
        else
            push!(hunks[end], (i_range, j_range))
        end
        last_i = last(i_range)
    end
    return hunks
end

function update_hunk_header(hunk_header, line)
    # TODO: We don't necessarily have to imitate the default git
    # behavior. In particular we could do a more informed choice if we
    # still had the node tree available.
    if !isempty(line) && is_git_default_hunk_header_start(first(line))
        hunk_header = length(line) <= 80 ? line : rstrip(line[1:prevind(line, 81)])
    end
    return hunk_header
end

is_git_default_hunk_header_start(c) = isletter(c) || c == '_' || c == '$'

function print_diff_line(line, compared_line, direction)
    color = (direction == "-") ? :red : :green
    reversed_color = (direction == "-") ? :light_red : :light_green
    printstyled(stderr, direction; color)
    chars = Char[]
    i, j = 1, 1
    while i <= lastindex(line)
        while i <= lastindex(line) && j <= lastindex(compared_line) && line[i] == compared_line[j]
            push!(chars, line[i])
            i = nextind(line, i)
            j = nextind(compared_line, j)
        end
        printstyled(stderr, join(chars); color)
        i > lastindex(line) && break
        empty!(chars)
        # TODO: This is probably oversimplified in the presence of
        # various kinds of space characters.
        while j <= lastindex(compared_line) && is_space(compared_line[j])
            j = nextind(compared_line, j)
        end
        while i <= lastindex(line) && is_space(line[i])
            push!(chars, line[i])
            i = nextind(line, i)
        end
        printstyled(stderr, replace(join(chars), "\t" => " ");
                    color = reversed_color, reverse = true)
        empty!(chars)
    end
    println(stderr)
end

function print_diff_inline(original_line, formatted_line, direction)
    printstyled(stderr, direction; color = :yellow)
    chars = Char[]
    i, j = 1, 1
    while i <= lastindex(original_line)
        while i <= lastindex(original_line) && j <= lastindex(formatted_line) && original_line[i] == formatted_line[j]
            push!(chars, original_line[i])
            i = nextind(original_line, i)
            j = nextind(formatted_line, j)
        end
        print(stderr, join(chars))
        empty!(chars)
        # TODO: This is probably oversimplified in the presence of
        # various kinds of space characters.
        while i <= lastindex(original_line) && is_space(original_line[i])
            push!(chars, original_line[i])
            i = nextind(original_line, i)
        end
        printstyled(stderr, replace(join(chars), "\t" => "TAB");
                    color = :light_red, reverse = true)
        empty!(chars)
        while j <= lastindex(formatted_line) && is_space(formatted_line[j])
            push!(chars, formatted_line[j])
            j = nextind(formatted_line, j)
        end
        printstyled(stderr, replace(join(chars), "\t" => "TAB");
                    color = :light_green, reverse = true)
        empty!(chars)
    end
    println(stderr)
end

function show_diff_with_git(filename, node, line_ranges, content)
    mktempdir() do tmpdir
        a_dir = mkdir(joinpath(tmpdir, "original"))
        b_dir = mkdir(joinpath(tmpdir, "formatted"))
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
    return
end

# Generalized to include BOM as space.
is_space(c) = isspace(c) || c == '\ufeff'
