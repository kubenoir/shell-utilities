# Prompt for zsh

The zsh version of [prompt-bash](../prompt-bash/), with the same segments, order and colours. This folder was called `powershell-for-zsh` earlier, but it has nothing to do with PowerShell.

![The zsh prompt with the AWS profile, the Terraform workspace, the Git status and a production Kubernetes context in red](../docs/images/prompt-zsh.png)

The segments are: time, host name, active [environments](#environment-indicators), current directory, a lock if the directory is read-only, number of running background jobs, Git branch with the number of modified (✚), staged (✔) and conflicted (✘) files, and the exit code of the last command if it failed.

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

## Environment indicators

Between the host name and the directory the prompt shows the active environments, if there are any:

| Indicator | Source | Shown |
|---|---|---|
| `aws:` | the first of `AWS_VAULT`, `AWS_PROFILE` and `AWS_DEFAULT_PROFILE` that is set | if one of them is set |
| `k8s:` | `current-context` in the files of `KUBECONFIG`, or in `~/.kube/config` | if it is production, or if `KUBECONFIG` is set |
| `tf:` | `TF_WORKSPACE`, or `environment` in `TF_DATA_DIR` (by default `.terraform`) of the current directory | if it is not `default` |

Production is black on red, everything else is light green on grey. Without indicators the prompt looks the same as before.

The Kubernetes context is always set on most machines, so showing it all the time would only be noise. Production is always shown. Any other context appears only if you chose a file for this shell with `KUBECONFIG`, or if you ask for it with `KUBENOIR_PROMPT_KUBE=1`.

### Settings

Set these in `~/.zshrc`, or at any time in a running shell; they take effect at the next prompt.

| Variable | Default | Meaning |
|---|---|---|
| `KUBENOIR_PROMPT_ENV` | on | `0` hides all indicators |
| `KUBENOIR_PROMPT_AWS` | on | `0` hides the AWS profile |
| `KUBENOIR_PROMPT_KUBE` | production or `KUBECONFIG` | `0` never shows the context, `1` always shows it |
| `KUBENOIR_PROMPT_TF` | on | `0` hides the Terraform workspace |
| `KUBENOIR_PROMPT_PROD` | `prod production prd live` | words that mean production, separated by spaces; replaces the default list |

A word counts only as a separate part of the name, in lower or upper case: `acme-prod`, `PROD_eu` and `prod1` are production, `product`, `nonprod`, `preprod` and `acmeprod` are not. After `non`, `pre` or `not` (`non-prod`, `pre-prod`) it does not count either.

### Limits

- **The colour is only a visual aid based on the name, not protection.** It does not stop any command, and it does not know what the account or the cluster really is. A production environment with another name is not red, and in the case of Kubernetes it may not be shown at all: add its word to `KUBENOIR_PROMPT_PROD`.
- `--profile`, `--context`, `--kubeconfig` and access keys set directly in the environment (`AWS_ACCESS_KEY_ID`) are not visible in the prompt, although they win over the profile or context that it shows.
- If both `AWS_PROFILE` and `AWS_DEFAULT_PROFILE` are set, the prompt follows version 2 of the AWS CLI. Tools built on boto3 prefer `AWS_DEFAULT_PROFILE`.
- The files in `~/.aws` are never read. From a kubeconfig only the `current-context` line is used, and `kubectl`, `aws` and `terraform` are not started. The namespace is not shown. A kubeconfig in JSON format is not supported.
- In names, control characters and colour codes are removed, other unusual characters are replaced with `?`, and names longer than 32 characters are shortened in the middle. Of an Amazon EKS ARN only the name of the cluster is shown.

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

- Branch and directory names are always shown literally, environment names in a simplified form. A name such as `$(command)` is never executed, with or without the `PROMPT_SUBST` option.
- The `GIT_PS1_*` variables of `__git_ps1` have no effect.
- The prompt is not active on the Linux text console (`TERM=linux`).
