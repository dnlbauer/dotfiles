# My dotfiles

## Set up on new machine:

```bash
`sh -c "$(curl -fsLS get.chezmoi.io)" -- init dnlbauer`
```

### Windows

```powershell
winget install twpayne.chezmoi
chezmoi init dnlbauer
chezmoi diff --exclude=encrypted  # the key for these only exists after the first apply
chezmoi apply
```

Choose `private` at home and `public` at work. This installs the Git, SSH and Zellij config, `.editorconfig` and the `resume` wrappers for AI tools in PowerShell. Everything else is Linux only.

Applying replaces `~/.gitconfig` and `~/.ssh/config`. Move anything worth keeping to `~/.gitconfig.local` and `~/.ssh/config.d/local` first.

## One shot (removes chezmoi after install)

```bash
`sh -c "$(curl -fsLS get.chezmoi.io)" -- init --one-shot dnlbauer`
```

## Agent skills

On private machines, `chezmoi apply` installs [skillshare](https://github.com/runkids/skillshare), clones the skills repo to `~/.config/skillshare`, and syncs the skills to all detected AI tools. Update them later with `skillshare pull`.

## Updateing files

1. Re-add updated files:

`chezmoi re-add .zshrc`

2. git add and commit

```bash
chezmoi cd
git add --all
git commit
git push
```

3. Update machine from remote

`chezmoi update`
