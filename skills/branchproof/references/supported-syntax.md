# Measurement boundaries

Use the installed gem's usage guide and diagnostics for detailed support. The
reported `kind`, `context`, and `support_status` determine which criterion applies.

| Family | Examples | What is measured |
| --- | --- | --- |
| Boolean | if/unless/elsif, ternary, while/until, subjectless case, pattern guards, standalone logical operators | Decision, condition, MC/DC and decision-table obligations |
| Value guard | `value || raise(...)`, `value || return` | Truthiness of the guard predicate and choice to enter the right side |
| Alternatives | Subject case, case/in, safe navigation, conditional assignment, rescue, optional arguments, predicates, lookup, dispatch, iterators | Selection of supported paths, separately from MC/DC |

Prism determines precedence. NOT wraps Boolean operands; skipped operands are
not evaluated. Loop outcomes describe the predicate as written, including until.
Ternary outcomes describe the predicate, not the selected return value.

For guards, right-side entry does not prove successful completion of the right
side. For safe navigation, nil and false differ. A lookup returning nil cannot
distinguish a missing key from a stored nil. Dispatch coverage describes return
or exception, not library internals. Iterator and lazy callback observations
require execution; defining the callback is insufficient.

Eager bitwise `&`, `|`, and `^` add no truthiness decision obligations (Ruby's
integer zero is truthy). Unsupported syntax, unsafe predicates, data sections,
unsupported heredoc predicates, and limit overflows retain diagnostics/exclusions.
Branchproof 0.13.0 added fallback coverage inside interpolated heredocs.
Never interpret an excluded decision as covered, or expand the denominator by changing settings
without an explicit task to change measurement.

From 0.13.1, value fallbacks ending in an array, hash, or arrow lambda (such as
`items || []`) measure which operand supplied the value. Predicate uses remain
Boolean. Refresh snapshots after upgrading because affected decision IDs and
coverage denominators change.

Use supported serial local Minitest or RSpec execution. Rails boot, subprocesses,
parallel runners, reloaders, and custom runners can affect capture; doctor being
ready does not prove those execution paths are supported. Investigate diagnostics
before attempting test additions for absent evidence.
