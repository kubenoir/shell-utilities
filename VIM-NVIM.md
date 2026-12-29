# Vim és Neovim: telepítés és alapparancsok

A repó két szerkesztőbeállítást tartalmaz DevOps-munkához. A [Neovim](nvim/) a teljes fejlesztőkörnyezet, hibakeresővel és tesztfuttatással; a [Vim](vim/) a könnyebb változat. A billentyűk nagyrészt azonosak, ezért elég egyszer megtanulni őket.

## Mi kell hozzá?

| Program | Mire kell? | Kötelező? |
|---|---|---|
| Neovim 0.12 vagy újabb | a Neovim-beállításhoz | igen, ha Neovimet használsz |
| Vim 9.1 vagy újabb, `+vim9script` | a Vim-beállításhoz | igen, ha Vimet használsz |
| `git` | a repó és a bővítmények letöltéséhez | igen |
| `curl`, `tar`, `unzip`, C-fordító | a Neovim eszközeinek telepítéséhez | igen a Neovimhez |
| `npm` | a YAML, Bash, Ansible, Docker és JSON nyelvi szerveréhez | ajánlott |
| `python3` a `venv` modullal | a Python-, Ansible- és CloudFormation-eszközökhöz | ajánlott |
| `fzf` | a Vim keresőjéhez | ajánlott a Vimhez |
| `ripgrep` | gyors szövegkereséshez | ajánlott |
| Java 21 vagy újabb | Java- és Groovy-fájlokhoz | csak ezekhez |
| `xclip` (X11) vagy `wl-clipboard` (Wayland) | hogy a Neovim elérje a rendszer vágólapját | választható |
| `terraform`, `terragrunt`, `packer`, `helm`, `ansible` | a saját fájltípusukhoz; ezeket a beállítás nem telepíti | csak ha használod |

- **Betűkészlet:** olyan kell, amelyben vannak Powerline-jelek, például a Hack vagy a Fira Code. Ezt a terminál beállításaiban válaszd ki.
- **Tárhely:** az összes eszközzel együtt kb. 1,5 GB.

Debianon vagy Kalin mindkét szerkesztőhöz:

```bash
sudo apt install neovim vim-gtk3 git curl tar unzip build-essential npm python3-venv ripgrep fzf default-jdk xclip
```

Ellenőrizd a verziókat:

```bash
nvim --version | head -n 1
```

```bash
vim --version | head -n 1
```

```bash
java -version
```

