# Prompt for zsh

The zsh version of [prompt-bash](../prompt-bash/), with the same segments, order and colours. This folder was called `powershell-for-zsh` earlier, but it has nothing to do with PowerShell.

The segments are: time, host name, current directory, a lock if the directory is read-only, number of running background jobs, Git branch with the number of modified (✚), staged (✔) and conflicted (✘) files, and the exit code of the last command if it failed.

One file serves every user: for root the host name is on a red background instead of green.

## Prerequisites

- zsh, tested with 5.9. No framework is needed.
- Git for the branch segment, 2.17 or newer. `__git_ps1` is not needed. Without Git the segment is not shown.
- A terminal with 256 colours, a UTF-8 locale and a font with Powerline symbols.

## Setting your user

```bash
mkdir -p ~/.config/shell-prompt/
cp ./ps1_prompt.zsh ~/.config/shell-prompt/ps1_prompt.zsh
echo "source ~/.config/shell-prompt/ps1_prompt.zsh" >> ~/.zshrc
```

The line must come after everything else in `~/.zshrc` that sets a prompt, for example Oh My Zsh or `prompt`. Open a new terminal to see the result.

## Setting root user

Only useful if root's shell is zsh.

```bash
sudo mkdir -p /root/.config/shell-prompt/
sudo cp ./ps1_prompt.zsh /root/.config/shell-prompt/ps1_prompt.zsh
echo "source ~/.config/shell-prompt/ps1_prompt.zsh" | sudo tee -a /root/.zshrc
```

## Updating an older installation

Older versions of this guide installed the file into `~/.config/powershell/`. Such an installation keeps working, there is no need to move it. To get the new version, copy the file over the old one and open a new terminal:

```bash
cp ./ps1_prompt.zsh ~/.config/powershell/ps1_prompt.zsh
```

If you prefer the new location, move the file and change the path in `~/.zshrc`; `sed` keeps the original as `~/.zshrc.bak`:

```bash
mkdir -p ~/.config/shell-prompt/
mv ~/.config/powershell/ps1_prompt.zsh ~/.config/shell-prompt/ps1_prompt.zsh
sed -i.bak 's|\.config/powershell/ps1_prompt\.zsh|.config/shell-prompt/ps1_prompt.zsh|' ~/.zshrc
```

If `~/.zshrc` is a symbolic link, for example into a dotfiles repository, edit the path by hand, because `sed -i` replaces the link with a regular file.

## Remove

Delete the `source` line from `~/.zshrc`, then:

```bash
rm ~/.config/shell-prompt/ps1_prompt.zsh
```

## Notes

- Branch and directory names are always shown literally. A name such as `$(command)` is never executed, with or without the `PROMPT_SUBST` option.
- The `GIT_PS1_*` variables of `__git_ps1` have no effect.
- The prompt is not active on the Linux text console (`TERM=linux`).
