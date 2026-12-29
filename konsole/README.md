# kubenoir: Konsole colours

The colours of [www.bereslaszlo.hu](https://www.bereslaszlo.hu) for Konsole, in the same design as the [Vim and Neovim colour scheme](../vim-common/).

![A Konsole window with the dark frame and a table of the terminal colours](../docs/images/konsole.png)

Two independent files:

| File | Colours |
|---|---|
| `kubenoir.colorscheme` | the terminal: text, background and the 16 ANSI colours |
| `kubenoir.colors` | the frame of the window: title bar, toolbar, menus, tab bar, scroll bar |

## Prerequisites

- Konsole on KDE Plasma. Tested with Konsole 26.12.0 and Plasma 6.7.4 on X11, with the Breeze style and window decoration.

## Install for your user

```bash
mkdir -p ~/.local/share/konsole ~/.local/share/color-schemes
```

```bash
cp ./kubenoir.colorscheme ~/.local/share/konsole/
```

```bash
cp ./kubenoir.colors ~/.local/share/color-schemes/
```

Then close every Konsole window and start Konsole again.

## Turn it on

- **Terminal:** Settings > Edit Current Profile > Appearance, choose `kubenoir`, then OK. If the profile is read-only, create a new one in Settings > Manage Profiles first.
- **Frame:** Settings > Window Color Scheme > `kubenoir`. This applies only to Konsole, not to the other programs, and Konsole remembers it.

If the menu bar is hidden, the Settings menu is in the hamburger menu of the toolbar.

## Remove

Choose another colour scheme in the profile, and Settings > Window Color Scheme > Default. Then delete the files:

```bash
rm ~/.local/share/konsole/kubenoir.colorscheme ~/.local/share/color-schemes/kubenoir.colors
```

## Limits

- The frame does not follow the colour scheme of the terminal: KDE has two separate settings, so you have to choose both.
- `kubenoir` also appears in System Settings > Colors. Choosing it there would change every KDE program; for Konsole alone it is not needed.
- The title bar is drawn by the window manager. Breeze uses the colours of the window; decorations made of images (Aurorae themes) and other desktops ignore them. Wayland was not tested.
- The tab bar needs no stylesheet. A "user-defined stylesheet" in the Tab Bar settings still overrides these colours.
- Text has a contrast of at least 4.5:1 on the background. Black has 3.5:1 on purpose: it is also used as a background, but stays visible as text.
- Magenta and cyan are not colours of the site; they were added so that all ANSI colours can be told apart.
