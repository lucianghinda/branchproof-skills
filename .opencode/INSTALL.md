# Installing Branchproof for OpenCode

This package provides one skill, `branchproof`, through the same dual API adapter used by RubyPowers: `setup` for OpenCode 2.x and `server` for OpenCode 1.18.29+. Both use the shared skill files and relative references.

## OpenCode 2.x: local package

Add the package directory to the `plugins` array in the target project's `opencode.json` or `opencode.jsonc`. Replace the example with the absolute path to this checkout's `gems/branchproof-skills` directory:

```json
{
  "plugins": ["/absolute/path/to/branchproof/gems/branchproof-skills"]
}
```

Restart OpenCode. Ask it to use the native `skill` tool to list skills and load `branchproof` (the skill ID is `branchproof`; there is no package namespace).

OpenCode accepts absolute local plugin directory paths in the `plugins` array. The path must be the package directory, not the `.js` entry file. See [OpenCode plugin loading](https://opencode.ai/v2/docs/build/plugins).

## OpenCode 1.x: copy the skill

OpenCode 1.x uses the singular `plugin` key for plugins. Its documented local plugin loading is from the OpenCode plugin directories; the documented file-URL loading of an external package directory is for OpenCode 2.x. For a local checkout on V1, install the skill through native skill discovery instead:

Copy the entire `skills/branchproof` directory from this package into the target project's `.opencode/skills/branchproof` directory. The resulting layout must include the references:

```text
your-project/
└── .opencode/
    └── skills/
        └── branchproof/
            ├── SKILL.md
            └── references/
                ├── reading-gaps.md
                └── supported-syntax.md
```

Restart OpenCode, then use the native `skill` tool to load `branchproof`. OpenCode 1.x also supports global skills under `~/.config/opencode/skills/branchproof/`; copy the same complete directory there for personal use. See [OpenCode Agent Skills](https://opencode.ai/docs/skills).

## Published installation

After this package is published, its Git repository can be installed by adding the following entry to `opencode.json` on OpenCode 2.x:

```json
{
  "plugins": [
    "branchproof-skills@git+https://github.com/lucianghinda/branchproof-skills.git"
  ]
}
```

For OpenCode 1.18.29+, use the singular `plugin` key after a published package is available:

```json
{
  "plugin": [
    "branchproof-skills@git+https://github.com/lucianghinda/branchproof-skills.git"
  ]
}
```

Until the package is published, use the local V2 package directory or native skill copy instructions above.

## Verify

Use the native `skill` tool to list available skills and load `branchproof`. Confirm the agent can read the linked reference documents when following the skill. API-mock tests can check plugin registration logic, but they do not replace a smoke test in a real supported OpenCode host.

The adapter API tests pass. An isolated OpenCode 2.1.3 smoke check read the configured package entry but returned empty plugin and skill registries, so live plugin loading is not yet verified. The native skill copy installation is available independently of the adapter.

## References

- [OpenCode 2.x plugin loading](https://opencode.ai/v2/docs/build/plugins)
- [OpenCode Agent Skills](https://opencode.ai/docs/skills)
