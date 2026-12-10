function format_string(s::AbstractString)
    node = parse_string(s)
    format_node!(node)
    return write_node(node)
end

function format_node!(node::Node)
    # Catch corner case of empty file.
    isempty(node.children) && return

    move_newlines!(node)
    format_spaces!(node)
    format_indent!(node)
end

function format_spaces!(node::Node)
    node = move_right(node)
    inhibit = false
    inhibit_next = false
    inhibit_depth = 0
    while !is_root(node)
        if inhibit_node_recursion(node)
            node = move_right_no_descent(node)
        else
            if !inhibit
                space_after_comma(node)
                inhibit_next = space_around_binary_operator(node)
            end
            space_after_comment(node)
            space_before_kinds(node, K"do", K"end", K"catch")
            space_after_kinds(node, K"if", K"while", K"try", K"catch")
            node = move_right(node)
        end
        if inhibit_next
            inhibit_depth = node.depth
            inhibit_next = false
            inhibit = true
        elseif node.depth <= inhibit_depth
            inhibit = false
        end
    end
    return
end

function inhibit_node_recursion(node)
    iskind(node, K"string", K"cmdstring") && return true
    is_colon_call(node) && return true
    return false
end

function is_colon_call(node)
    iskind(node, K"call") || return false
    return any(iskind(child, K"Identifier") && child.text == ":"
               for child in node.children)
end

function space_after_comma(node)
    prev = move_left_to_leaf(node)
    next = move_right_to_leaf(node)
    if iskind(node, K",", K";")
        if !(is_whitespace(next) || iskind(next, K")", K"]", K"}", K",", K";") || iskind(prev, K"(", K"[", K"{"))
            if node.index > 1 && iskind(prev, K"Whitespace")
                # Swap ` ,` to `, `.
                node.kind, prev.kind = prev.kind, node.kind
                node.text, prev.text = prev.text, node.text
                invalidate_column_for_rest_of_row(prev)
            else
                insert_space!(node.parent, node.index + 1)
            end
        end
    end
    return
end

function space_around_binary_operator(node)
    parent = node.parent
    index = node.index
    index == 1 && return false
    # Only consider operator nodes.
    node_is_operator(node) || return false
    iskind(node, K".") && return false

    space_before = false
    space_node_before = nothing
    nonspace_before = false
    dot_before = false
    op_before = false
    for i in (index - 1):-1:1
        sibling = parent.children[i]
        if iskind(sibling, K"Whitespace", K"NewlineWs")
            space_before = true
            space_node_before = sibling
        elseif i == index - 1 && iskind(sibling, K".") && is_leaf(sibling)
            dot_before = true
        elseif i == index - 1 && node_is_operator(sibling)
            op_before = true
        else
            nonspace_before = true
            break
        end
    end

    op_before && return false

    space_after = false
    space_node_after = nothing
    nonspace_after = false
    equals_after = false
    comma_after = false
    op_after = false
    closing_after = false
    if !is_last_sibling(node)
        node′ = move_right_to_leaf(node)
        directly_after = true
        while true
            if directly_after && iskind(node′, K"=")
                equals_after = true
            elseif directly_after && node_is_operator(node′)
                op_after = true
            elseif iskind(node′, K"Whitespace", K"NewlineWs")
                space_after = true
                space_node_after = node′
            elseif iskind(node′, K",", K";", K"parameters")
                comma_after = true
            elseif iskind(node′, K")", K"]", K"}")
                closing_after = true
            else
                nonspace_after = true
                break
            end
            is_last_sibling(node′) && break
            node′ = move_right_to_leaf(node′)
            directly_after = false
        end
    end

    (nonspace_before && nonspace_after) || return false
    (comma_after || closing_after) && return false
    # Process .op when we get to op.
    iskind(node, K".") && op_after && return false

    node.text in ("^", "::", "//", "<:") && !space_before && !space_after && return false

    if node.text == "::" && space_before && !space_after
        # Accept this inside struct definitions. It occurs in the
        # wild.
        if iskind(node.parent, K"::") && iskind(node.parent.parent, K"block") && iskind(node.parent.parent.parent, K"struct")
            return false
        end
    end

    # Accept division without space if both arguments are literals.
    if node.text == "/" && !space_before && !space_after
        if is_literal(move_left(node)) && is_literal(move_right(node))
            return false
        end
    end

    next = move_right(node)
    if (iskind(node, K"=") && iskind(node.parent, K"=")
        && iskind(node.parent.parent, K"call", K"dotcall", K"parameters", K"macrocall", K"tuple", K"ref")
        && !space_before && !space_after)

        return true
    end

    add_space_before = false
    add_space_after = false
    remove_space_before = false
    remove_space_after = false

    if iskind(node, K":")
        if iskind(node.parent, K":")
            # Colon in using/import.
            if !space_after
                add_space_after = true
            end
        end
    elseif node.text == ":"
        if space_before || space_after
            if !space_before
                add_space_before = true
            end
            if !space_after
                add_space_after = true
            end
        end
    elseif node.text == "::"
        if !space_before || !space_after
            if space_before
                remove_space_before = true
            end
            if space_after
                remove_space_after = true
            end
        end
    elseif node.text in ("^", "//")
        # It's tempting to format `x ^2` to `x^2` rather than `x ^ 2`
        # but there's a whole can of worms related to `1 .^2`,
        # `1. ^2` etc.
        if !space_before || !space_after
            if !space_before
                add_space_before = true
            end
            if !space_after
                add_space_after = true
            end
        end
    else
        if !space_before
            add_space_before = true
        end

        if !space_after
            add_space_after = true
        end
    end

    @assert !(add_space_before && remove_space_before)
    @assert !(add_space_after && remove_space_after)

    add_space_after     && insert_space!(parent, index + equals_after + 1)
    remove_space_after  && remove_space!(space_node_after)
    add_space_before    && insert_space!(parent, index - dot_before)
    remove_space_before && remove_space!(space_node_before)

    return false
