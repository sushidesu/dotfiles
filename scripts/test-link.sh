#!/bin/bash
# Exercise the installer in an isolated home with a real Git index.
set -euo pipefail

src=$(cd "$(dirname "$0")" && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME=$tmp
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
repo=$HOME/.dotfiles
link=$repo/scripts/link.sh
git init -q "$repo"
cd "$repo"
mkdir -p scripts home .claude-work .config/herdr .pi/agent .agents/skills/{shared,local}
cp "$src"/{link,colors}.sh scripts/
touch home/AGENTS.md .claude-work/CLAUDE.md .config/herdr/config.toml .pi/agent/settings.json
touch .agents/skills/{shared,local}/SKILL.md .pi/agent/auth.json
git add -f .agents/skills/shared/SKILL.md .pi/agent/settings.json

expect_failure() {
  if "$@" >/dev/null 2>&1; then
    echo "unexpected success: $*" >&2
    exit 1
  fi
}

# Refuse legacy roots before making any links.
mkdir -p "$HOME/.claude"
ln -s "$repo/.agents/skills" "$HOME/.claude/skills"
expect_failure "$link"
expect_failure "$link" --check
[[ ! -e "$HOME/.agents" ]]
unlink "$HOME/.claude/skills"
mkdir -p "$HOME/.claude/skills/synced/example"
touch "$HOME/.claude/skills/synced/example/SKILL.md"

expect_failure "$link" --check
"$link" >/dev/null
"$link" --check
output=$("$link")
[[ -z "$output" ]]
for root in .agents .claude .claude-work; do
  dir=$HOME/$root/skills
  [[ -d "$dir" && ! -L "$dir" ]]
  [[ "$dir/shared" -ef .agents/skills/shared ]]
  [[ ! -e "$dir/local" ]]
done
[[ ! -e "$HOME/.agents/skills/synced" && ! -e "$HOME/.claude-work/skills/synced" ]]
[[ -f "$HOME/.claude/skills/synced/example/SKILL.md" ]]
for file in .pi/agent/AGENTS.md .codex/AGENTS.md .claude/CLAUDE.md; do
  [[ "$HOME/$file" -ef home/AGENTS.md ]]
done
[[ "$HOME/.claude-work/CLAUDE.md" -ef .claude-work/CLAUDE.md ]]
[[ ! -e "$HOME/AGENTS.md" && ! -e "$HOME/CLAUDE.md" ]]
[[ "$HOME/.pi/agent/settings.json" -ef .pi/agent/settings.json ]]
[[ ! -e "$HOME/.pi/agent/auth.json" ]]

# Preserve a replaced file and a redirected skill, and report both.
unlink "$HOME/.codex/AGENTS.md"
echo local > "$HOME/.codex/AGENTS.md"
unlink "$dir/shared"
ln -s "$repo/.agents/skills/local" "$dir/shared"
"$link" >/dev/null
expect_failure "$link" --check
[[ $(cat "$HOME/.codex/AGENTS.md") == local && "$dir/shared" -ef .agents/skills/local ]]
mv .git scripts/index-backup
expect_failure "$link"
echo "link tests passed"
