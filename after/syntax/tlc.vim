" source locations, which <CR> and K follow (see after/ftplugin/tlc.lua)
syntax match tlcLocation /\v(\<@<=[^<>]+ )?[Ll]ine \d+, col\a* \d+ to line \d+, col\a* \d+ (of module|in) \w+/
highlight default link tlcLocation @markup.link.label.markdown_inline

" line prefixes printed by tlc (MP.java) and its parser (SANY.java, tla+.jj); a message has no end marker, so only its first line
syntax match tlcError /\v^(Error: |TLC Bug: |Warning treated as error: |\*\*\* Errors: \d|\*\*\*Parse Error\*\*\*|Lexical error |Semantic errors|Fatal errors ).*/ contains=tlcLocation
syntax match tlcWarning /\v^(Warning: |\*\*\* Warnings: \d|Warnings \(\d+\) during ).*/ contains=tlcLocation
highlight default link tlcError DiagnosticError
highlight default link tlcWarning DiagnosticWarn

syntax match tlcSuccess /^Model checking completed\. No error has been found\./
syntax match tlcState /^State \d\+:/ nextgroup=tlcLoop skipwhite
" how a liveness counterexample ends
syntax match tlcLoop /Stuttering$/ contained
syntax match tlcLoop /^Back to state.*/ contains=tlcLocation
" progress messages that say nothing about the result
syntax match tlcNoise /\v^(TLC2 Version |Running .*(Model-Checking|Simulation) with |Parsing file |Semantic processing of |Linting of |Starting\.\.\.|Comput(ing|ed) .*initial states|Finished computing |Implied-temporal checking|Checking .*temporal properties |Finished checking temporal |The average outdegree ).*/
syntax match tlcNoise /\v^  (Estimates of the probability|because two distinct states|calculated \(optimistic\)|based on the actual fingerprints).*/
highlight default link tlcSuccess DiagnosticOk
highlight default link tlcState Title
highlight default link tlcLoop Number
highlight default link tlcNoise Comment