end

function space_after_comment(node)
    iskind(node, K"Comment") || return
    reference_text = node.text
    next = move_right(node)
    if is_root(next) || iskind(next, K"NewlineWs")
        node.text = rstrip(node.text, (' ', '\t'))
    end
    if contains(node.text, "\n")
        node.text = join((rstrip_line(line)
                          for line in eachsplit(node.text, '\n')),
                         '\n')
    end
    if node.text != reference_text
        invalidate_column_for_rest_of_row(node)
    end
end

function rstrip_line(line)
    suffix = ""
    if endswith(line, '\r')
        line = chopsuffix(line, "\r")
        suffix = "\r"
    end
    return rstrip(line, (' ', '\t')) * suffix
end

function space_before_kinds(node, kinds...)
    is_leaf(node) || return
    iskind(node, kinds...) || return
    node′ = move_left_to_leaf(node)
    while !is_root(node′) && isempty(node′.text)
        node′ = move_left_to_leaf(node′)
    end
    iskind(node′, K"Whitespace", K"NewlineWs") && return
    insert_space!(node.parent, node.index)
end

function space_after_kinds(node, kinds...)
    is_leaf(node) || return
    iskind(node, kinds...) || return
    node′ = move_right_to_leaf(node)
    while !is_root(node′) && isempty(node′.text)
        node′ = move_right_to_leaf(node′)
    end
    iskind(node′, K"Whitespace", K"NewlineWs", K";") && return
    insert_space!(node.parent, node.index + 1)
end

function insert_space!(node, index)
    insert_leaf_node!(node, index, K"Whitespace", " ")
    return
end

function remove_space!(node)
    # The code probably looks weird with a linebreak after an operator
    # that shouldn't have a space, but we don't remove linebreaks, so
    # just leave it. (Trailing space on a line is handled elsewhere.)
    iskind(node, K"NewlineWs") && return
    @assert iskind(node, K"Whitespace")
    remove_child!(node.parent, node.index)
    return
end

const operator_strings = let
    i1 = reinterpret(UInt16, JuliaSyntax.Kind("BEGIN_OPS"))
    i2 = reinterpret(UInt16, JuliaSyntax.Kind("END_OPS"))
    Set(string(kind)
        for kind in JuliaSyntax.Kind.(i1:i2)
        if !JuliaSyntax.is_error(kind))
end

function node_is_operator(node, require_leaf = true)
    !require_leaf || is_leaf(node) || return false
    if iskind(node, K"Identifier")
        return node.text in operator_strings
    end
    return JuliaSyntax.is_operator(kind(node))
end