A Debian 13 (trixie) csomagja csak Neovim 0.10.4, ez ehhez kevés. Ott a Neovimet a [hivatalos kiadásból](https://github.com/neovim/neovim/releases) telepítsd; a Vim 9.1 megfelel.

## Telepítés

Ha mindkét szerkesztőt használod, a Neovimmel kezdd: a Vim a Neovim által letöltött eszközöket is megtalálja a `~/.local/share/nvim` mappában. Ha csak Vimet használsz, a nyelvi eszközöket külön kell telepítened, lásd a [Vim README-jét](vim/README.md#tools).

### 1. A repó letöltése

```bash
git clone https://github.com/kubenoir/shell-utilities.git
```

```bash
cd shell-utilities
```

A további parancsokat ebből a mappából futtasd.

### 2. Neovim

Ha már van beállításod, ez dátumozott néven félreteszi; ha nincs, nem csinál semmit:

```bash
[ ! -e ~/.config/nvim ] || mv ~/.config/nvim ~/.config/nvim.bak-$(date +%Y%m%d-%H%M%S)
```

```bash
mkdir -p ~/.config
```

```bash
cp -rL ./nvim ~/.config/nvim
```

Az `-L` fontos: a mappában szimbolikus linkek vannak, és ettől a valódi fájlok másolódnak át.

Ezután indítsd el az `nvim` programot, és abban:

1. Írd be: `:IdeInstall`, majd Enter. Ez letölti a bővítményeket.
2. Lépj ki (`:qa`), és indítsd újra a Neovimet.
3. Írd be: `:IdeTools`, majd Enter. Ez letölti a nyelvi szervereket és a többi eszközt; a `:Mason` mutatja, hol tart.
4. Várd meg, amíg a szintaxiselemzők is elkészülnek, majd indítsd újra a Neovimet.
5. Ellenőrzés: `:checkhealth ide`. Fájltípusonként kiírja, ha hiányzik valami.

### 3. Vim

A `~/.vimrc` megelőzi a `~/.vim/vimrc` fájlt, ezért mindkét régi beállítást félre kell tenni, ha létezik:

```bash
[ ! -e ~/.vimrc ] || mv ~/.vimrc ~/.vimrc.bak-$(date +%Y%m%d-%H%M%S)
```

```bash
[ ! -e ~/.vim ] || mv ~/.vim ~/.vim.bak-$(date +%Y%m%d-%H%M%S)
```

```bash
cp -rL ./vim ~/.vim
```

Indítsd el a `vim` programot, írd be: `:IdeInstall`, majd Enter, és indítsd újra a Vimet.

### Kipróbálás telepítés nélkül

A meglévő beállításodhoz egyik sem nyúl. A Vimhez a repó mappájából:

```bash
vim -u ./vim/vimrc
```

A Neovimhez külön néven, külön mappákba:

```bash
mkdir -p ~/.config
```

```bash
cp -rL ./nvim ~/.config/kubenoir-nvim
```

```bash
NVIM_APPNAME=kubenoir-nvim nvim
```

A bővítményekhez itt is az `:IdeInstall` és az `:IdeTools` kell. A próbaváltozat eszközeit a Vim nem találja meg.

### Frissítés

```bash
git pull
```

A `cp -rL ./nvim ~/.config/nvim` parancsot ne ismételd meg egyszerűen: ha a célmappa már létezik, a másolat a `~/.config/nvim/nvim` mappába kerül. Előbb tedd félre a régit, így a saját módosításaid is megmaradnak.

Neovim:

```bash
mv ~/.config/nvim ~/.config/nvim.bak-$(date +%Y%m%d-%H%M%S)
```

```bash
cp -rL ./nvim ~/.config/nvim
```

Vim:

```bash
mv ~/.vim ~/.vim.bak-$(date +%Y%m%d-%H%M%S)
```

```bash
cp -rL ./vim ~/.vim
```

A saját módosításaidat a félretett mappából másold vissza. Ezután:

- **Vimben:** `:IdeInstall`, majd újraindítás.
- **Neovimben:** ha a program kéri, `:IdeInstall` és újraindítás. A már telepített bővítményeket a `:lua vim.pack.update(nil, { target = 'lockfile' })` hozza a repóban rögzített verzióra; ha változást mutat, a `:write` fogadja el. Utána újraindítás, `:IdeTools`, és megint újraindítás.

## Alapparancsok

A Vim és a Neovim módokban dolgozik. Induláskor normál módban vagy: ilyenkor a billentyűk parancsok, nem szöveget írnak. Ha elakadsz, nyomj Escet, azzal visszajutsz ide. A `:` kezdetű parancsokat Enter zárja.

| Mód | Belépés | Kilépés |
|---|---|---|
| Normál: mozgás, parancsok | `Esc` | |
| Beszúró: gépelés | `i` (a kurzor elé), `a` (mögé), `o` (új sorba) | `Esc` |
| Kijelölő | `v` (karakter), `V` (egész sor), `Ctrl-v` (téglalap) | `Esc` |
| Parancssor | `:` | `Enter` vagy `Esc` |

**Mentés és kilépés**

| Parancs | Mit csinál? |
|---|---|
| `:w` | ment |
| `:q` | bezárja az ablakot, az utolsónál kilép |
| `:wq` | ment és bezár |
| `:q!` | mentés nélkül bezár, a módosítás elvész |
| `:qa` | minden ablakot bezár |

Ha van nem mentett módosítás, ez a beállítás a `:q` után hibaüzenet helyett megkérdezi, hogy mentsen-e.

**Mozgás**

| Billentyű | Hová? |
|---|---|
| `h` `j` `k` `l` vagy a nyilak | balra, le, fel, jobbra |
| `w`, `b` | a következő, az előző szóra |
| `0`, `$` | a sor elejére, végére |
| `gg`, `G` | a fájl elejére, végére |
| `:42` | a 42. sorra |
| `Ctrl-d`, `Ctrl-u` | fél képernyőt le, fel |

**Szerkesztés**

| Billentyű | Mit csinál? |
|---|---|
| `dd` | kivágja a sort |
| `yy` | másolja a sort |
| `p` | beilleszt a kurzor után |
| `x` | törli a karaktert |
| `u`, `Ctrl-r` | visszavon, újra végrehajt |
| `v`, mozgás, majd `y` vagy `d` | másolja vagy kivágja a kijelölt részt |

A parancs elé írt szám ismétel: a `3dd` három sort vág ki. A másolás a szerkesztőn belül marad; a rendszer vágólapjához a `Space y` és a `Space p` való.

**Keresés és csere**

| Parancs | Mit csinál? |
|---|---|
| `/szöveg` | keres; `n` a következő, `N` az előző találat |
| `Esc Esc` (Vim), `Esc` (Neovim) | normál módban kikapcsolja a találatok kiemelését; `n` újra megmutatja |
| `:%s/régi/új/g` | mindent cserél a fájlban |
| `:%s/régi/új/gc` | ugyanez, de minden cserénél kérdez |

A keresés és a csere itt nem különbözteti meg a kis- és nagybetűt, amíg csupa kisbetűvel írod a keresett szöveget. Ha nagybetű is van benne, pontos egyezést keres.

**Ablakok és súgó**

| Parancs | Mit csinál? |
|---|---|
| `:split`, `:vsplit` | vízszintesen, függőlegesen kettéosztja az ablakot |
| `Ctrl-w w` | a következő ablakra lép |
| `Ctrl-w q` | bezárja az ablakot |
| `:help`, `:help dd` | súgó, általában vagy egy parancshoz; `:q` zárja be |

**Eltérések a gyári működéstől:** normál módban a `Ctrl-h/j/k/l` az ablakok között lép. Neovimben az `s` önmagában nem csinál semmit, mert a környező zárójelek és idézőjelek parancsai kezdődnek vele (például `sa`, `sd`); helyette `cl` használható.

## A fejlesztőkörnyezet billentyűi

A `Space` a vezérbillentyű: normál módban nyomd meg, majd utána a többit egymás után. Neovimben rövid várakozás után megjelenik, mivel folytathatod.

| Terület | Billentyű | Mit csinál? |
|---|---|---|
| Fájl | `Space w`, `Space q` | ment, bezár |
| Keresés | `Space f f`, `Space f g` | fájlnév, szöveg a fájlokban |
| | `Space f b`, `Space f r` | nyitott fájlok, legutóbbi fájlok |
| | `Space f s`, `Space f k` | a fájl szimbólumai, az összes billentyű |
| Fájlkezelő | `Space e` | megnyit, bezár; `l` be, `h` ki |
| Kód | `gd`, `grr`, `K` | definíció, hivatkozások, dokumentáció |
| | `Space c a`, `Space c r`, `Space c f` | javítási javaslat, átnevezés, formázás |
| Hibák | `]d`, `[d` | következő, előző hiba |
| | `Space x d`, `Space x b` | a hiba részletei, a fájl hibái |
| Git | `]c`, `[c` | következő, előző módosítás |
| | `Space g p`, `Space g s` | módosítás megnézése, előkészítése commithoz (stage) |
| | `Space g r` | módosítás elvetése |
| | `Space g b`, `Space g d` | ki írta a sort (blame), eltérések |
| Terminál | `Space t t` | megnyit, elrejt; a terminálból előbb `Esc Esc` |
| Kiegészítés | `Tab`, `Shift-Tab` | a következő, az előző javaslat |
| | `Ctrl-Space` | javaslat kérése (csak Neovim) |
| Kódrészlet | `Ctrl-j` | a beírt rövidítés kibontása, például `strict` Bashben |
| | `Ctrl-l`, `Ctrl-h` | a kódrészlet következő, előző mezője |
| Vágólap | `Space y`, `Space p` | másolás a rendszer vágólapjára, beillesztés onnan |
| Hibakeresés (csak Neovim) | `Space d b`, `Space d c` | töréspont, indítás vagy folytatás |
| | `Space d i`, `Space d o`, `Space d O` | belépés, átlépés, kilépés |
| | `Space d q` | leállítás |
| Teszt (csak Neovim) | `Space d t`, `Space d T` | a kurzornál lévő teszt, az osztály tesztjei (Java, Python) |

A keresőben a nyilakkal választasz, az Enter megnyitja a találatot, az Esc bezárja a keresőt. A kód billentyűi csak ott működnek így, ahol a fájltípushoz fut nyelvi szerver; a Git billentyűihez Git-repó kell.

A teljes lista: [Neovim](nvim/README.md#keys), [Vim](vim/README.md#keys). A támogatott nyelvek: [táblázat](nvim/README.md#languages).

## Hibaelhárítás

- **„not installed” üzenet:** hiányzik a fájltípushoz tartozó program. Neovimben a `:checkhealth ide` megmutatja, melyik; a legtöbbet az `:IdeTools` telepíti. A sikertelen telepítés okát a `:MasonLog` írja ki.
- **„Plugins are not installed”:** futtasd az `:IdeInstall` parancsot, majd indítsd újra a szerkesztőt.
- **Rossz színek:** nézd meg, mit ír ki az `echo "$COLORTERM"`. Ha a terminálod tud true colort, de a változó üres, tedd a shell beállításai közé (`~/.bashrc` vagy `~/.zshrc`): `export COLORTERM=truecolor`.
- **Furcsa jelek az állapotsorban:** a betűkészletben nincsenek Powerline-jelek. Válassz másikat, vagy kapcsold ki őket: Neovimben `vim.g.kubenoir_powerline = 0` a `~/.config/nvim/lua/ide/options.lua` fájlban, Vimben `let g:kubenoir_powerline = 0` a `~/.vim/vimrc` fájlban.
- **Nem megbízható projekt:** a nyelvi szerverek és az ellenőrzők a projekt kódját is futtathatják. A következő változóval egyik sem indul el; Vimhez a `vim` parancs elé írd. [Részletek](nvim/README.md#security-and-privacy).

```bash
KUBENOIR_SAFE=1 nvim
```

## Eltávolítás

**Figyelem:** ezek a parancsok kérdés nélkül, véglegesen törölnek. A projektjeidhez nem nyúlnak, de előtte zárd be a szerkesztőket.

Neovim: törli a beállítást a saját módosításaiddal együtt, a bővítményeket, a letöltött eszközöket, a visszavonási előzményeket és a nem mentett munka helyreállító (swap) fájljait. A Neovim korábbi, más beállítással keletkezett adatai is ezekben a mappákban vannak. A Vim is innen használja a nyelvi eszközöket, ezért utána ott sem működnek.

```bash
rm -rf ~/.config/nvim ~/.local/share/nvim ~/.local/state/nvim ~/.cache/nvim
```

Vim: törli a beállítást, a bővítményeket, a visszavonási előzményeket és a swapfájlokat.

```bash
rm -rf ~/.vim ~/.local/share/kubenoir-vim
```

A Neovim próbaváltozata:

```bash
rm -rf ~/.config/kubenoir-nvim ~/.local/share/kubenoir-nvim ~/.local/state/kubenoir-nvim ~/.cache/kubenoir-nvim
```

A félretett régi beállítás megmarad. Ezt keresd meg, majd az `mv` paranccsal nevezd vissza az eredeti nevére:

```bash
ls -A ~ ~/.config | grep '\.bak'
```

Az `apt` paranccsal telepített csomagok is megmaradnak.
