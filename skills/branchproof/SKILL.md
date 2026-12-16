---
name: branchproof
description: Use when finding missing Ruby decision coverage, writing tests for Branchproof gaps, or checking MC/DC and decision-table evidence on a branch.
---

# Branchproof

Close coverage gaps with tests that exercise real application behavior. Preserve application code, coverage thresholds, exclusions, and reachability settings; do not change them to make a gap disappear.

## Check compatibility and readiness

Run from the target project's root, using its bundle. This skill supports Branchproof **>= 0.12.1, < 0.15** on CRuby >= 4.0. Check the installed version and project setup.

```sh
bundle exec ruby -rbranchproof -e 'puts Branchproof::VERSION'
bundle exec branchproof --help
bundle exec branchproof doctor --format json
```

There is no `branchproof --version` in 0.12.1. If unavailable or outside the supported range, report the version/setup mismatch before proceeding; do not install or upgrade dependencies without authorization. Doctor is static preflight, not proof that tests run. On `blocked`, stop the coverage loop and report the failed checks. Fix setup only within the user's authorized scope, then rerun doctor.

Use the project's configured source and test selections. If overriding, pass the same quoted source globs, `--test` globs, framework, include paths, and configuration to doctor and analyze. Read [supported syntax](references/supported-syntax.md) when interpreting exclusions or alternative coverage.

Before analyzing, confirm doctor's `selection` has the intended source and test patterns and expected nonzero file counts. Check those patterns against the project's test layout; readiness alone does not mean the selection is complete. Keep the configured suite unless the task calls for a narrower scope. If you override it, state why and use the exact same selection for every run. In saved JSON, check `source_inventory.source_units[].relative_path` and `run_metadata.test_files` against expected paths; report any mismatch.

## Choose the reporting interface

Branchproof 0.14.0 adds a compact interface. Check the installed help for
`check`, `gaps`, `explain` and `verify`. If all four are available, you can
use them with the same selection and verified base. On earlier versions,
follow the full workflow under “Find, test, verify”.

- In steps 1 and 4, replace the analysis command with
  `bundle exec branchproof check --save "$snapshot_dir/before.json" --json`.
  Use a fresh `after.json` for step 4. Run only one command per snapshot.
- Read `complete`, baseline status, policies, diagnostics and scope before
  choosing a case. Use `bundle exec branchproof gaps "$snapshot_dir/before.json" --json`
  and `bundle exec branchproof explain ID "$snapshot_dir/before.json" --json`
  offline. Rows are samples. Use the saved file for full evidence.
- After checking the new selection, run
  `bundle exec branchproof verify "$snapshot_dir/before.json" "$snapshot_dir/after.json" --json`.
  Exit 1 can mean partial progress. Report remaining and regressed decisions.
  Exit 2 means the comparison could not establish closure. Never pass compact
  stdout as a saved report.

## Find, test, verify

1. Capture evidence in a unique temporary directory. Analyze runs the test suite. Level 1 still records coverage analysis but skips minimum test-set calculations:

   ```sh
   snapshot_dir="$(mktemp -d "${TMPDIR:-/tmp}/branchproof.XXXXXX")" || exit
   test -d "$snapshot_dir" || exit
   if bundle exec branchproof analyze --level 1 --format json --output "$snapshot_dir/before.json"; then analyze_status=0; else analyze_status=$?; fi
   printf 'analyze exit: %s\n' "$analyze_status"
   ```

   On a branch, add `--changed-since REF` to **analyze**, replacing REF with the verified comparison base (for example the merge base with the actual target branch). Do not assume `main` or use HEAD when the task concerns already committed branch changes. Changed scope captures tracked edits; disclose untracked sources and unavailable or empty scope.

   JSON is full evidence: **never combine `--format json` with `--view`, `--top`, `--focus`, or `--missing-only`**. Level 1 skips minimum test-set calculations, so do not treat absent minima as missing coverage.

2. Require a passing, finalized, complete baseline before claiming coverage. Use `bundle exec branchproof report "$snapshot_dir/before.json" --level 3 --view summary --top 5` and its saved evidence to inspect gaps, conditions, and reaching tests. Change report views, focus, or ranking against that same file; do not analyze again just to navigate evidence. Treat suggested counterparts as candidates, not proof of feasible inputs. Read [reading gaps](references/reading-gaps.md) when interpreting an obligation.
3. Add one focused test per feasible missing rule, condition witness, or alternative. Assert application behavior, following the project's test conventions. Do not force independent values for coupled expressions such as `x && x`. Record infeasibility with a source-based explanation; uncertain cases remain unresolved.
4. After changing tests, analyze once into a new snapshot with the same selection, base, and policy. A separate test command is optional; use the project's runner only when it gives faster feedback. Check the new baseline, diagnostics, selected paths, failures, and skips, then report that saved snapshot at level 3 to confirm the obligation closed. Recheck broader configured tests before claiming project-wide closure.
5. Continue through feasible gaps in the requested scope. Stop retrying a gap when evidence is unchanged and no new testable hypothesis remains. Report closed gaps with test locations, remaining gaps, justified infeasibility, unsupported decisions, scope, and commands/results.
