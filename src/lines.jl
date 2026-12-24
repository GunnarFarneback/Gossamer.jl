# Support code for --lines command line option.

function parse_lines(lines)
    parsed_lines = UnitRange{Int}[]
    for line in lines
        m = match(r"(\d+):(\d+)", line)
        isnothing(m) && return parsed_lines, "can not parse `--lines` argument `$(line)` as an integer range"
        from = tryparse(Int, m.captures[1])
        isnothing(from) && return parsed_lines, "`--lines` argument `$(m.captures[1])` overflows parsing"
        to = tryparse(Int, m.captures[2])
        isnothing(to) && return parsed_lines, "`--lines` argument `$(m.captures[2])` overflows parsing"
        from <= to || return parsed_lines, "`--lines` argument `$(line)` is an empty range"
        push!(parsed_lines, from:to)
    end
    return parsed_lines, ""
end

# Sort the ranges and merge adjacent or overlapping ones.
function simplify_ranges(ranges)
    isempty(ranges) && return ranges
    sort!(ranges)
    ranges′ = empty(ranges)
    for r in ranges
        if isempty(ranges′)
            push!(ranges′, r)
        else
            p = last(ranges′)
            if first(r) <= last(p) + 1
                ranges′[end] = first(p):max(last(p), last(r))
            else
                push!(ranges′, r)
            end
        end
    end
    return ranges′
end

function write_node(io::IO, node::Node, line_ranges, content)
    isempty(line_ranges) && return write_node(io, node)
    isempty(content) && return

    # To take line_ranges into account we need to simultaneously
    # traverse the original lines of the file content, the ranges in
    # line_ranges, and the formatted nodes. Moreover the newline nodes
    # may contain whitespace both before and after the newline, so may
    # need to be split. That is also true for multiline strings and
    # comments.
    line_ranges_index = 1
    node = move_right_to_leaf(node)
    row = 1
    content_iterator = eachsplit(content, "\n")
    content_line, content_state = iterate(content_iterator)
    formatted_iterator = nothing
    formatted_line = nothing
    formatted_state = nothing
    while true
        # Iterate over line ranges.
        use_formatted = false
        if line_ranges_index <= length(line_ranges)
            line_range = line_ranges[line_ranges_index]
            use_formatted = row in line_range
            if row > last(line_range)
                line_ranges_index += 1
            end
        end

        # Iterate over input lines.
        use_formatted || print(io, content_line)
        iterated_content = iterate(content_iterator, content_state)
        if !isnothing(iterated_content)
            use_formatted || println(io)
            content_line, content_state = iterated_content
        end

        # Iterate over pending lines from multiline nodes, including
        # indentation from NewlineWs nodes.
        if !isnothing(formatted_iterator)
            use_formatted && print(io, formatted_line)
            iterated_formatted = iterate(formatted_iterator, formatted_state)
            if isnothing(iterated_formatted)
                formatted_iterator = nothing
            else
                use_formatted && println(io)
                formatted_line, formatted_state = iterated_formatted
            end
        end

        # Iterate over nodes.
        if isnothing(formatted_iterator) && !is_root(node)
            while node.row <= row
                text = node.text
                if node.newline_index == 0
                    use_formatted && print(io, text)
                else
                    formatted_iterator = eachsplit(text, "\n")
                    formatted_line, formatted_state = iterate(formatted_iterator)
                    use_formatted && println(io, formatted_line)
                    formatted_line, formatted_state = iterate(formatted_iterator,
                                                              formatted_state)
                    node = move_right_to_leaf(node)
                    break
                end
                node = move_right_to_leaf(node)
                is_root(node) && break
            end
        end

        row += 1

        isnothing(iterated_content) && break
    end
end

function write_node(filename::AbstractString, node::Node, line_ranges, content)
    open(filename, "w") do io
        write_node(io, node, line_ranges, content)
    end
    return
end

function write_node(node::Node, line_ranges, content)
    buf = IOBuffer()
    write_node(buf, node, line_ranges, content)
    return String(take!(buf))
end
