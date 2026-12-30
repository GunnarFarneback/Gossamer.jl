using OptParse

const parser = record((check = flag("-c", "--check"),
                       diff = flag("-d", "--diff"),
                       diff_style = optional(option("--diff-style", str())),
                       help = flag("-h", "--help"),
                       inplace = flag("-i", "--inplace"),
                       lines = many(option("--lines", str())),
                       output = optional(option(("-o", "--output"), str())),
                       stdin_filename = optional(option("--stdin-filename",
                                                        str())),
                       verbose = flag("-v", "--verbose"),
                       version = flag("--version"),
                       self_compile = flag("--self-compile"),
                       self_uncompile = flag("--self-uncompile"),
                       files = many(arg(str("FILE")))))

function parse_options(args)
    return optparse(parser, args)
end

const usage_help = strip(replace(read(abspath(@__DIR__, "../docs/usage.md"),
                                      String),
                                 "```" => ""))
