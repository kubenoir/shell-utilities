# Prompt for bash

A Powerline-style prompt, with separate files for your user and for root. This folder was called `powershell-for-bash` earlier, but it has nothing to do with PowerShell.

![The bash prompt of a user and of root; the production Kubernetes context and AWS profile are red](../docs/images/prompt-bash.png)

## Prerequisites

- Git and its `__git_ps1` function. Check it with `type -t __git_ps1`; it should print `function`. If it prints nothing, source Git's prompt script in `~/.bashrc` before `ps1_prompt`. On Debian-based systems:

  ```bash
  echo "source /usr/lib/git-core/git-sh-prompt" >> ~/.bashrc
  ```

- A terminal font with Powerline symbols.
- bash 4 or newer for the [environment indicators](#environment-indicators); older versions do not show them.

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

Set these in `~/.bashrc`, or at any time in a running shell; they take effect at the next prompt.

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
cp ./user/ps1_prompt ~/.config/powershell/ps1_prompt
```

If you prefer the new location, move the file and change the path in `~/.bashrc`; `sed` keeps the original as `~/.bashrc.bak`:

```bash
mkdir -p ~/.config/shell-prompt/
mv ~/.config/powershell/ps1_prompt ~/.config/shell-prompt/ps1_prompt
sed -i.bak 's|\.config/powershell/ps1_prompt|.config/shell-prompt/ps1_prompt|' ~/.bashrc
```

If `~/.bashrc` is a symbolic link, for example into a dotfiles repository, edit the path by hand, because `sed -i` replaces the link with a regular file.
