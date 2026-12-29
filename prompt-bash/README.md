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
| the name of the variable, for example `AWS_PROFILE:` | the others of these three | only if it is production and differs from the one before |
| `k8s:` | `current-context` in the files of `KUBECONFIG`, or in `~/.kube/config` | if it is production, or if `KUBECONFIG` is set; `?` if `KUBECONFIG` is set but gives no context |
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
| `KUBENOIR_PROMPT_GIT_STATE` | safe | see [Git and repositories of others](#git-and-repositories-of-others) |

A word counts only as a separate part of the name, in lower or upper case: `acme-prod`, `PROD_eu` and `prod1` are production, `product`, `nonprod`, `preprod` and `acmeprod` are not. After `non`, `pre` or `not` (`non-prod`, `pre-prod`) it does not count either.

### Limits

- **The colour is only a visual aid based on the name, not protection.** It does not stop any command, and it does not know what the account or the cluster really is. A production environment with another name is not red, and in the case of Kubernetes it may not be shown at all: add its word to `KUBENOIR_PROMPT_PROD`.
- `--profile`, `--context`, `--kubeconfig` and access keys set directly in the environment (`AWS_ACCESS_KEY_ID`) are not visible in the prompt, although they win over the profile or context that it shows.
- If both `AWS_PROFILE` and `AWS_DEFAULT_PROFILE` are set, the prompt follows version 2 of the AWS CLI. Tools built on boto3 prefer `AWS_DEFAULT_PROFILE`. That is why a production name in any of the three variables is shown in red.
- The files in `~/.aws` are never read. From a kubeconfig only the `current-context` line is used, and `kubectl`, `aws` and `terraform` are not started. The namespace is not shown. A kubeconfig in JSON format is not supported.
- In names, control characters and colour codes are removed, other unusual characters are replaced with `?`, and names longer than 32 characters are shortened in the middle. Of an Amazon EKS ARN only the name of the cluster is shown, and `***` stands for the 12 digits of an account ID. This is only the display: the production words are compared with the first 512 characters of the whole name.
- The protection covers only what the prompt starts. If you run `git status` or `git diff` yourself in such a repository, Git starts its programs. An editor or another prompt extension can do the same.
- A damaged or hostile repository can still make Git slow or block it, for example with a pipe in the place of a file. `Ctrl-C` gets you out.
- `GIT_PS1_SHOWCOLORHINTS` has no effect, because the prompt removes control characters from the text of `__git_ps1`. The other `GIT_PS1_*` settings work.

## Git and repositories of others

A repository can name programs in its own `.git/config`, and Git starts them even when it is only asked what has changed. An unpacked archive can contain such a file, and so can a directory in a cloned repository. The prompt asks Git after every command, so it switches these programs off: the file system monitor (also your own), hooks, and the download of missing objects.

The numbers after the branch are the modified (`✚`), the staged (`✔`) and the conflicted files (`✘`). **A `?` instead of a number means that the prompt did not find it out**, because Git would have to run a program of the repository, or because the state of the repository cannot be read safely:

- The repository itself defines a filter (`filter.<name>.clean` or `.process` in its own configuration). You may see this with Git LFS after `git lfs install --local`. The filters in your own `~/.gitconfig`, where `git lfs install` puts them, are used as before. With Git before 2.26 your own filters have the same effect, because it cannot tell where a setting comes from.
- The directory only looks like a repository (a bare repository without `.git`), or one of its state files is a link or a device.

| `KUBENOIR_PROMPT_GIT_STATE` | Meaning |
|---|---|
| not set | look for modified files, but do not run filters of the repository |
| `0` | never look for modified files, `✚` is always `?`; the fastest |
| `1` | always look for them, **even if that runs the filters of the repository**, and also look into submodules |

`1` applies to every repository you enter in that shell, so set it only where you trust all of them. If you trust one repository, moving its filter into your `~/.gitconfig` is better.

Submodules count as modified only if they are at another commit; changed files in them do not count unless the setting is `1`.

## Updating an older installation

Older versions of this guide installed the file into `~/.config/powershell/`. Such an installation keeps working, there is no need to move it. To get the new version, keep a backup, copy the file over the old one and open a new terminal:

```bash
cp -p ~/.config/powershell/ps1_prompt ~/.config/powershell/ps1_prompt.bak
cp ./user/ps1_prompt ~/.config/powershell/ps1_prompt
```

If you prefer the new location, move the file and change the path in `~/.bashrc`; `sed` keeps the original as `~/.bashrc.bak`:

```bash
mkdir -p ~/.config/shell-prompt/
mv ~/.config/powershell/ps1_prompt ~/.config/shell-prompt/ps1_prompt
sed -i.bak 's|\.config/powershell/ps1_prompt|.config/shell-prompt/ps1_prompt|' ~/.bashrc
```

If `~/.bashrc` is a symbolic link, for example into a dotfiles repository, edit the path by hand, because `sed -i` replaces the link with a regular file.
