# Branchproof skill

This standalone skill helps an agent inspect a Ruby project with Branchproof, identify decision and MC/DC coverage gaps, and add focused tests. It supports Branchproof `>= 0.12.1, < 0.14`, including the verified 0.13.0 release candidate. The 0.13.0 version is not assumed to be published.

## Install

Add a supported Branchproof release to the target project's Gemfile and bundle:

Branchproof 0.12.1 is currently available from source, ahead of its RubyGems release. Until it is published, use this Gemfile entry and run `bundle install`:

```ruby
gem "branchproof", git: "https://github.com/lucianghinda/branchproof.git", ref: "5b44a0c014ebf527650a6f45a77f19aede71d6f2", group: :test
```

After 0.12.1 is published, or when a later supported release is available:

```sh
bundle add branchproof --version '>= 0.12.1, < 0.14' --group test
```

Confirm the installed version and check setup:

```sh
bundle exec ruby -rbranchproof -e 'puts Branchproof::VERSION'
bundle exec branchproof doctor --format json
```

Run one analysis per evidence snapshot, then inspect that saved JSON at level 3. Level 1 skips minimum test-set calculations while retaining coverage analysis and supports detailed offline reports:

```sh
snapshot_dir="$(mktemp -d "${TMPDIR:-/tmp}/branchproof.XXXXXX")" || exit
test -d "$snapshot_dir" || exit
bundle exec branchproof analyze --level 1 --format json --output "$snapshot_dir/before.json"
bundle exec branchproof report "$snapshot_dir/before.json" --level 3 --view summary --top 5
```

For changed-file analysis, use a real base ref available in the repository:

```sh
snapshot_dir="$(mktemp -d "${TMPDIR:-/tmp}/branchproof.XXXXXX")" || exit
test -d "$snapshot_dir" || exit
bundle exec branchproof analyze --level 1 --changed-since origin/main --format json --output "$snapshot_dir/changed.json"
```

Replace `origin/main` with the verified base for your branch. The report JSON always contains full evidence. `--view`, `--top`, and `--focus` select terminal presentation and must not be combined with JSON output. See the skill's [supported syntax](skills/branchproof/references/supported-syntax.md) before constructing less common commands.

## Claude Code

Load this folder for a local session:

```sh
claude --plugin-dir /absolute/path/to/branchproof-skills
```

Or install it through the included local marketplace in Claude Code:

```text
/plugin marketplace add /absolute/path/to/branchproof-skills
/plugin install branchproof@branchproof-skills
```

Invoke `/branchproof:branchproof` or ask Claude to close Branchproof coverage gaps.

## Codex

Copy `skills/branchproof` into `.agents/skills/branchproof` in the project or `~/.agents/skills/branchproof` for personal use. Restart Codex and invoke `$branchproof`. The `.codex-plugin/plugin.json` manifest also packages the same skill for plugin distribution; follow your host's plugin installation flow.

## OpenCode

For local use, see [OpenCode installation](.opencode/INSTALL.md). OpenCode 2.x loads the local plugin package and exposes the skill as `branchproof`; ask OpenCode to use its native `skill` tool to load `branchproof`.

OpenCode 1.x users can install the skill directly by copying the complete `skills/branchproof` directory into `.opencode/skills/branchproof` in the target project. Keep the `references` directory beside `SKILL.md` so its relative links work.

## Verification

Run `ruby test/verify.rb` on Ruby 4.0+ with Node.js 22+ and npm available. To verify against a sibling Branchproof checkout:

```sh
env BRANCHPROOF_GEM_PATH=../branchproof ruby test/verify.rb
```

Otherwise the verifier uses an installed gem. `BRANCHPROOF_VERSION` selects an installed version. It checks package structure, OpenCode V1/V2 registration, and npm archive contents, then runs a real missing-rule/test/closure loop plus blocked preflight and changed-scope checks in a temporary project. CI builds and tests the pinned 0.12.1 source on Ruby 4.0; it will add published-version checks when 0.13.0 has an immutable release ref. Agent-host plugin installation is a separate manual check.

This folder is the standalone [branchproof-skills repository](https://github.com/lucianghinda/branchproof-skills).

## References

- [OpenAI plugin packaging](https://developers.openai.com/plugins/build/plugins)
- [Claude Code plugin manifest](https://code.claude.com/docs/en/plugins-reference)
- [Claude Code plugin marketplaces](https://code.claude.com/docs/en/plugin-marketplaces)
