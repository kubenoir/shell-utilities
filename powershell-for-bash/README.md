# Powershell for bash

## Prerequisites

- Git and its `__git_ps1` function. Check it with `type -t __git_ps1`; it should print `function`. If it prints nothing, source Git's prompt script in `~/.bashrc` before `ps1_prompt`. On Debian-based systems:

  ```bash
  echo "source /usr/lib/git-core/git-sh-prompt" >> ~/.bashrc
  ```

- A terminal font with Powerline symbols.

## Setting your user

```bash
mkdir -p ~/.config/powershell/
cp ./user/ps1_prompt ~/.config/powershell/ps1_prompt
echo "source ~/.config/powershell/ps1_prompt" >> ~/.bashrc
```

## Setting root user

```bash
sudo su
mkdir -p ~/.config/powershell/
cp ./root/ps1_prompt ~/.config/powershell/ps1_prompt
echo "source ~/.config/powershell/ps1_prompt" >> ~/.bashrc
```