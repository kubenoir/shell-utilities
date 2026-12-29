"""Syntax, palette and contrast of the files in konsole/, tmux/ and themes/.

Usage: python3 -I tests/themes_colours.py REPOSITORY   (called by themes.sh)
SPDX-License-Identifier: MIT
"""

import configparser
import itertools
import plistlib
import re
import sys
from pathlib import Path

TEXT = 4.5  # WCAG 2.2 AA for text
MARK = 3.0  # borders, and black, which has to be dark but visible

root = Path(sys.argv[1])
problems = []


def luminance(colour):
    def linear(value):
        value /= 255
        return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4

    red, green, blue = (linear(int(colour[i : i + 2], 16)) for i in (1, 3, 5))
    return 0.2126 * red + 0.7152 * green + 0.0722 * blue


def contrast(name, foreground, background, minimum=TEXT):
    light, dark = sorted((luminance(foreground), luminance(background)), reverse=True)
    ratio = (light + 0.05) / (dark + 0.05)
    if ratio < minimum:
        problems.append(f"{name}: {foreground} on {background} is {ratio:.2f}:1, needs {minimum}:1")


def distance(one, other):
    """Difference of two colours in CIELAB (CIE76)."""

    def lab(colour):
        red, green, blue = (
            value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4
            for value in (int(colour[i : i + 2], 16) / 255 for i in (1, 3, 5))
        )
        x, y, z = (
            value ** (1 / 3) if value > 0.008856 else 7.787 * value + 16 / 116
            for value in (
                (0.4124 * red + 0.3576 * green + 0.1805 * blue) / 0.95047,
                0.2126 * red + 0.7152 * green + 0.0722 * blue,
                (0.0193 * red + 0.1192 * green + 0.9505 * blue) / 1.08883,
            )
        )
        return 116 * y - 16, 500 * (x - y), 200 * (y - z)

    return sum((a - b) ** 2 for a, b in zip(lab(one), lab(other))) ** 0.5


def read_ini(path):
    parser = configparser.RawConfigParser(strict=True, delimiters=("=",))
    parser.optionxform = str
    # KDE writes nested groups as [Colors:Header][Inactive]
    text = re.sub(r"^\[(.*)\]\[(.*)\]$", r"[\1/\2]", path.read_text(), flags=re.M)
    parser.read_string(text)
    return parser


def hexadecimal(value):
    parts = [int(part) for part in value.split(",")]
    if len(parts) != 3 or not all(0 <= part <= 255 for part in parts):
        raise ValueError(f"not a colour: {value}")
    return "#{:02x}{:02x}{:02x}".format(*parts)


def konsole():
    scheme = read_ini(root / "konsole/kubenoir.colorscheme")
    colour = {name: hexadecimal(scheme[name]["Color"]) for name in scheme.sections() if name != "General"}
    expected = {
        name + kind
        for name in ["Foreground", "Background", *(f"Color{i}" for i in range(8))]
        for kind in ("", "Intense", "Faint")
    }
    if set(colour) != expected:
        problems.append(f"konsole: missing or unknown entries {sorted(set(colour) ^ expected)}")
        return
    page = colour["Background"]
    for name, value in colour.items():
        if not name.startswith("Background"):
            contrast(f"konsole {name}", value, page, MARK if name in ("Color0", "Color0Faint") else TEXT)
    for kind in ("", "Intense"):
        for i, j in itertools.combinations(range(8), 2):
            one, other = colour[f"Color{i}{kind}"], colour[f"Color{j}{kind}"]
            if distance(one, other) < 15:
                problems.append(f"konsole: Color{i}{kind} and Color{j}{kind} are too similar")

    window = read_ini(root / "konsole/kubenoir.colors")
    for name in window.sections():
        if name.startswith("Colors:"):
            group = {key: hexadecimal(value) for key, value in window[name].items()}
            background = group["BackgroundNormal"]
            for key, value in group.items():
                if key.startswith("Foreground"):
                    contrast(f"window {name} {key}", value, background)
    title = window["WM"]
    for state in ("active", "inactive"):
        contrast(f"title bar {state}", hexadecimal(title[state + "Foreground"]), hexadecimal(title[state + "Background"]))


def tmux():
    text = (root / "tmux/kubenoir.conf").read_text()
    colour = dict(re.findall(r'^set -g @kubenoir_(\w+) "(#[0-9a-f]{6})"$', text, flags=re.M))
    unknown = set(re.findall(r"@kubenoir_(\w+)\}", text)) - set(colour) - {"powerline", "status"}
    if unknown:
        problems.append(f"tmux: undefined colours {sorted(unknown)}")
    for foreground, background in (
        ("muted", "surface"), ("text", "raised"), ("teal", "raised"), ("amber", "surface"),
        ("ink", "teal"), ("ink", "amber"), ("ink", "sand"),
    ):
        contrast(f"tmux {foreground}", colour[foreground], colour[background])
    contrast("tmux border", colour["dim"], colour["page"], MARK)
    script = (root / "tmux/kubenoir-status.sh").read_text()
    pairs = re.findall(r"#\[fg=(#[0-9a-f]{6}),bg=(#[0-9a-f]{6})", script)
    if len(pairs) != 3:
        problems.append("tmux: the status script should set three pairs of colours")
    for foreground, background in pairs:
        contrast("tmux status script", foreground, background)


