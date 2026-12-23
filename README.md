# dotfiles

Personal macOS configuration for a MacBook (`laptop`) and a Mac mini (`server`).

## Setup

Install [Homebrew](https://brew.sh) and clone the repository to the required path, `~/.dotfiles`.

```sh
git clone https://github.com/sushidesu/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
```

- **MacBook** — Run `./scripts/bootstrap.sh laptop`.
- **Mac mini** — Run `./scripts/bootstrap.sh server`. Install Tailscale, sign in, then run `moshi-hook host setup` to pair with Moshi.

## Updating dotfiles

Edit linked files in `~/.dotfiles`. After pulling or adding new link targets, run `./scripts/link.sh` from the repository root. It creates missing links and preserves existing files. Interactive zsh runs `./scripts/link.sh --check` at startup and warns about missing or replaced links.

Add CLI tools to `.config/mise/config.toml`. For tools outside mise, use `roles/common/` or `roles/<role>/`.

### agent-browser

両方の Mac で、mise が npm 版の CLI を、`agent-browser install` が Chrome をインストールします。操作手順は `home/AGENTS.md` から CLI 同梱のガイドを参照するため、`agent-browser/SKILL.md` の個別インストールは不要です。

既存の Mac では、[旧リンクの移行](#migrating-from-whole-directory-links)時に、CLI のガイドを案内するだけの古い `agent-browser/SKILL.md` と、それを指すリンクは退避したままにします。移行後、次を実行します。

```sh
mise install npm:agent-browser
mise exec -- agent-browser install
mise which agent-browser
mise exec -- agent-browser skills get core
```

`mise which` のパスに `installs/npm-agent-browser/` が含まれ、ガイドが表示されたら、使っていない旧版だけを削除できます。Homebrew 版は `brew uninstall agent-browser`、npm グローバル版はインストールした Node.js 環境で `npm uninstall -g agent-browser` を使います。

## Agent configuration

Edit `home/AGENTS.md` for shared instructions. The work profile imports it and adds rules from `.claude-work/CLAUDE.md`.
To share a skill, add `.agents/skills/<name>/SKILL.md` to Git and run `./scripts/link.sh`.

| Agent | User instructions | Shared skills |
| --- | --- | --- |
| Codex | `~/.codex/AGENTS.md` | `~/.agents/skills/` |
| Pi | `~/.pi/agent/AGENTS.md` | `~/.agents/skills/` |
| Claude | `~/.claude/CLAUDE.md` | `~/.claude/skills/` |
| wclaude | `~/.claude-work/CLAUDE.md` | `~/.claude-work/skills/` |

### Migrating from whole-directory links

1. Close the agents and back up `~/.dotfiles/.agents/skills/`, including hidden and untracked files.
2. Inspect `~/.agents/skills`, `~/.claude/skills`, `~/AGENTS.md` and `~/CLAUDE.md` with `ls -ld`. Move aside only symlinks into this repository. Also move aside any links to generated data such as `synced` under `~/.claude-work/skills/`.
3. Run `./scripts/link.sh`. Move any `synced/` and `.trash/` from `.agents/skills/` into `~/.claude/skills/` and other untracked skills into their agents' directories. Preserve existing files at each destination.
4. Run `./scripts/link.sh --check` and review `git status` before restarting the agents.
