import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const skillsDirectory = fileURLToPath(new URL('../../skills', import.meta.url));
const skillPath = fileURLToPath(new URL('../../skills/branchproof/SKILL.md', import.meta.url));

// This package owns one skill with plain, single-line frontmatter scalars.
// Keep that format checked in test/verify.rb rather than adding a YAML dependency.
function loadSkill() {
  const source = readFileSync(skillPath, 'utf8');
  const match = source.match(/^---\r?\n([\s\S]*?)\r?\n---\r?\n([\s\S]*)$/);
  const name = match?.[1].match(/^name: (branchproof)\r?$/m)?.[1];
  const description = match?.[1].match(/^description: (.+?)\r?$/m)?.[1];
  if (!name || !description) throw new Error(`Invalid Branchproof skill frontmatter: ${skillPath}`);
  return { id: name, name, description, path: skillPath, content: match[2] };
}

export default {
  id: 'branchproof',

  // OpenCode 2.x: use the original file path so relative references resolve.
  async setup(ctx) {
    const skill = loadSkill();
    await ctx.skill.transform((editor) => {
      if (!editor.get(skill.id)) editor.add(skill);
    });
  },

  // OpenCode 1.18.29+: native skill discovery reads the same directory.
  async server() {
    return {
      config: async (config) => {
        config.skills ??= {};
        config.skills.paths ??= [];
        if (!config.skills.paths.includes(skillsDirectory)) config.skills.paths.push(skillsDirectory);
      },
    };
  },
};
