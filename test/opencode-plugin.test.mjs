import assert from 'node:assert/strict';
import { readFileSync, existsSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { test } from 'node:test';

const root = process.env.BRANCHPROOF_PACKAGE_ROOT || fileURLToPath(new URL('../', import.meta.url));
const manifest = JSON.parse(readFileSync(resolve(root, 'package.json'), 'utf8'));
const module = await import(pathToFileURL(resolve(root, manifest.main)));
const plugin = module.default;
const skillPath = resolve(root, 'skills/branchproof/SKILL.md');
const source = readFileSync(skillPath, 'utf8');
const body = source.slice(source.indexOf('\n---\n') + '\n---\n'.length);

test('package entry exports both OpenCode APIs and matches the other hosts', () => {
  assert.deepEqual(Object.keys(module), ['default']);
  assert.equal(plugin.id, 'branchproof');
  assert.equal(typeof plugin.setup, 'function');
  assert.equal(typeof plugin.server, 'function');
  assert.equal(manifest.type, 'module');
  assert.equal(manifest.exports['.'], `./${manifest.main}`);
  for (const host of ['codex', 'claude']) {
    const other = JSON.parse(readFileSync(resolve(root, `.${host}-plugin/plugin.json`), 'utf8'));
    assert.equal(manifest.version, other.version);
  }
});

test('V2 registers the original skill and its reference base from any working directory', async () => {
  const skills = new Map();
  const editor = {
    get: (id) => skills.get(id),
    add: (skill) => {
      assert.ok(!skills.has(skill.id), 'duplicate registration');
      skills.set(skill.id, skill);
    },
  };
  const ctx = { skill: { transform: async (fn) => fn(editor) } };
  await plugin.setup(ctx);
  await plugin.setup(ctx);
  assert.equal(skills.size, 1);
  const skill = skills.get('branchproof');
  assert.equal(skill.name, 'branchproof');
  assert.equal(skill.path, skillPath);
  assert.equal(skill.content, body);
  assert.match(skill.description, /Branchproof/);
  assert.ok(!skill.content.startsWith('---'));
  const links = [...skill.content.matchAll(/\]\((references\/[^)]+)\)/g)];
  assert.equal(links.length, 2);
  for (const [, target] of links) assert.ok(existsSync(resolve(dirname(skill.path), target)));
});

test('V2 preserves an existing project skill', async () => {
  const existing = { id: 'branchproof', content: 'Project override' };
  await plugin.setup({ skill: { transform: async (fn) => fn({
    get: () => existing,
    add: () => assert.fail('must preserve the project skill'),
  }) } });
  assert.equal(existing.content, 'Project override');
});

test('V1 discovers the shared directory without losing paths or duplicating them', async () => {
  const hooks = await plugin.server({});
  assert.deepEqual(Object.keys(hooks), ['config']);
  const empty = {};
  await hooks.config(empty);
  assert.deepEqual(empty.skills.paths, [resolve(root, 'skills')]);
  const config = { skills: { paths: ['/project/skills'], urls: ['https://example.invalid/skills'] } };
  await hooks.config(config);
  await hooks.config(config);
  assert.deepEqual(config.skills.paths, ['/project/skills', resolve(root, 'skills')]);
  assert.deepEqual(config.skills.urls, ['https://example.invalid/skills']);
});