def read_yaml(path):
    """The small part of YAML that the themes use: nested maps, lists of scalars, anchors."""
    anchors, result, stack = {}, {}, []
    pattern = re.compile(r'( *)(?:([\w]+):|(-))(?: (?:&(\w+) )?("#[0-9a-f]{6}"|\*\w+|bold|normal))?$')
    for number, line in enumerate(path.read_text().splitlines(), 1):
        if not line or line.startswith("#"):
            continue
        match = pattern.match(line)
        if not match or len(match[1]) % 2:
            problems.append(f"{path.name}:{number}: unexpected syntax: {line}")
            continue
        indent, key, _, anchor, value = match.groups()
        depth = len(indent) // 2
        if value:
            value = value.strip('"')
            if value.startswith("*"):
                if value[1:] not in anchors:
                    problems.append(f"{path.name}:{number}: unknown anchor {value}")
                    continue
                value = anchors[value[1:]]
        if anchor:
            anchors[anchor] = value
        stack = stack[:depth] + ([key] if key else [])
        name = ".".join(stack)
        if value:
            result.setdefault(name, []).append(value)
    return result


def tools():
    skin = read_yaml(root / "themes/k9s/kubenoir.yaml")
    page = skin["k9s.body.bgColor"][0]
    for name, (value, *_) in skin.items():
        if not name.startswith("k9s.") or not name.lower().endswith("color") or "bgcolor" in name.lower():
            continue
        parent = name.rpartition(".")[0]
        last = name.rpartition(".")[2]
        background = {
            "buttonFgColor": "buttonBgColor", "buttonFocusFgColor": "buttonFocusBgColor",
            "cursorFgColor": "cursorBgColor", "cursorTextColor": "cursorColor",
        }.get(last, "bgColor")
        minimum = MARK if last == "graphicColor" or name == "k9s.frame.border.fgColor" else TEXT
        if last == "activeColor":  # a background, with the text of the crumbs on it
            contrast(name, skin[parent + ".fgColor"][0], value)
        else:
            contrast(name, value, skin.get(f"{parent}.{background}", [page])[0], minimum)

    theme = {key.rpartition(".")[2]: value[0] for key, value in read_yaml(root / "themes/lazygit/kubenoir.yml").items()}
    for name in ("activeBorderColor", "searchingActiveBorderColor", "optionsTextColor", "unstagedChangesColor", "defaultFgColor"):
        contrast(f"lazygit {name}", theme[name], page)
    contrast("lazygit border", theme["inactiveBorderColor"], page, MARK)
    contrast("lazygit selection", theme["defaultFgColor"], theme["selectedLineBgColor"])
    contrast("lazygit unstaged file, selected", theme["unstagedChangesColor"], theme["selectedLineBgColor"], MARK)
    for name in ("cherryPickedCommit", "markedBaseCommit"):
        contrast(f"lazygit {name}", theme[name + "FgColor"], theme[name + "BgColor"])

    fzf = dict(re.findall(r"([a-z]+\+?):(#[0-9a-f]{6})", (root / "themes/fzf/kubenoir.sh").read_text()))
    for name, value in fzf.items():
        if name in ("bg", "bg+", "gutter"):
            continue
        background = fzf["bg+"] if name in ("fg+", "hl+", "pointer", "marker") else fzf["bg"]
        contrast(f"fzf {name}", value, background, MARK if name in ("border", "separator", "scrollbar") else TEXT)

    with open(root / "themes/bat/kubenoir.tmTheme", "rb") as file:
        rules = plistlib.load(file)["settings"]
    base = rules[0]["settings"]
    contrast("bat gutter", base["gutterForeground"], base["gutter"])
    for rule in rules:
        settings = rule["settings"]
        for background in {settings.get("background", base["background"])}:
            contrast(f"bat {rule.get('name', 'text')}", settings["foreground"], background)

    for name in ("kubenoir", "delta"):
        for line in (root / f"themes/git/{name}.gitconfig").read_text().splitlines():
            colours = re.findall(r'"(#[0-9a-f]{6})"', line)
            if "blame-palette" in line:
                for background in colours:
                    contrast("delta blame", "#e8edf2", background)
            elif len(colours) == 2:
                contrast(f"{name}.gitconfig {line.strip()}", *colours)
            elif " = syntax " in line:
                contrast(f"{name}.gitconfig {line.strip()}", "#7c8b9c", colours[0], MARK)
                contrast(f"{name}.gitconfig {line.strip()}", "#e8edf2", colours[0])
            elif colours:
                contrast(f"{name}.gitconfig {line.strip()}", colours[0], page, MARK if "decoration" in line or "left" in line or "right" in line else TEXT)


for part in (konsole, tmux, tools):
    try:
        part()
    except (KeyError, ValueError, OSError, configparser.Error, plistlib.InvalidFileException) as error:
        problems.append(f"{part.__name__}: {type(error).__name__}: {error}")

print("\n".join(problems))
sys.exit(1 if problems else 0)
