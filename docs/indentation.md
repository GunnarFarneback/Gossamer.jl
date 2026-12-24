# Gossamer Formatting Rules

## Indentation

Gossamer's approach to indentation is that it should be *sane* but
that it is the user who controls where to place the newlines. Newlines
are never removed and rarely added. When they are added it is only to
insert a new empty line where the indentation otherwise would be
misleading.

In general there is one primary indentation that is preferred but in
most cases there are additional secondary indentations that are also
accepted. This can sometimes lead to surprising result when formatting
code for the first time or after large refactorizations. In those
cases you may want to enforce use of primary indentation only. (Not
yet implemented.)

Gossamer currently only supports a basic indent step of 4. This might
be relaxed in the future.

### Block Constructions

Blocks are indented by a basic indent step for each nesting level.

```
for x in X
    if x == 0
        break
    end
end
```

`elseif`, `else`, `catch` and `finally` lines are dedented so all
inner blocks stay at the same indentation level.

```
if x == 0
    y = 1
elseif x == 1
    y = 2
else
    y = 3
end
```

```
try
    f()
catch e
    g(e)
finally
    h()
end
```

### Multiline Calls

Function calls where the arguments are split into multiple lines can
be indented either with hanging indentation or left indentation.

If the first argument is one the same line as the function, the
primary indentation is hanging indentation.

```
frobnicate(x,
           y)
```

If there is a newline before the first argument, the primary
indentation is left indentation with a basic indent step, and if the
closing parenthesis is on a separate line, it is dedented.

```
frobnicate(
    x,
    y
)
```

In both cases the opposite indentation option is accepted as a
secondary indentation, but is not recommended.

```
frobnicate(x,
    y)
```

### Arrays and Tuples

Arrays and tuples are indented by the same principles as multiline
function calls.

```
values = [1,
          2]
```

or

```
values = [
    1,
    2
]
```

### Assignments and Short Form Function Definitions

Both these follow the same principles as multiline function calls.

```
value = 1 +
        2
```
or
```
frobnicate(x, y) =
    x + y
```

### `let` Expressions

`let` is indented with hanging indentation for the first block and a
basic indent step for the second block

```
let x = 1,
    y = 2

    println(x + y)
end
```

These indentations may be equal, unless the result is assigned.

```
z = let x = 1,
        y = 2
    x + y
end
```

As a secondary indentation, the whole expression can be hanging on the
assignment.

```
z = let x = 1,
        y = 2

        x + y
    end
```

### Assigning the Value of Block Expressions

Other assignments of block expressions follow the same principles as `let`.

```
z = if x == 1
    x + y
end
```

### Comprehensions and Generators

Both hanging and left indent is supported for multiline comprehensions
and generators. Which is primary and secondary is decided by whether
the expression opens with a newline. Recommended style is to place
`for` and `if` at the start of a line rather than at the end.

```
d = Dict(x => y
         for x in X,
             y in Y
         if x < y)
```

### Ternary Operator

Ternary expressions can be line split in many different ways and
Gossamer accepts many reasonable indentations. Recommended and primary
indentation is to hang on `?`

```
y = (x < 1) ? false :
              true
```

and in the case of nested ternaries, to hang on the start of the expression.

```
y = (x < 1) ? 1 :
    (x < 2) ? 2 :
    (x < 3) ? 3 :
              4
```

### Comments

Comments at the start of lines are normally indented in the same way
as code at the same position would be. The exceptions are comments
starting in the first column and multi-line comments. Those keep their
existing indentation. Code within a comment is never re-indented.

### Multiline Strings and Command Literals

Multiline string and multiline command literals keep their existing
indentation. Code inside inside comments, including docstrings, is
never re-indented.

### Modules

Primary indentation inside a module is not to indent. Secondary
indentation is a basic indent step.

### Imports

`import` and `using` have primary indentation based on whether the
first import happens on the same line.

```
import x,
       y
```

```
using MyPackage:
    x,
    y
```

```
import
    X: x,
       y
```

As usual the opposite indentation is accepted as a secondary indentation.

### Underindentation

This nested expression has the primary indentation

```
return esc(quote
        :x
    end)
```

but underindenting it as

```
return esc(quote
    :x
end)
```

is accepted as a secondary indentation.

Should the closing tokens be split on different lines (not
recommended), they end up on the same indentation level.

```
return esc(quote
    :x
end
)
```

### Newline Insertion

If subsequent lines end up at the same level of indentation despite
belonging to semantically different blocks, an empty line is inserted.

```
for x in X,
    y in Y
    f(x, y)
end
```

is changed to

```
for x in X,
    y in Y

    f(x, y)
end
```

### Newline Conventions

Both LF and CRLF are supported and respected on a line by line
basis. An inserted empty line inherits the newline convention from the
previous line.

### Tab Indentation

Indentation by tabs is not recognized or supported and no attempt is
made to guess what tabs mean. On input a tab counts as a single space
and output indentation only uses normal space.

### Other Space and Overindentation

Other space characters than normal space and tab are retained and are
not considered indentation, and the same holds for normal space and
tabs appearing after such characters.

This makes it possible to overindent code. For example

```
y[i, j] = ((1 - α) * (1 - β) * x[i1, j1] +
           (1 - α) *    β    * x[i1, j2] +
           _  α    * (1 - β) * x[i2, j1] +
           _  α    *    β    * x[i2, j2])
```

keeps the formatting if the characters shown as underscore are "other"
space characters. It is recommended to use the standard non-breaking
space (unicode `U+00A0 NO-BREAK SPACE`) for this purpose.
