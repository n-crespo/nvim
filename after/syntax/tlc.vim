" source locations, which <CR> and K follow (see after/ftplugin/tlc.lua)
syntax match tlcLocation /\v(\<@<=[^<>]+ )?[Ll]ine \d+, col\a* \d+ to line \d+, col\a* \d+ (of module|in) \w+/
highlight default link tlcLocation @markup.link.label.markdown_inline

" line prefixes printed by tlc (MP.java) and its parser (SANY.java, tla+.jj); a message has no end marker, so only its first line
syntax match tlcError /\v^(Error: |TLC Bug: |Warning treated as error: |\*\*\* Errors: \d|\*\*\*Parse Error\*\*\*|Lexical error |Semantic errors|Fatal errors ).*/ contains=tlcLocation
syntax match tlcWarning /\v^(Warning: |\*\*\* Warnings: \d|Warnings \(\d+\) during ).*/ contains=tlcLocation
highlight default link tlcError DiagnosticError
highlight default link tlcWarning DiagnosticWarn
