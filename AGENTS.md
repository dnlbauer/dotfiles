# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

Personal dotfiles managed with [chezmoi](https://chezmoi.io). This directory (`~/.local/share/chezmoi`) is chezmoi's *source* directory — files here use chezmoi's naming conventions and are rendered/installed into `$HOME` on the target machine, they are not consumed directly from this path.

**Use the `chezmoi` skill (`.claude/skills/chezmoi-skill/SKILL.md`) for any work in this repo.** It covers chezmoi's source-file naming conventions (`dot_`, `private_`, `executable_`, `.tmpl`), machine-specific templating patterns, the required `chezmoi apply --refresh-externals --force` flags, `.chezmoiremove`/`.chezmoiexternal.toml`, and troubleshooting — invoke it rather than re-deriving this from scratch.

## Commands

Preview and apply changes (run from anywhere; chezmoi finds the source dir automatically):

```bash
chezmoi diff                                  # preview pending changes before applying
chezmoi apply --refresh-externals --force     # apply — always use both flags (force avoids interactive prompts Claude can't answer)
chezmoi cat <file>                            # preview a rendered template's output
chezmoi execute-template '{{ .chezmoi.os }}'  # test a template snippet in isolation
chezmoi re-add <file>                         # pull an edited target file back into the source dir
chezmoi status                                # what's pending
```

Syncing to git (per README.md):

```bash
chezmoi cd            # cd into the source dir (this repo)
git add --all && git commit && git push
chezmoi update        # pull + apply on another machine
```

There is no build, lint, or test suite — this is a config repo. "Testing" a change means `chezmoi diff`/`chezmoi cat` to check rendering, then `chezmoi apply --refresh-externals --force` and exercising the shell/tool it affects.

## Architecture

- **`run_onchange_before_NN_*.sh`** — idempotent setup scripts chezmoi re-runs whenever their content hash changes, in numeric order (`0` installs apt packages, `1` sets zsh as default shell and installs antidote, `20`+ install individual tools: fzf, diff-so-fancy, vim-plug, tmux plugin manager, lazygit, fonts, nbdime, git-bug on private machines only). New machine-setup steps should follow this pattern: a numbered `run_onchange_before_*.sh` with `set -euo pipefail` and an existence check so re-runs are no-ops.
- **`run_onchange_after_30_skillshare.sh.tmpl`** (private machines only): agent skills are not tracked here. They live in the skillshare repo (`ssh://git@git.dbauer.me:2222/bauer/agent-skills.git`, checked out at `~/.config/skillshare`). The script installs the skillshare binary to `~/.local/bin`, then, if `~/.config/skillshare/config.yaml` is missing, runs `skillshare init --remote ...`. That clones the repo and syncs the skills to every AI tool it detects, so targets are never hardcoded. It's `after` because it needs the SSH config. Afterwards, update with `skillshare pull`, and add tools installed later with `skillshare init --discover`.
- **`.chezmoi.toml.tmpl`** — chezmoi's own config template. Interactively prompts once for `github_email`/`machineClass` on a real terminal; when non-interactive (`stdinIsATTY` false), `CODESPACES` is set, or `.chezmoi.username` is `vscode` — auto-detected as `ephemeral`, overridable via `CHEZMOI_EPHEMERAL` — it skips prompting and instead reads `CHEZMOI_GITHUB_EMAIL` (may be left empty) and `CHEZMOI_MACHINE_CLASS` (defaults to `public`). `ephemeral` is written to `[data]` alongside `machineClass`/`github_email` and gates lifecycle-only setup (fonts — see `run_onchange_before_25_fonts.sh.tmpl`). `chezmoi apply` never auto-commits/pushes to this repo on any machine; sync manually per the Commands section below.
- **Operating system vs. machine class**: two independent switches. `.chezmoi.os` decides which files make sense, `machineClass` only decides whether private data is included, so a work PC is Windows + `public` and the home PC Windows + `private`. Don't add an OS as a machine class.
- **Windows**: `.chezmoiignore` uses an allowlist there: everything is ignored unless listed with `!`, so a new file only reaches Windows when added to that list. `!` always beats an ignore, so private-only entries must stay inside the `machineClass` condition of that block. Windows setup scripts are `*.ps1`, ignored elsewhere, and run without the user's profile.
- **PowerShell profile** (Windows): `private_dot_config/powershell/profile.ps1` only holds the `claude`/`codex`/`copilot` resume wrappers from `dot_aliases`. `run_onchange_after_40_powershell_profile.ps1` appends a line to `$PROFILE` that loads it, leaving the rest of that file alone; it looks the path up because Documents may be redirected to OneDrive. The profile must work in Windows PowerShell 5.1 and 7, stay ASCII, and be silent, since scripts load it too.
- **Zellij**: one shared config, `.chezmoitemplates/zellij.kdl` — the only file to edit for zellij — rendered to `~/.config/zellij/config.kdl` on Linux and `%APPDATA%\Zellij\config\config.kdl` on Windows. The two `config.kdl.tmpl` files (`private_dot_config/zellij/` and `AppData/Roaming/Zellij/config/`) are one-line includes of that template and must never be edited. Keybindings and everything else are the same on both; only Windows sets `default_shell` (WSL) and `WSLENV`, which passes `$ZELLIJ` into WSL so that `dot_zshrc` does not autostart a second, nested Zellij there. Zellij can rewrite its installed config itself; `chezmoi re-add` skips templates, so copy such changes into the shared file by hand.
- **Line endings**: `.gitattributes` forces LF in this repo on every OS; `core.autocrlf = input` does it for all other repos.
- **Shell startup chain**: `dot_zshenv` runs in every zsh (interactive, login, scripts, `zsh -c`, `ssh host cmd`): `typeset -U path PATH` (PATH de-duplication) → env exports and PATH additions → optional `~/.environment.local` → theme variables (see below). It re-runs in each nested shell, so it and `~/.environment.local` must stay cheap and silent (exports only, no output, no completions, no tty access). `dot_zshrc` (interactive only) then runs p10k instant prompt → compinit → `~/.aliases` (`dot_aliases`) + optional `~/.aliases.local` → newest nvm Node on PATH → antidote plugin load (plugin list in `dot_zsh_plugins.txt`) → `~/.p10k.zsh` → bindkey/fzf → optional `~/.zshrc.local` (last, so it can override everything). The `.local` files are gitignored, host-specific overrides — never add machine-specific values directly to the tracked files. `create_private_dot_environment.local` only creates `~/.environment.local` (header comment) if missing and keeps it at 0600; chezmoi never touches its contents. `.chezmoiremove` deletes the old `~/.environment` (replaced by `.zshenv`); never list `.environment.local` there.
- **Light/dark themes**: `TERM_BACKGROUND` (`light`/`dark`, default `dark`) is set per machine in `~/.environment.local`; there is deliberately no terminal background detection, because unanswered queries stall shell startup. `dot_zshenv` applies the default and derives fzf's `--color`; `dot_vimrc` picks the gruvbox variant from it; `dot_pi/agent/settings.json.tmpl` reads it at `chezmoi apply` time. bat (`BAT_THEME=ansi`) and git diff follow the terminal's palette instead, so don't give them fixed 256-color values.
- **`dot_gitconfig.tmpl`** — templated on `.github_email`, whose `[user] email` line is omitted entirely when `.github_email` is empty (e.g. an ephemeral machine with no `CHEZMOI_GITHUB_EMAIL` set); wires up diff-so-fancy as the pager and nbdime for Jupyter notebook diffing. `~/.gitconfig.local` (untracked) is included for machine-specific overrides. On Windows it leaves out the `store` credential helper and gpg path (Git for Windows brings its own) and uses the Windows OpenSSH client, because Git's bundled ssh cannot reach the Windows ssh-agent.
- **`private_dot_config/`** → installs to `~/.config/` with restrictive permissions (nvim, matplotlib styles, fontconfig).
- **`.chezmoiignore`** lists source-repo-only paths (`README.md`, `.codex`, `AGENTS.md`, `CLAUDE.md`, `CLAUDE.local.md`, `install.sh`, `key.txt.age`) that chezmoi should never install to `$HOME`, plus a `machineClass`-gated conditional excluding `.ssh/config.d/home`, `.ssh/config.d/web`, `.claude/settings.json`, and `.pi` on any machine that isn't `machineClass = "private"` — `~/.claude/settings.json` has no user-level `.local.json` merge mechanism, so machines with differing Claude Code config (e.g. `enabledPlugins`) manage that file by hand instead of via chezmoi.
- **Age encryption**: `key.txt.age` (repo root) is an age private key encrypted with a passphrase.`run_onchange_before_02_decrypt-age-key.sh.tmpl` decrypts it into `~/.config/chezmoi/key.txt`; the `.ps1.tmpl` of the same name does this on Windows. Both only on private machines.

# Permissions

- Never read my local env files. This includes `~/.environment.local`
