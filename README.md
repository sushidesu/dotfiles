# dotfiles

Personal dotfiles for macOS, shared by machines with different roles:

- `laptop` — the MacBook
- `server` — the Mac mini: reached from the phone over Tailscale + mosh (Moshi), running agents inside herdr

## Setup

Install [Homebrew](https://brew.sh), clone to `~/.dotfiles` (the location is fixed; `.zshenv` and scripts depend on it), then bootstrap with the machine's role:

```sh
git clone https://github.com/sushidesu/dotfiles.git ~/.dotfiles
~/.dotfiles/scripts/bootstrap.sh <laptop|server>
```

`bootstrap.sh` records the role in `~/.config/dotfiles/role`, installs the tools declared by `roles/common` and `roles/<role>`, links the dotfiles, and installs mise and its tools. It is safe to rerun.

Both roles use mise for AWS CLI, gcloud and rclone. Bootstrap uses uv to install `~/.local/bin/python3.13` for gcloud. When migrating, check `whence -pa aws aws_completer gcloud` for older installers' entries in `~/.local/bin` or shell startup files.

Steps that need an account or a GUI stay manual:

- server: install the Tailscale app and sign in; pair with the Moshi app (`moshi-hook host setup`)

To push over SSH once keys are set up:

```sh
git -C ~/.dotfiles remote set-url origin git@github.com:sushidesu/dotfiles.git
```

## Layout

- Tools: CLI tools in `.config/mise/config.toml`; the rest per role in `roles/<role>/` (`Brewfile`, `install.sh`, shell inits in `zsh/`)
- Links: run `scripts/link.sh` after pulling new entries. It creates missing links and preserves existing files. Interactive zsh runs `scripts/link.sh --check` and prints warnings. Run the check directly for a nonzero exit on drift. Run `bash scripts/test-link.sh` to test in a temporary home.

## Agent configuration

| Agent | User instructions | Shared skills |
| --- | --- | --- |
| Codex | `~/.codex/AGENTS.md` | `~/.agents/skills/` |
| Pi | `~/.pi/agent/AGENTS.md` | `~/.agents/skills/` |
| Claude | `~/.claude/CLAUDE.md` | `~/.claude/skills/` |
| wclaude | `~/.claude-work/CLAUDE.md` | `~/.claude-work/skills/` |

Edit `home/AGENTS.md` for shared instructions. The work profile imports it and adds its own rules. The repository's top-level `AGENTS.md` and `CLAUDE.md` apply to this project.

To share a skill, add `.agents/skills/<name>/SKILL.md` to Git and run `scripts/link.sh`. Each agent owns its skills directory. Only individual tracked skills are linked, so Claude downloads and local tools can write their own files there. Pi settings under `.pi/agent/` also need to be tracked to be linked.

### Migrating from whole-directory links

1. Close the agents and back up `~/.dotfiles/.agents/skills`, including hidden and untracked files. Check the existing links with `ls -ld ~/.agents/skills ~/.claude/skills ~/AGENTS.md ~/CLAUDE.md`.
2. Move aside only the old symlinks pointing into this repository. Keep any real directories and files. Check `~/.claude-work/skills/` for old links to generated data such as `synced` and move those links aside too.
3. Run `scripts/link.sh`. Move `synced/` and `.trash/` from the repository into the personal `~/.claude/skills/` directory. Keep other untracked skills in their respective agents' directories. Check for name collisions before moving anything.
4. Run `scripts/link.sh --check` and review `git status` before restarting the agents.
