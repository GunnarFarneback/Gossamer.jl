using Gossamer: parse_string, format_node!, write_node, simplify_ranges

function interleave(source, formatted, line_ranges)
    line_numbers = reduce(vcat, collect.(line_ranges))
    source_lines = eachsplit(source, "\n")
    formatted_lines = eachsplit(formatted, "\n")
    interleaved_lines = String[]
    for (i, (source_line, formatted_line)) in enumerate(zip(source_lines,
                                                            formatted_lines))
        push!(interleaved_lines,
              i in line_numbers ? formatted_line : source_line)
    end
    return join(interleaved_lines, "\n")
end

code = """
        if true
        if true
        # comment
        #= multiline 
           comment =#	
        ```multiline
           command 
           literal
        ```
        \"\"\"
          multiline
          string \"\"\"
        end
        end
       """

sources = [code,
           rstrip(code),
           replace(code, "\n" => "\r\n"),
           replace(rstrip(code), "\n" => "\r\n")]

n = count(==('\n'), code)
line_ranges = Vector{UnitRange{Int}}[]
for i in 0:(n + 1)
    for j in i:(n + 1)
        push!(line_ranges, [i:j])
        if i > 0 && j < n + 1
            push!(line_ranges, [0:(i - 1), (j + 1):(n + 1)])
        end
    end
end
push!(line_ranges, [1:3, 5:5, 8:10])

for source in sources
    formatted = format_string(source)
    node = parse_string(source)
    format_node!(node)

    for line_range in line_ranges
        written_node = write_node(node, line_range, source)
        interleaved = interleave(source, formatted, line_range)
        @test written_node == interleaved
    end
end

@test simplify_ranges([1:3, 4:7]) == [1:7]
@test simplify_ranges([1:5, 3:7]) == [1:7]
@test simplify_ranges([1:7, 3:5]) == [1:7]
@test simplify_ranges([19:20, 11:13, 15:17, 12:16, 1:4, 3:5]) == [1:5, 11:17, 19:20]
