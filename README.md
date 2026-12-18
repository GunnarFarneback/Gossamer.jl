# Gossamer Julia Code Formatter

Gossamer is a Julia code formatter which gives your code a gossamer
touch of perfection.

To be more precise it does enforce commonly agreed formatting
conventions like space after comma, space around most operators, and a
sane indentation. But it does not strive for maximal uniformity and
generally assumes that the developers, for the most part, know what
they are doing when they write their code. The idea is to fix
mistakes, not to completely re-format the code or destroy carefully
made code layouts.

## Alternatives

If code uniformity is your primary goal, you are probably better
served by [Runic](https://github.com/fredrikekre/Runic.jl) or
[JuliaFormatter](https://github.com/JuliaEditorSupport/JuliaFormatter.jl),
where the former is intentionally not configurable and the latter
provides configurability and line-length sensitive formatting.

## Installation

Gossamer requires Julia 1.12 or later and is intended to be run as a
command line interface. Install the `gossamer` command line interface
with

```
using Pkg
Pkg.Apps.add(url = "https://github.com/GunnarFarneback/Gossamer.jl.git")
```

As is common for Julia Apps, you also need to have `~/.julia/bin` in
your `PATH`.

### Static Compilation

You can eliminate the startup latency by compiling Gossamer with

```
gossamer --self-compile
```

and restore it to a normal app installation with

```
gossamer --self-uncompile
```

This feature requires that Gossamer is installed with Julia 1.14.

**The compilation is done in a way that is not supported by `Pkg`.**

* On Linux compilation needs to be repeated after re-installing or
  updating the App.

* On Windows it is necessary to uncompile for an App update to become
  effective.

  * If the app is removed by `Pkg` while it is compiled, it will still
    be there and keep working.

## Usage

The command line options are documented in the [usage
instructions](docs/usage.md) and can also be found by running
`gossamer --help`. Single character flags can be collapsed. E.g. `-c
-d -v` can be shortened to `-cdv`.

The command line interface is compatible with Runic and JuliaFormatter
for common functionality.

## Examples

Format a single file and write the output to terminal:

```
gossamer src/Gossamer.jl
```

Check what changes `gossamer` would make to all Julia source files in
a directory, shown as a git diff:

```
gossamer -cdv src
```

## Formatting Rules

Gossamer *only* makes whitespace changes and, except for sometimes
adding empty lines, does not change where lines are broken.

The formatting rules documentation is split into two sections:

* [Inline space](docs/inline_space.md) - space around operators.
* [Indentation](docs/indentation.md) - space at the start of lines.
