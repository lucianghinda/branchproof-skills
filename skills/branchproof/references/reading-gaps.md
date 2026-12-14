# Reading Branchproof gaps

## Trust the run first

Doctor JSON has `status: ready|blocked`, `checks`, `selection`, and `limitations`.
It exits 0 for ready and 2 for blocked; it does not run tests or verify app boot.

Analyze/report exit codes:

| Exit | Meaning | Next step |
| --- | --- | --- |
| 0 | Valid evidence with passing baseline and requested policy | Inspect obligations; coverage can still be missing when no threshold requires it |
| 1 | Failed tests or failed coverage policy | Inspect `baseline`, diagnostics, and policy before interpreting gaps |
| 2 | Invalid usage, error, incomplete or unavailable evidence/policy | Resolve the reported cause; do not claim closure |

Require `baseline.status == "PASSED"`, finalized evidence, and complete run
metadata. Inspect `completeness`, `diagnostics`, and policy availability. A failed
or incomplete run supplies lower bounds, not proof of missing behavior. Unsupported
decisions remain visible but outside denominators. An empty selection is not success.

## Navigate full JSON

The supported release has no JSON summary/gaps view. The saved report contains
`schema_version`, `tool_version`, `source_inventory`, `baseline`, `observations`,
`analysis`, `metrics`, `diagnostics`, `completeness`, `coverage_policy`, and
`run_metadata`. Changed runs additionally contain `changed_scope` and
`changed_coverage` (and changed policy when configured). Do not invent a `gaps` key.

Use `report SNAPSHOT --level 3 --view summary --top 5` to rank and explain that exact
snapshot. Top limits each displayed list; it does not filter evidence or prove
that hidden gaps are closed. Ranking prioritizes unexecuted decisions, then
missing obligations; it is a count, not business-risk scoring.

Match each `source_inventory.decisions[].source_id` to the corresponding
`source_inventory.source_units[].source_id` for the file's `relative_path`.
The inventory decision gives the line, column, expression, support status, kind
and context. Match its `id` to `analysis.decisions[].decision_id` for condition evidence and
`decision_table` for rule obligations. `observations` contains runtime vectors
and test attribution; reuse reaching test locations to find a suitable test home.
If a schema differs, inspect it and the installed documentation rather than
assuming these paths still apply.

## Interpret obligations

- A missing decision-table rule is an unobserved required evaluation path. Its
  `conditions` use `true`, `false`, and `dont_care`; `coverage: missing` denotes
  missing evidence. `missing_rules` is a count. Impossible rules are separate
  from required missing rules; don't demand tests for proven impossible rules.
- `NOT_PROVEN` MC/DC means no qualifying independence witness pair was found.
  Seeing each condition both true and false is not sufficient: one condition
  must independently change the decision outcome. Use the report's explanation
  and observed vectors to choose its counterpart.
- In vectors, `T` and `F` are observed truth values; `-`/JSON null means skipped,
  not false. For `left && right`, `[TT]` and `[F-]` do not prove `right`; `[TF]`
  is needed. Do not evaluate skipped predicates just to populate a vector.
- Counterparts are candidates. For stable `x && x`, independent `FT`/`TF` values
  cannot be supplied. Verify coupling, state changes and side effects before
  declaring infeasibility. Never rewrite production expressions for coverage.
- Alternative coverage tracks selected paths in non-Boolean decisions. A
  selection marker is not the truthiness of the returned application value.

After adding tests, compare the same location/obligation in fresh evidence.
Report both observed closure and any remaining MC/DC gaps: closing rule coverage
alone does not establish every criterion. Keep tests that assert real behavior,
even when another obligation remains infeasible.
