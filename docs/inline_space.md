# Gossamer Formatting Rules

## Inline Space

The primary rules are

1. Comma and semicolon should be followed by a space.

2. Binary operators should be surrounded by space on both sides.

3. Keywords should be surrounded by space on both sides.

4. Extra space is retained on the assumption that it is intentional.

5. Comments and string contents, including docstrings, are not touched.

Most of these, especially 2, have exceptions. These are further
discussed in separate sections. In this context a newline counts as
space.

### Comma and Semicolon

Comma and semicolon should be followed by space, e.g.
```
function f(x, y; a = 1)
```
and if missing it will be added.

---

If there is additional space, e.g.
```
f(x , y)
f(x,  y)
```
it will not be removed, on the assumption that it is intentional,
e.g. for vertical alignment.

---

The special case of space before but not after comma is assumed to be
a transposition mistake and is swapped. E.g.

```
f(x ,y)
```
is changed to
```
f(x, y)
```

#### Exceptions

A semicolon directly after a parenthesis is not required to be
followed by a space, although it is recommended. E.g.
```
(;x = 1)
```
is not changed.

---

Similarly a comma can be directly followed by a closing parenthesis,
although the recommendation is not to have a comma at all in that
case. E.g.

```
[1, 2,]
```

---

Additionally comma spacing rules are sometimes inhibited together with
other spacing rules inside keyword arguments. This is discussed later.

### Binary Operators

The primary rule is that binary operators should be surrounded by
space on both sides and in most cases space will be added to enforce
that. There are some exceptions where it is preferred not to have
surrounding space but symmetric surrounding space will never be
removed.

#### `^` `.^`, `//`, and `.//`

No surrounding space is accepted and in many cases preferred. With
asymmetric space, the missing space will be added. Notice that
removing asymmetric space from `1 .^2` would result in a syntax error.

#### `<:`

No surrounding space is accepted but not preferred. With asymmetric
space, the missing space is added.

#### `::`

No surrounding space is accepted and preferred. With asymmetric space,
the present space will be removed. As an exception, inside struct
definitions, space before but not after is accepted and will not be
changed. Example:
```
struct S
    x   ::Int
    yz  ::Float32
end
```

#### `/`

Surrounding space is preferred and enforced in most cases. As an
exception, no surrounding space is accepted if both arguments are
literal numbers, e.g. `1/2`.

#### `=`

In normal use for assignment, surrounding space is preferred and
enforced. When used for keyword arguments and in named tuples, no
space is accepted but not preferred. With asymmetric space, the
missing space is added.

There is no enforcement that keyword argument spacing is consistent,
even within the same call.

*When a keyword argument is used without spaces, formatting checks are
 inhibited for the value expression.*

Example:
```
f(; x=y+1)
```
is not changed to
```
f(; x=y + 1)
```

#### `:`

When used for `import`/`using`, space after is enforced. Space before
is accepted but not preferred.

When used for ranges, no surrounding space is accepted and in most
cases preferred. With asymmetric space, the missing space is added.

### Keywords

Keywords should be surrounded by space on both sides. Usually this
happens automatically due to syntax rules but in a few cases when it
doesn't, it is enforced.

Example:

```
f()do x
end

if(true)
end
```

is changed to

```
f() do x
end

if (true)
end
```

In the latter case it is preferred to just remove the parentheses, but
that transformation is outside the scope of Gossamer.

### Extra Space

Extra inline space is retained on the assumption that it is
intentional, e.g. to line up multiple lines vertically.

Example:

```
x   = 1
yz  = 2
abc = 3
```

There is no verification of vertical alignment. Space is never added
or removed to try to improve vertical alignment.

A second rationale for retaining extra space is that, even if it is
there by mistake, it is generally less disturbing than missing space.

### Comments and Strings

Whitespace inside comments, strings, and command strings (backticks)
is never modified. This includes newlines and trailing space at the
end of a line. As a special case, code inside a docstring is not
formatted.
