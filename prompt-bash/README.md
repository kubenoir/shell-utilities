# Prompt for bash

A Powerline-style prompt, with separate files for your user and for root. This folder was called `powershell-for-bash` earlier, but it has nothing to do with PowerShell.

## Prerequisites

- Git and its `__git_ps1` function. Check it with `type -t __git_ps1`; it should print `function`. If it prints nothing, source Git's prompt script in `~/.bashrc` before `ps1_prompt`. On Debian-based systems:

  ```bash
  echo "source /usr/lib/git-core/git-sh-prompt" >> ~/.bashrc
  ```

- A terminal font with Powerline symbols.

## Setting your user

```bash
mkdir -p ~/.config/shell-prompt/
cp ./user/ps1_prompt ~/.config/shell-prompt/ps1_prompt
echo "source ~/.config/shell-prompt/ps1_prompt" >> ~/.bashrc
```

## Setting root user

```bash
sudo su
mkdir -p ~/.config/shell-prompt/
cp ./root/ps1_prompt ~/.config/shell-prompt/ps1_prompt
echo "source ~/.config/shell-prompt/ps1_prompt" >> ~/.bashrc
```

## Updating an older installation

Older versions of this guide installed the file into `~/.config/powershell/`. Such an installation keeps working, there is no need to move it. To get the new version, copy the file over the old one and open a new terminal:

```bash
cp ./user/ps1_prompt ~/.config/powershell/ps1_prompt
```

If you prefer the new location, move the file and change the path in `~/.bashrc`; `sed` keeps the original as `~/.bashrc.bak`:

```bash
mkdir -p ~/.config/shell-prompt/
mv ~/.config/powershell/ps1_prompt ~/.config/shell-prompt/ps1_prompt
sed -i.bak 's|\.config/powershell/ps1_prompt|.config/shell-prompt/ps1_prompt|' ~/.bashrc
```

If `~/.bashrc` is a symbolic link, for example into a dotfiles repository, edit the path by hand, because `sed -i` replaces the link with a regular file.
