import { existsSync } from "node:fs";
import { homedir } from "node:os";
import { dirname, join } from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

// Pi discovers project `.agents/skills/` but not Claude Code's `.claude/skills/`.
// Mirror Pi's `.agents/skills` rule: walk from cwd through its ancestors,
// stopping at the repository root, so repos shared with Claude Code users work as-is.
// The walk never reaches $HOME: `~/.claude/skills` holds personal skills, not project ones,
// and they are already served from `~/.agents/skills`.
function findClaudeSkillDirs(cwd: string): string[] {
	const home = homedir();
	const dirs: string[] = [];
	let dir = cwd;
	while (dir !== home) {
		const skillsDir = join(dir, ".claude", "skills");
		if (existsSync(skillsDir)) dirs.push(skillsDir);

		// `.git` is a directory in a normal checkout and a file in a worktree.
		const isRepoRoot = existsSync(join(dir, ".git"));
		const parent = dirname(dir);
		if (isRepoRoot || parent === dir) break;
		dir = parent;
	}
	return dirs;
}

export default function claudeSkills(pi: ExtensionAPI) {
	pi.on("resources_discover", (event) => ({
		skillPaths: findClaudeSkillDirs(event.cwd),
	}));
}
