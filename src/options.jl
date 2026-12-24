using OptParse

const parser = record((check = flag("-c", "--check"),
                       diff = flag("-d", "--diff"),
                       help = flag("-h", "--help"),
                       inplace = flag("-i", "--inplace"),
                       lines = many(option("--lines", str("LINES"))),
                       output = optional(option(("-o", "--output"),
                                                str("OUTPUT"))),
                       stdin_filename = optional(option("--stdin-filename",
                                                        str("STDIN-FILENAME"))),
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
