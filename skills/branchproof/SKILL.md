---
name: branchproof
description: Use when finding missing Ruby decision coverage, writing tests for Branchproof gaps, or checking MC/DC and decision-table evidence on a branch.
---

# Branchproof

Close coverage gaps with tests that exercise real application behavior. Preserve application code, coverage thresholds, exclusions, and reachability settings; do not change them to make a gap disappear.

## Check compatibility and readiness

Run from the target project's root, using its bundle. This skill supports Branchproof **>= 0.12.1, < 0.13**, on CRuby >= 4.0. Check the installed version:

```sh
bundle exec ruby -rbranchproof -e 'puts Branchproof::VERSION'
bundle exec branchproof --help
bundle exec branchproof doctor --format json
```

There is no `branchproof --version` in 0.12.1. If unavailable or outside the supported range, report the version/setup mismatch before proceeding; do not install or upgrade dependencies without authorization. Doctor is static preflight, not proof that tests run. On `blocked`, stop the coverage loop and report the failed checks. Fix setup only within the user's authorized scope, then rerun doctor.

Use the project's configured source and test selections. If overriding, pass the same quoted source globs, `--test` globs, framework, include paths, and configuration to doctor and analyze. Read [supported syntax](references/supported-syntax.md) when interpreting exclusions or alternative coverage.

## Find, test, verify

1. Capture evidence in a fresh temporary path, preserving the command and exit code:

   ```sh
   bundle exec branchproof analyze --format json --output /tmp/branchproof-before.json
   bundle exec branchproof report /tmp/branchproof-before.json --view summary --top 5
   ```

   On a branch, add `--changed-since REF` to **analyze**, replacing REF with the verified comparison base (for example the merge base with the actual target branch). Do not assume `main` or use HEAD when the task concerns already committed branch changes. Changed scope captures tracked edits; disclose untracked sources and unavailable or empty scope.

   In 0.12.1 JSON is full evidence: **never combine `--format json` with `--view`, `--top`, `--focus`, or `--missing-only`**. Render the saved snapshot for ranked navigation without running tests again.

2. Read [reading gaps](references/reading-gaps.md). Require a passing, finalized, complete baseline before claiming coverage. Inspect the source and nearby tests for a ranked gap. Treat suggested counterparts as candidates, not proof of feasible inputs.
3. Add one focused test per feasible missing rule, condition witness, or alternative. Assert application behavior, following the project's test conventions. Do not force independent values for coupled expressions such as `x && x`. Record infeasibility with a source-based explanation; uncertain cases remain unresolved.
4. Run the relevant tests, then rerun the same analyze selection, base, and policy into a **new** snapshot (for example `/tmp/branchproof-after.json`). Render its summary. Confirm the specific obligation closed in fresh evidence; a passing test or exit 0 alone is insufficient. Recheck broader configured tests before claiming project-wide closure.
5. Continue through feasible gaps in the requested scope. Stop retrying a gap when evidence is unchanged and no new testable hypothesis remains. Report closed gaps with test locations, remaining gaps, justified infeasibility, unsupported decisions, scope, and commands/results.
