# kubenoir: common files of the Vim and Neovim configurations

The files that [vim](../vim/) and [nvim](../nvim/) share through symbolic links, first of all the `kubenoir` colour scheme. It has the same design as the [Midnight Commander skin](../mc-skin/): the colours of [www.bereslaszlo.hu](https://www.bereslaszlo.hu) on a dark background.

If you install one of those configurations, you need nothing from here. This page is for using the colour scheme alone.

| File | Purpose |
|---|---|
| `colors/kubenoir.vim` | the palette and the colour scheme for Vim and Neovim, with true colour and 256-colour values |
| `lua/kubenoir/init.lua` | the Neovim part: Treesitter, language servers, diagnostics, floating windows, plugins |
| `autoload/kubenoir/statusline.vim` | the status line, in the look of the mc skin and the prompt |
| `autoload/kubenoir/filetype.vim` | detection of Ansible, Helm, GitLab CI, GitHub Actions, Compose, Terraform and Packer files |
| `autoload/kubenoir/secrets.vim` | keeps files with secrets out of swap, undo and backup files |
| `autoload/kubenoir/programs.vim` | the external programs of each file type |
| `snippets/` | snippets in the format of VS Code |

## Colour scheme only

For Vim 9 or newer:

```bash
mkdir -p ~/.vim/colors ~/.vim/autoload/kubenoir
cp ./colors/kubenoir.vim ~/.vim/colors/
cp ./autoload/kubenoir/statusline.vim ~/.vim/autoload/kubenoir/
```

For Neovim:

```bash
mkdir -p ~/.config/nvim/colors ~/.config/nvim/lua/kubenoir ~/.config/nvim/autoload/kubenoir
cp ./colors/kubenoir.vim ~/.config/nvim/colors/
cp ./lua/kubenoir/init.lua ~/.config/nvim/lua/kubenoir/
cp ./autoload/kubenoir/statusline.vim ~/.config/nvim/autoload/kubenoir/
```

Then in `vimrc` or `init.vim`; the second line is optional:

```vim
colorscheme kubenoir
set laststatus=2 statusline=%!kubenoir#statusline#build()
```

The status line uses Powerline symbols. If your font does not have them, add `let g:kubenoir_powerline = 0`.

## Colours

| Colour | Used for |
|---|---|
| teal `#36d399` | keywords, keys of YAML and JSON, directories, selected items, normal mode |
| mint `#b5f5de` | strings |
| amber `#ff9f1c` | constants, special characters, warnings, insert mode |
| sand `#ffc46b` | types, search matches |
| red `#ff5c5c` | errors, deleted lines |
| sky `#8fbbe8` | functions, links, information |
| grey `#7c8b9c` | comments |

Two colours are not on the site. `sky` has the hue of the site's grey (`#7c8b9c`) with more saturation, and `dim` (`#5c6b7c`) is a darker version of the same grey for line numbers and borders. The backgrounds of diffs and messages are mixed from the page colour and the accent colours.

Text has a contrast of at least 4.5:1 on its background, in both colour modes. Line numbers, borders and whitespace marks have at least 3.5:1.

## Limits

- Dark only.
- In 256 colours the background of added and changed lines differs only slightly.
